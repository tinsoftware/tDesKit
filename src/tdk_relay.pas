{ tDesKit – kết nối **qua Internet bằng ID** (không cần chung LAN / VPN, không mở cổng router) qua máy chủ chuyển tiếp của tinsoftware
  (Cloudflare Worker + Durable Object – web/src/relay.js). Không phụ thuộc LCL.
  - Máy được điều khiển (TRelayHost – chạy trong THostServer khi bật "Cho phép kết nối qua Internet"): giữ một WebSocket đi ra
    `/relay/host?id=<ID>`, chứng minh giữ khoá của ID (HMAC trên X25519(khoá máy, khoá tạm của máy chủ)), ping 25 giây. Có người nối
    → mở kênh dữ liệu `/relay/accept` rồi trao một đầu **cặp socket nội bộ** cho THostServer như một kết nối TCP thường (AdoptSocket).
  - Máy điều khiển (RelayConnect): `/relay/connect?id=<ID>` → cặp socket nội bộ → TSecConn / bắt tay tDK1 y như trong LAN; ID gõ vào
    được kiểm bằng khoá máy kia (ExpectId) nên máy chủ chuyển tiếp không giả được máy.
  Máy chủ chỉ chuyển byte đã mã hóa đầu cuối. Địa chỉ máy chủ: RelayBaseUrl (biến môi trường TDK_RELAY để thử, VD ws://127.0.0.1:8787/relay). }
unit tdk_relay;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, sockets, ssockets, tdk_ws;

type
  { nhận một kết nối mới (đầu socket nội bộ) – THostServer.AdoptSocket }
  TRelayAdopt = procedure(S: TSocket; const Addr: string) of object;

  TRelayHost = class(TThread)
  private
    FId, FSk, FPk: string;
    FAdopt: TRelayAdopt;
    FLock: TCriticalSection;
    FWs: TWsConn;
    FState: Integer;
    FErr: string;
    FPingAt: QWord;
    procedure SetState(S: Integer; const E: string = '');
    procedure Incoming(const S, K, Ip: string);
  protected
    procedure Execute; override;
  public
    constructor Create(const AId, ASk, APk: string; AAdopt: TRelayAdopt);
    destructor Destroy; override;
    procedure StopRelay;
    { 0 tắt · 1 đang nối · 2 online · 3 lỗi (đang thử lại) }
    function State(out Err: string): Integer;
  end;

function RelayBaseUrl: string;
{ máy điều khiển: nối tới ID qua máy chủ chuyển tiếp → socket dùng như TCP; nil + Err (Offline = máy kia chưa bật kết nối qua Internet) }
function RelayConnect(const Id: string; out Err: string; out Offline: Boolean): TSocketStream;
{ cặp socket TCP nối nhau qua 127.0.0.1 }
function LoopPair(out A, B: TSocket): Boolean;

implementation

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  fpjson, jsonparser, tdk_crypto, tdk_x25519, tdk_proto, tdk_i18n, tdk_sys;

const
  DEFAULT_RELAY = 'wss://tdeskit.tinsoftware.net/relay';   {noi18n}

function RelayBaseUrl: string;
begin
  Result := Trim(SysUtils.GetEnvironmentVariable('TDK_RELAY'));
  if Result = '' then
    Result := DEFAULT_RELAY;
  if (Result <> '') and (Result[Length(Result)] = '/') then
    Delete(Result, Length(Result), 1);
end;

function LoopPair(out A, B: TSocket): Boolean;
var
  l: TSocket;
  addr: TInetSockAddr;
  len: TSockLen;
begin
  Result := False;
  A := -1;
  B := -1;
  l := fpSocket(AF_INET, SOCK_STREAM, 0);
  if l < 0 then
    Exit;
  try
    FillChar(addr, SizeOf(addr), 0);
    addr.sin_family := AF_INET;
    addr.sin_port := 0;
    addr.sin_addr := StrToNetAddr('127.0.0.1');
    if fpBind(l, @addr, SizeOf(addr)) <> 0 then
      Exit;
    if fpListen(l, 1) <> 0 then
      Exit;
    len := SizeOf(addr);
    if fpGetSockName(l, @addr, @len) <> 0 then
      Exit;
    A := fpSocket(AF_INET, SOCK_STREAM, 0);
    if (A < 0) or (fpConnect(A, @addr, SizeOf(addr)) <> 0) then
      Exit;
    len := SizeOf(addr);
    B := fpAccept(l, @addr, @len);
    Result := B >= 0;
  finally
    CloseSocket(l);
    if not Result then
    begin
      if A >= 0 then CloseSocket(A);
      A := -1;
    end;
  end;
end;

type
  { WebSocket ↔ socket nội bộ: luồng này chuyển WS → socket, luồng con chuyển socket → WS (gộp tới 64 KB mỗi tin) }
  TRelayPipe = class(TThread)
  private
    FWs: TWsConn;
    FSock: TSocket;
  protected
    procedure Execute; override;
  public
    constructor Create(AWs: TWsConn; ASock: TSocket);
  end;

  TPipeUp = class(TThread)
  private
    FWs: TWsConn;
    FSock: TSocket;
  protected
    procedure Execute; override;
  end;

procedure TPipeUp.Execute;
var
  buf: array[0..65535] of Byte;
  n: Integer;
  s: string;
begin
  while not Terminated do
  begin
    n := fpRecv(FSock, @buf[0], SizeOf(buf), 0);
    if n <= 0 then
      Break;
    SetLength(s, n);
    Move(buf[0], s[1], n);
    if not FWs.SendBin(s) then
      Break;
  end;
  FWs.Close;
end;

constructor TRelayPipe.Create(AWs: TWsConn; ASock: TSocket);
begin
  FWs := AWs;
  FSock := ASock;
  FreeOnTerminate := True;
  inherited Create(False);
end;

procedure TRelayPipe.Execute;
var
  up: TPipeUp;
  d: string;
  txt: Boolean;
  p, n: Integer;
begin
  up := TPipeUp.Create(True);
  up.FWs := FWs;
  up.FSock := FSock;
  up.FreeOnTerminate := False;
  up.Start;
  try
    while FWs.Recv(d, txt, -1) = 1 do
    begin
      if txt then
        Continue;
      p := 1;
      while p <= Length(d) do
      begin
        n := fpSend(FSock, @d[p], Length(d) - p + 1, 0);
        if n <= 0 then
          Break;
        Inc(p, n);
      end;
      if p <= Length(d) then
        Break;
    end;
  finally
    FWs.Close;
    fpShutdown(FSock, 2);
    up.WaitFor;
    up.Free;
    CloseSocket(FSock);
    FWs.Free;
  end;
end;

function Q(const S: string): string;
begin
  Result := '"' + StringToJSONString(S) + '"';
end;

{ ---------------- máy điều khiển ---------------- }

function RelayConnect(const Id: string; out Err: string; out Offline: Boolean): TSocketStream;
var
  ws: TWsConn;
  a, b: TSocket;
  e: string;
begin
  Result := nil;
  Offline := False;
  Err := '';
  ws := TWsConn.Create;
  if not ws.Open(RelayBaseUrl + '/connect?id=' + Id, e) then
  begin
    case ws.HttpStatus of
      404:
        begin
          Offline := True;
          Err := _('Máy kia chưa online qua Internet (chưa bật "Cho phép kết nối qua Internet" hoặc chưa mở tDesKit / dịch vụ).');
        end;
      429: Err := _('Máy chủ chuyển tiếp tạm từ chối: thử kết nối quá nhiều lần hoặc máy kia đang đủ số phiên. Thử lại sau ít phút.');
    else
      Err := _('Không nối được máy chủ chuyển tiếp (mạng chặn hoặc không có Internet): ') + e;
    end;
    ws.Free;
    Exit;
  end;
  if not LoopPair(a, b) then
  begin
    Err := 'socketpair';   {noi18n}
    ws.Free;
    Exit;
  end;
  TRelayPipe.Create(ws, b);
  Result := TSocketStream.Create(a);
end;

{ ---------------- máy được điều khiển ---------------- }

constructor TRelayHost.Create(const AId, ASk, APk: string; AAdopt: TRelayAdopt);
begin
  FId := AId;
  FSk := ASk;
  FPk := APk;
  FAdopt := AAdopt;
  FLock := SyncObjs.TCriticalSection.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TRelayHost.Destroy;
begin
  StopRelay;
  WaitFor;
  FLock.Free;
  inherited Destroy;
end;

procedure TRelayHost.StopRelay;
begin
  Terminate;
  FLock.Enter;
  try
    if FWs <> nil then
      FWs.Close;   // gỡ Recv đang chờ
  finally
    FLock.Leave;
  end;
end;

procedure TRelayHost.SetState(S: Integer; const E: string);
begin
  FLock.Enter;
  FState := S;
  FErr := E;
  FLock.Leave;
end;

function TRelayHost.State(out Err: string): Integer;
begin
  FLock.Enter;
  Result := FState;
  Err := FErr;
  FLock.Leave;
end;

procedure TRelayHost.Incoming(const S, K, Ip: string);
var
  dws: TWsConn;
  a, b: TSocket;
  e: string;
begin
  dws := TWsConn.Create;
  if not dws.Open(RelayBaseUrl + '/accept?id=' + FId + '&s=' + S + '&k=' + K, e) then
  begin
    dws.Free;
    Exit;
  end;
  if not LoopPair(a, b) then
  begin
    dws.Free;
    Exit;
  end;
  TRelayPipe.Create(dws, b);
  FAdopt(a, 'Internet ' + Ip);   {noi18n}
end;

type
  { gửi "ping" mỗi 25 giây khi online (WinHTTP Recv chặn nên không gửi được từ luồng chính) – máy chủ tự trả "pong" khi ngủ }
  TRelayPinger = class(TThread)
  private
    FWs: TWsConn;
  protected
    procedure Execute; override;
  end;

procedure TRelayPinger.Execute;
var
  t: QWord;
begin
  t := GetTickCount64;
  while not Terminated and not FWs.Closed do
  begin
    Sleep(200);
    if GetTickCount64 - t >= 25000 then
    begin
      t := GetTickCount64;
      if not FWs.SendText('ping') then   {noi18n}
        Break;
    end;
  end;
end;

procedure TRelayHost.Execute;
var
  ws: TWsConn;
  e, d, kind: string;
  txt: Boolean;
  o: TJSONData;
  spk, nonce, mac: string;
  wait, i: Integer;
  pinger: TRelayPinger;
  r: Integer;
begin
  wait := 3;
  while not Terminated do
  begin
    SetState(1);
    ws := TWsConn.Create;
    FLock.Enter;
    FWs := ws;
    FLock.Leave;
    pinger := nil;
    try
      if not ws.Open(RelayBaseUrl + '/host?id=' + FId, e) then
      begin
        SetState(3, e);
        Continue;
      end;
      // thử thách: {t:'chal', pk, n} → {t:'auth', pk, mac}
      if ws.Recv(d, txt, 10000) <> 1 then
      begin
        SetState(3, 'no challenge');   {noi18n}
        Continue;
      end;
      spk := '';
      nonce := '';
      try
        o := GetJSON(d);
        try
          if o is TJSONObject then
          begin
            spk := HexToBin(TJSONObject(o).Get('pk', ''));
            nonce := HexToBin(TJSONObject(o).Get('n', ''));
          end;
        finally
          o.Free;
        end;
      except
      end;
      if (Length(spk) <> 32) or (nonce = '') then
      begin
        SetState(3, 'bad challenge');   {noi18n}
        Continue;
      end;
      mac := HmacSha256(X25519Shared(FSk, spk), BCat(['tdk relay auth', nonce]));
      ws.SendText('{"t":"auth","pk":' + Q(LowerCase(BinToHexStr(FPk))) + ',"mac":' + Q(LowerCase(BinToHexStr(mac))) + '}');   {noi18n}
      if (ws.Recv(d, txt, 10000) <> 1) or (Pos('"ok"', d) = 0) then
      begin
        SetState(3, 'auth');   {noi18n}
        Continue;
      end;
      SetState(2);
      wait := 3;
      pinger := TRelayPinger.Create(True);
      pinger.FWs := ws;
      pinger.FreeOnTerminate := False;
      pinger.Start;
      while not Terminated do
      begin
        r := ws.Recv(d, txt, 1000);
        if r < 0 then
          Break;
        if (r = 0) or not txt or (d = 'pong') then   {noi18n}
          Continue;
        try
          o := GetJSON(d);
          try
            if o is TJSONObject then
            begin
              kind := TJSONObject(o).Get('t', '');
              if kind = 'in' then   {noi18n}
                Incoming(TJSONObject(o).Get('s', ''), TJSONObject(o).Get('k', ''), TJSONObject(o).Get('ip', '?'));
            end;
          finally
            o.Free;
          end;
        except
        end;
      end;
      if not Terminated then
        SetState(3, _('mất kết nối máy chủ chuyển tiếp'));
    finally
      FLock.Enter;
      FWs := nil;
      FLock.Leave;
      ws.Close;
      if pinger <> nil then
      begin
        pinger.Terminate;
        pinger.WaitFor;
        pinger.Free;
      end;
      ws.Free;
      // nối lại sau 3 → 6 → 12 … ≤ 60 giây (mạng chập chờn, máy chủ bận)
      if not Terminated then
      begin
        for i := 1 to wait * 5 do
        begin
          if Terminated then
            Break;
          Sleep(200);
        end;
        wait := wait * 2;
        if wait > 60 then
          wait := 60;
      end;
    end;
  end;
  SetState(0);
end;

end.

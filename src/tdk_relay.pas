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
function RelayConnect(const Id: string; out Err: string; out Offline: Boolean; out Direct: Boolean; NoP2P: Boolean = False): TSocketStream;
{ cặp socket TCP nối nhau qua 127.0.0.1 }
function LoopPair(out A, B: TSocket): Boolean;

implementation

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, fpjson, jsonparser, tdk_crypto, tdk_x25519, tdk_proto, tdk_i18n, tdk_sys, tdk_p2p;

var
  // TRelayHost còn sống – luồng nhận kết nối chạy tách rời (tới ~30 giây) chỉ trao socket cho máy chủ khi chủ của nó chưa bị huỷ
  // (tắt "kết nối qua Internet" / thoát app giữa chừng → đóng socket, không gọi vào máy chủ đã giải phóng)
  GLiveLock: SyncObjs.TCriticalSection;
  GLive: TList;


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
  addr, mine: TInetSockAddr;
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
    // nhận đúng đầu A của mình: cổng nghe lộ trên 127.0.0.1, tiến trình khác trên máy có thể nối chen vào trước
    len := SizeOf(mine);
    if fpGetSockName(A, @mine, @len) <> 0 then
      Exit;
    len := SizeOf(addr);
    B := fpAccept(l, @addr, @len);
    if (B >= 0) and (addr.sin_port <> mine.sin_port) then
    begin
      CloseSocket(B);
      B := -1;
    end;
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
    FFirst: string;
  protected
    procedure Execute; override;
  public
    constructor Create(AWs: TWsConn; ASock: TSocket; const First: string = '');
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

constructor TRelayPipe.Create(AWs: TWsConn; ASock: TSocket; const First: string);
begin
  FWs := AWs;
  FSock := ASock;
  FFirst := First;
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
    if FFirst <> '' then
      fpSend(FSock, @FFirst[1], Length(FFirst), 0);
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

{ tin chữ hẹn gặp P2P: t, và (nếu có) mảng ứng viên c dưới dạng JSON, mã phiên tk }
function ParseMsg(const S: string; out T, Cands, Tk: string): Boolean;
var
  o: TJSONData;
begin
  Result := False;
  T := '';
  Cands := '[]';
  Tk := '';
  try
    o := GetJSON(S);
    try
      if o is TJSONObject then
      begin
        T := TJSONObject(o).Get('t', '');
        if TJSONObject(o).Find('c') <> nil then
          Cands := TJSONObject(o).Find('c').AsJSON;
        Tk := HexToBin(TJSONObject(o).Get('tk', ''));
        if (TJSONObject(o).Find('p2p') <> nil) and (TJSONObject(o).Find('p2p').JSONType = jtBoolean) then
          if TJSONObject(o).Booleans['p2p'] then
            Tk := '1';
        Result := T <> '';
      end;
    finally
      o.Free;
    end;
  except
  end;
end;

{ ---------------- máy điều khiển ---------------- }

function RelayConnect(const Id: string; out Err: string; out Offline: Boolean; out Direct: Boolean; NoP2P: Boolean): TSocketStream;
var
  ws: TWsConn;
  a, b: TSocket;
  e, d, t, c, tk, mine: string;
  txt: Boolean;
  us: TP2PSock;
  peer: TInetSockAddr;
  ok: Boolean;
begin
  Result := nil;
  Offline := False;
  Direct := False;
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
  // máy chủ báo trước máy kia có hỗ trợ P2P không ({t:'peer', p2p}) → hẹn gặp rồi đục NAT; không được thì ở lại relay
  if (ws.Recv(d, txt, 8000) = 1) and txt and ParseMsg(d, t, c, tk) and (t = 'peer') and (tk = '1') and not NoP2P and P2PEnabled then   {noi18n}
  begin
    us := TP2PSock.Create;
    tk := RandomBytes(16);
    mine := us.Candidates;
    Dbg('p2p: my candidates ' + mine);   {noi18n}
    ok := ws.SendText('{"t":"p2p","tk":"' + LowerCase(BinToHexStr(tk)) + '","c":' + mine + '}') and   {noi18n}
      (ws.Recv(d, txt, 10000) = 1) and txt and ParseMsg(d, t, c, e) and (t = 'p2p');   {noi18n}
    if ok then
    begin
      Dbg('p2p: peer candidates ' + c);   {noi18n}
      ok := P2PPunchClient(us, tk, c, 3000, peer);
    end;
    if ok then
    begin
      // báo máy kia dùng đường P2P, chờ nó sẵn sàng rồi bỏ kênh relay
      ok := ws.SendText('{"t":"p2p-use"}') and (ws.Recv(d, txt, 10000) = 1) and txt and ParseMsg(d, t, c, e) and (t = 'p2p-ready');   {noi18n}
      if ok and LoopPair(a, b) then
      begin
        Dbg('p2p: direct ' + AddrStr(peer));   {noi18n}
        ws.Close;
        ws.Free;
        TRudpConn.Create(us, peer, tk, b);
        Direct := True;
        Exit(TSocketStream.Create(a));
      end;
    end
    else
      ws.SendText('{"t":"p2p-no"}');   {noi18n}
    us.Free;
    if ws.Closed then
    begin
      Err := _('Không nối được máy chủ chuyển tiếp (mạng chặn hoặc không có Internet): ') + 'p2p';   {noi18n}
      ws.Free;
      Exit;
    end;
    Dbg('p2p: fallback relay');   {noi18n}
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
  GLiveLock.Enter;
  GLive.Add(Self);
  GLiveLock.Leave;
  inherited Create(False);
end;

destructor TRelayHost.Destroy;
begin
  GLiveLock.Enter;
  GLive.Remove(Self);
  GLiveLock.Leave;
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

type
  { một kết nối đến qua relay: hẹn gặp P2P (nếu máy kia muốn) rồi trao socket cho THostServer – luồng riêng, không chặn kết nối điều khiển }
  TRelayIncoming = class(TThread)
  private
    FUrl, FIp: string;
    FOwner: TRelayHost;
    procedure Adopt(S: TSocket; const Addr: string);
  protected
    procedure Execute; override;
  public
    constructor Create(const AUrl, AIp: string; AOwner: TRelayHost);
  end;

constructor TRelayIncoming.Create(const AUrl, AIp: string; AOwner: TRelayHost);
begin
  FUrl := AUrl;
  FIp := AIp;
  FOwner := AOwner;
  FreeOnTerminate := True;
  inherited Create(False);
end;

procedure TRelayIncoming.Adopt(S: TSocket; const Addr: string);
begin
  GLiveLock.Enter;
  try
    if GLive.IndexOf(FOwner) >= 0 then
      FOwner.FAdopt(S, Addr)
    else
      CloseSocket(S);
  finally
    GLiveLock.Leave;
  end;
end;

procedure TRelayIncoming.Execute;
var
  dws: TWsConn;
  a, b: TSocket;
  e, d, t, c, tk, x: string;
  txt: Boolean;
  us: TP2PSock;
  resp: TP2PResponder;
  peer: TInetSockAddr;
  r: Integer;
begin
  dws := TWsConn.Create;
  if not dws.Open(FUrl, e) then
  begin
    dws.Free;
    Exit;
  end;
  // tin đầu của máy kia: hẹn gặp P2P (chữ) hoặc đã là dữ liệu tDK1 (bản cũ / không P2P)
  r := dws.Recv(d, txt, 15000);
  if r <> 1 then
  begin
    dws.Free;
    Exit;
  end;
  if txt and ParseMsg(d, t, c, tk) and (t = 'p2p') and (Length(tk) = 16) and P2PEnabled then   {noi18n}
  begin
    us := TP2PSock.Create;
    dws.SendText('{"t":"p2p","c":' + us.Candidates + '}');   {noi18n}
    resp := TP2PResponder.Create(us, tk, c);
    d := '';
    t := '';
    // chờ máy điều khiển quyết định (nó đục NAT tối đa ~3 giây)
    while (dws.Recv(x, txt, 15000) = 1) do
      if txt and ParseMsg(x, t, c, e) and ((t = 'p2p-use') or (t = 'p2p-no')) then   {noi18n}
        Break
      else if not txt then
      begin
        d := x;   // dữ liệu tDK1 tới sớm → ở relay
        t := 'p2p-no';   {noi18n}
        Break;
      end;
    // dừng thăm dò trước khi luồng tin cậy dùng socket
    resp.Terminate;
    resp.WaitFor;
    if (t = 'p2p-use') and resp.Chosen(peer) and LoopPair(a, b) then   {noi18n}
    begin
      resp.Free;
      TRudpConn.Create(us, peer, tk, b);
      dws.SendText('{"t":"p2p-ready"}');   {noi18n}
      Sleep(200);   // để tin "ready" kịp đi trước khi đóng kênh relay
      dws.Close;
      dws.Free;
      Adopt(a, 'P2P ' + FIp);   {noi18n}
      Exit;
    end;
    resp.Free;
    us.Free;
    if t = 'p2p-use' then   {noi18n}
      dws.SendText('{"t":"p2p-relay"}');   // không chọn được đường → báo máy kia ở lại relay   {noi18n}
    if dws.Closed then
    begin
      dws.Free;
      Exit;
    end;
    txt := d = '';
  end;
  if txt then
    d := '';
  if not LoopPair(a, b) then
  begin
    dws.Free;
    Exit;
  end;
  TRelayPipe.Create(dws, b, d);
  Adopt(a, 'Internet ' + FIp);   {noi18n}
end;

procedure TRelayHost.Incoming(const S, K, Ip: string);
begin
  TRelayIncoming.Create(RelayBaseUrl + '/accept?id=' + FId + '&s=' + S + '&k=' + K, Ip, Self);
end;

type
  { gửi "ping" mỗi 25 giây khi online (WinHTTP Recv chặn nên không gửi được từ luồng chính) – máy chủ tự trả "pong" khi ngủ }
  TRelayPinger = class(TThread)
  private
    FWs: TWsConn;
    FPong: QWord;   // lần cuối máy chủ trả lời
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
      // máy vừa ngủ dậy / đổi mạng: đường cũ đã chết mà hệ điều hành chưa biết → cắt để nối lại
      if t - FPong > 80000 then
      begin
        FWs.Close;
        Break;
      end;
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
      ws.SendText('{"t":"auth","pk":' + Q(LowerCase(BinToHexStr(FPk))) + ',"mac":' + Q(LowerCase(BinToHexStr(mac))) + ',"p2p":' + IfThen(P2PEnabled, 'true', 'false') + '}');   {noi18n}
      if (ws.Recv(d, txt, 10000) <> 1) or (Pos('"ok"', d) = 0) then
      begin
        SetState(3, 'auth');   {noi18n}
        Continue;
      end;
      SetState(2);
      wait := 3;
      pinger := TRelayPinger.Create(True);
      pinger.FWs := ws;
      pinger.FPong := GetTickCount64;
      pinger.FreeOnTerminate := False;
      pinger.Start;
      while not Terminated do
      begin
        r := ws.Recv(d, txt, 1000);
        if r < 0 then
          Break;
        if r > 0 then
          pinger.FPong := GetTickCount64;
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

initialization
  GLiveLock := SyncObjs.TCriticalSection.Create;
  GLive := TList.Create;

finalization
  GLive.Free;
  GLiveLock.Free;

end.

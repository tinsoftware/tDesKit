{ tDesKit – WebSocket client tối giản cho máy chủ chuyển tiếp (tdk_relay). Không phụ thuộc LCL.
  - Windows: WinHTTP WebSocket có sẵn của Windows 8+ (TLS, proxy hệ thống) – không cần thêm DLL OpenSSL.
  - Linux / macOS: socket + OpenSSL (opensslsockets của FPC, tìm cả libssl.so.3) cho wss://, ws:// đi thẳng; tự bắt tay HTTP Upgrade
    và đóng / mở khung (client luôn che mặt nạ – RFC 6455). Một khoá cho đọc + ghi: SSL không cho hai luồng đọc / ghi cùng lúc.
  Dữ liệu bên trong là kênh tDK1 đã mã hóa đầu cuối – TLS chỉ để qua được proxy / tường lửa, không kiểm chứng chỉ (kẻ chen giữa
  chỉ thấy byte đã mã hóa, không giả được máy kia vì bắt tay tDK1 kiểm khoá máy / ID). }
unit tdk_ws;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs;

type
  TWsConn = class
  private
    FLock: TCriticalSection;
    FClosed: Boolean;
    FStatus: Integer;
    {$IFDEF WINDOWS}
    FSession, FConnect, FWs: Pointer;
    {$ELSE}
    FSock: TObject;          // TInetSocket
    FHnd: TObject;           // TOpenSSLSocketHandler (wss://) – để hỏi SSL còn byte chưa đọc
    FBuf: string;            // byte đã đọc chưa xử lý
    function RawRead(Max: Integer): string;
    function RawWrite(const S: string): Boolean;
    function Need(N: Integer): Boolean;
    function SendFrame(Op: Byte; const Data: string): Boolean;
    {$ENDIF}
  public
    constructor Create;
    destructor Destroy; override;
    { url: ws://host[:port]/path?query hoặc wss://… ; False + Err; HttpStatus = mã HTTP trả về (404 máy kia không online, 429…) }
    function Open(const Url: string; out Err: string): Boolean;
    function SendBin(const Data: string): Boolean;
    function SendText(const S: string): Boolean;
    { chờ một tin (tối đa TimeoutMs; -1 = chờ mãi): 1 có tin · 0 hết giờ · -1 đã đóng }
    function Recv(out Data: string; out IsText: Boolean; TimeoutMs: Integer): Integer;
    procedure Close;
    property HttpStatus: Integer read FStatus;
    property Closed: Boolean read FClosed;
  end;

{ tách ws(s)://host:port/path → phần; False nếu sai }
function WsParseUrl(const Url: string; out Secure: Boolean; out Host: string; out Port: Integer; out Path: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ELSE}{$IFDEF UNIX}BaseUnix, Unix,{$ENDIF} sockets, ssockets, sslsockets, openssl, opensslsockets, base64,{$ENDIF}
  tdk_crypto;

function WsParseUrl(const Url: string; out Secure: Boolean; out Host: string; out Port: Integer; out Path: string): Boolean;
var
  r, hp: string;
  i: Integer;
begin
  Result := False;
  Secure := LowerCase(Copy(Url, 1, 6)) = 'wss://';
  if Secure then
    r := Copy(Url, 7, MaxInt)
  else if LowerCase(Copy(Url, 1, 5)) = 'ws://' then
    r := Copy(Url, 6, MaxInt)
  else
    Exit;
  i := Pos('/', r);
  if i = 0 then
  begin
    hp := r;
    Path := '/';
  end
  else
  begin
    hp := Copy(r, 1, i - 1);
    Path := Copy(r, i, MaxInt);
  end;
  i := Pos(':', hp);
  if i > 0 then
  begin
    Host := Copy(hp, 1, i - 1);
    Port := StrToIntDef(Copy(hp, i + 1, 10), 0);
  end
  else
  begin
    Host := hp;
    if Secure then Port := 443 else Port := 80;
  end;
  Result := (Host <> '') and (Port > 0);
end;

constructor TWsConn.Create;
begin
  FLock := SyncObjs.TCriticalSection.Create;
end;

destructor TWsConn.Destroy;
begin
  Close;
  {$IFNDEF WINDOWS}
  FreeAndNil(FSock);
  {$ENDIF}
  FLock.Free;
  inherited Destroy;
end;

{$IFDEF WINDOWS}
const
  WH = 'winhttp.dll';
  WINHTTP_ACCESS_TYPE_DEFAULT_PROXY = 0;
  WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY = 4;
  WINHTTP_FLAG_SECURE = $00800000;
  WINHTTP_OPTION_UPGRADE_TO_WEB_SOCKET = 114;
  WINHTTP_OPTION_SECURITY_FLAGS = 31;
  WINHTTP_QUERY_STATUS_CODE = 19;
  WINHTTP_QUERY_FLAG_NUMBER = $20000000;
  WS_BINARY_MESSAGE = 0;
  WS_BINARY_FRAGMENT = 1;
  WS_UTF8_MESSAGE = 2;
  WS_UTF8_FRAGMENT = 3;
  WS_CLOSE = 4;

function WinHttpOpen(agent: PWideChar; access: DWORD; proxy, bypass: PWideChar; flags: DWORD): Pointer; stdcall; external WH;
function WinHttpConnect(s: Pointer; host: PWideChar; port: Word; res: DWORD): Pointer; stdcall; external WH;
function WinHttpOpenRequest(c: Pointer; verb, obj, ver, ref: PWideChar; acc: Pointer; flags: DWORD): Pointer; stdcall; external WH;
function WinHttpSetOption(h: Pointer; opt: DWORD; buf: Pointer; len: DWORD): BOOL; stdcall; external WH;
function WinHttpSetTimeouts(h: Pointer; res, con, snd, rcv: Integer): BOOL; stdcall; external WH;
function WinHttpSendRequest(h: Pointer; hdr: PWideChar; hlen: DWORD; opt: Pointer; olen, total: DWORD; ctx: PtrUInt): BOOL; stdcall; external WH;
function WinHttpReceiveResponse(h: Pointer; res: Pointer): BOOL; stdcall; external WH;
function WinHttpQueryHeaders(h: Pointer; level: DWORD; name: PWideChar; buf: Pointer; var len: DWORD; idx: PDWORD): BOOL; stdcall; external WH;
function WinHttpCloseHandle(h: Pointer): BOOL; stdcall; external WH;
function WinHttpWebSocketCompleteUpgrade(h: Pointer; ctx: PtrUInt): Pointer; stdcall; external WH;
function WinHttpWebSocketSend(h: Pointer; typ: DWORD; buf: Pointer; len: DWORD): DWORD; stdcall; external WH;
function WinHttpWebSocketReceive(h: Pointer; buf: Pointer; len: DWORD; out read: DWORD; out typ: DWORD): DWORD; stdcall; external WH;
function WinHttpWebSocketClose(h: Pointer; status: Word; reason: Pointer; len: DWORD): DWORD; stdcall; external WH;

function TWsConn.Open(const Url: string; out Err: string): Boolean;
var
  sec: Boolean;
  host, path: string;
  port: Integer;
  req: Pointer;
  st, len: DWORD;
  wh, wp: UnicodeString;
begin
  Result := False;
  Err := '';
  FStatus := 0;
  if not WsParseUrl(Url, sec, host, port, path) then
  begin
    Err := 'url';   {noi18n}
    Exit;
  end;
  FSession := WinHttpOpen('tDesKit', WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, nil, nil, 0);
  if FSession = nil then
    FSession := WinHttpOpen('tDesKit', WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, nil, nil, 0);   // Windows < 8.1
  if FSession = nil then
  begin
    Err := 'WinHttpOpen ' + IntToStr(GetLastError);   {noi18n}
    Exit;
  end;
  WinHttpSetTimeouts(FSession, 10000, 10000, 30000, 0);   // nhận: chờ mãi (kết nối điều khiển rảnh)
  wh := UnicodeString(host);
  FConnect := WinHttpConnect(FSession, PWideChar(wh), port, 0);
  if FConnect = nil then
  begin
    Err := 'WinHttpConnect ' + IntToStr(GetLastError);   {noi18n}
    Exit;
  end;
  wp := UnicodeString(path);
  if sec then
    req := WinHttpOpenRequest(FConnect, 'GET', PWideChar(wp), nil, nil, nil, WINHTTP_FLAG_SECURE)
  else
    req := WinHttpOpenRequest(FConnect, 'GET', PWideChar(wp), nil, nil, nil, 0);
  if req = nil then
  begin
    Err := 'WinHttpOpenRequest ' + IntToStr(GetLastError);   {noi18n}
    Exit;
  end;
  try
    WinHttpSetOption(req, WINHTTP_OPTION_UPGRADE_TO_WEB_SOCKET, nil, 0);
    if not WinHttpSendRequest(req, nil, 0, nil, 0, 0, 0) or not WinHttpReceiveResponse(req, nil) then
    begin
      Err := 'WinHttpSendRequest ' + IntToStr(GetLastError);   {noi18n}
      Exit;
    end;
    st := 0;
    len := SizeOf(st);
    WinHttpQueryHeaders(req, WINHTTP_QUERY_STATUS_CODE or WINHTTP_QUERY_FLAG_NUMBER, nil, @st, len, nil);
    FStatus := st;
    if st <> 101 then
    begin
      Err := 'HTTP ' + IntToStr(st);   {noi18n}
      Exit;
    end;
    FWs := WinHttpWebSocketCompleteUpgrade(req, 0);
    if FWs = nil then
    begin
      Err := 'WebSocketCompleteUpgrade ' + IntToStr(GetLastError);   {noi18n}
      Exit;
    end;
    Result := True;
  finally
    WinHttpCloseHandle(req);
  end;
end;

function TWsConn.SendBin(const Data: string): Boolean;
begin
  Result := (FWs <> nil) and not FClosed and
    (WinHttpWebSocketSend(FWs, WS_BINARY_MESSAGE, PChar(Data), Length(Data)) = 0);
end;

function TWsConn.SendText(const S: string): Boolean;
begin
  Result := (FWs <> nil) and not FClosed and (WinHttpWebSocketSend(FWs, WS_UTF8_MESSAGE, PChar(S), Length(S)) = 0);
end;

function TWsConn.Recv(out Data: string; out IsText: Boolean; TimeoutMs: Integer): Integer;
var
  buf: array[0..65535] of Byte;
  n, typ, e: DWORD;
  part: string;
begin
  // WinHTTP chặn tới khi có tin – nơi gọi dùng luồng riêng (TimeoutMs bỏ qua)
  Data := '';
  IsText := False;
  Result := -1;
  if (FWs = nil) or FClosed then
    Exit;
  repeat
    n := 0;
    typ := 0;
    e := WinHttpWebSocketReceive(FWs, @buf[0], SizeOf(buf), n, typ);
    if (e <> 0) or (typ = WS_CLOSE) then
    begin
      FClosed := True;
      Exit;
    end;
    SetLength(part, n);
    if n > 0 then
      Move(buf[0], part[1], n);
    Data := Data + part;
    if Length(Data) > 16 * 1024 * 1024 then   // tin quá lớn (máy chủ lỗi / bị giả) – đóng thay vì phình bộ nhớ
    begin
      FClosed := True;
      Exit(-1);
    end;
  until typ in [WS_BINARY_MESSAGE, WS_UTF8_MESSAGE];
  IsText := typ = WS_UTF8_MESSAGE;
  Result := 1;
end;

procedure TWsConn.Close;
begin
  FLock.Enter;
  try
    if FWs <> nil then
    begin
      if not FClosed then
        WinHttpWebSocketClose(FWs, 1000, nil, 0);
      WinHttpCloseHandle(FWs);
      FWs := nil;
    end;
    FClosed := True;
    if FConnect <> nil then
    begin
      WinHttpCloseHandle(FConnect);
      FConnect := nil;
    end;
    if FSession <> nil then
    begin
      WinHttpCloseHandle(FSession);
      FSession := nil;
    end;
  finally
    FLock.Leave;
  end;
end;
{$ELSE}

{ ---------- Linux / macOS: socket + OpenSSL, khung RFC 6455 tự làm ---------- }

type
  { TLS có thể đi qua proxy HTTP (CONNECT) – SNI luôn là máy chủ đích, không phải proxy }
  TTdkSsl = class(TOpenSSLSocketHandler)
  public
    Sni, ProxyTarget, ProxyAuth: string;
    function Connect: Boolean; override;
  end;

function TTdkSsl.Connect: Boolean;
var
  req, resp: string;
  c: Char;
  n: Integer;
begin
  Result := False;
  if ProxyTarget <> '' then
  begin
    req := 'CONNECT ' + ProxyTarget + ' HTTP/1.1'#13#10'Host: ' + ProxyTarget + #13#10;   {noi18n}
    if ProxyAuth <> '' then
      req := req + 'Proxy-Authorization: Basic ' + ProxyAuth + #13#10;   {noi18n}
    req := req + #13#10;
    if fpSend(Socket.Handle, @req[1], Length(req), 0) <> Length(req) then
      Exit;
    resp := '';
    repeat
      n := fpRecv(Socket.Handle, @c, 1, 0);
      if n <> 1 then
        Exit;
      resp := resp + c;
    until (Copy(resp, Length(resp) - 3, 4) = #13#10#13#10) or (Length(resp) > 16384);
    if Copy(resp, 10, 3) <> '200' then
      Exit;
  end;
  Result := InitContext(False) and CheckSSL(SSL.SetFD(Socket.Handle));
  if not Result then
    Exit;
  SSL.Ctrl(SSL_CTRL_SET_TLSEXT_HOSTNAME, TLSEXT_NAMETYPE_host_name, PAnsiChar(AnsiString(Sni)));
  Result := CheckSSL(SSL.Connect) and DoVerifyCert;
  if Result then
    SetSSLActive(True);
end;

{ proxy HTTP cho wss:// theo https_proxy / HTTPS_PROXY (bỏ qua máy trong no_proxy) – mạng công ty, máy ảo… }
function ProxyFor(const Host: string; out PHost: string; out PPort: Integer; out Auth: string): Boolean;
var
  v, np, e, hp: string;
  i: Integer;
begin
  Result := False;
  v := SysUtils.GetEnvironmentVariable('https_proxy');
  if v = '' then
    v := SysUtils.GetEnvironmentVariable('HTTPS_PROXY');
  if v = '' then
    Exit;
  np := LowerCase(SysUtils.GetEnvironmentVariable('no_proxy') + ',' + SysUtils.GetEnvironmentVariable('NO_PROXY'));
  for e in np.Split([',']) do
  begin
    hp := Trim(e);
    if hp = '' then
      Continue;
    if hp = '*' then
      Exit;
    if hp[1] = '*' then
      Delete(hp, 1, 1);
    if (LowerCase(Host) = hp) or ((hp[1] = '.') and (Copy(LowerCase(Host), Length(Host) - Length(hp) + 1, MaxInt) = hp)) then
      Exit;
  end;
  i := Pos('://', v);
  if i > 0 then
    Delete(v, 1, i + 2);
  i := Pos('/', v);
  if i > 0 then
    v := Copy(v, 1, i - 1);
  Auth := '';
  i := Pos('@', v);
  if i > 0 then
  begin
    Auth := EncodeStringBase64(Copy(v, 1, i - 1));
    Delete(v, 1, i);
  end;
  i := Pos(':', v);
  if i > 0 then
  begin
    PHost := Copy(v, 1, i - 1);
    PPort := StrToIntDef(Copy(v, i + 1, 6), 8080);
  end
  else
  begin
    PHost := v;
    PPort := 8080;
  end;
  Result := PHost <> '';
end;

procedure AddSsl3;
var
  i: Integer;
begin
  // FPC 3.2.2 chỉ biết libssl.so.1.1 / 1.0 – Ubuntu 22.04+ / Debian 12+ chỉ có bản .3
  for i := Low(DLLVersions) to High(DLLVersions) do
    if DLLVersions[i] = '.3' then
      Exit;
  for i := High(DLLVersions) downto Low(DLLVersions) + 2 do
    DLLVersions[i] := DLLVersions[i - 1];
  DLLVersions[Low(DLLVersions) + 1] := '.3';
end;

function IfThen(C: Boolean; const A, B: string): string;
begin
  if C then Result := A else Result := B;
end;

function TWsConn.RawWrite(const S: string): Boolean;
var
  p, n: Integer;
begin
  Result := False;
  p := 1;
  while p <= Length(S) do
  begin
    n := TInetSocket(FSock).Write(S[p], Length(S) - p + 1);
    if n <= 0 then
      Exit;
    Inc(p, n);
  end;
  Result := True;
end;

function TWsConn.RawRead(Max: Integer): string;
var
  n: Integer;
begin
  SetLength(Result, Max);
  n := TInetSocket(FSock).Read(Result[1], Max);
  if n <= 0 then
    Result := ''
  else
    SetLength(Result, n);
end;

{ đảm bảo FBuf có ít nhất N byte (chặn đọc) }
function TWsConn.Need(N: Integer): Boolean;
var
  s: string;
begin
  while Length(FBuf) < N do
  begin
    s := RawRead(65536);
    if s = '' then
      Exit(False);
    FBuf := FBuf + s;
  end;
  Result := True;
end;

function TWsConn.SendFrame(Op: Byte; const Data: string): Boolean;
var
  h, mask, body: string;
  n, i: Integer;
begin
  n := Length(Data);
  h := Chr($80 or Op);
  if n < 126 then
    h := h + Chr($80 or n)
  else if n < 65536 then
    h := h + Chr($80 or 126) + Chr(n shr 8) + Chr(n and $FF)
  else
    h := h + Chr($80 or 127) + #0#0#0#0 + Chr((n shr 24) and $FF) + Chr((n shr 16) and $FF) + Chr((n shr 8) and $FF) + Chr(n and $FF);
  mask := RandomBytes(4);
  SetLength(body, n);
  for i := 1 to n do
    body[i] := Chr(Ord(Data[i]) xor Ord(mask[((i - 1) and 3) + 1]));
  FLock.Enter;
  try
    Result := not FClosed and RawWrite(h + mask + body);
  finally
    FLock.Leave;
  end;
end;

function TWsConn.Open(const Url: string; out Err: string): Boolean;
var
  sec: Boolean;
  host, path, key, req, hdr: string;
  port, i: Integer;
  hnd: TSocketHandler;
  ph, pa: string;
  pp: Integer;
  tv: TTimeVal;
begin
  Result := False;
  Err := '';
  FStatus := 0;
  if not WsParseUrl(Url, sec, host, port, path) then
  begin
    Err := 'url';   {noi18n}
    Exit;
  end;
  try
    if sec then
    begin
      AddSsl3;
      hnd := TTdkSsl.Create;
      TTdkSsl(hnd).Sni := host;
      FHnd := hnd;
      if ProxyFor(host, ph, pp, pa) then
      begin
        TTdkSsl(hnd).ProxyTarget := host + ':' + IntToStr(port);
        TTdkSsl(hnd).ProxyAuth := pa;
        FSock := TInetSocket.Create(ph, pp, 10000, hnd);
      end
      else
        FSock := TInetSocket.Create(host, port, 10000, hnd);
      TInetSocket(FSock).Connect;   // có handler thì FPC không tự nối
    end
    else
      FSock := TInetSocket.Create(host, port, 10000);
  except
    on E: Exception do
    begin
      Err := E.Message;
      FreeAndNil(FSock);
      Exit;
    end;
  end;
  // hạn đọc 30 giây: mạng chết giữa một khung / bản ghi TLS thì Recv (đang giữ khoá) không treo mãi kéo theo Close / gửi ping
  tv.tv_sec := 30;
  tv.tv_usec := 0;
  fpsetsockopt(TInetSocket(FSock).Handle, SOL_SOCKET, SO_RCVTIMEO, @tv, SizeOf(tv));
  key := EncodeStringBase64(RandomBytes(16));
  req := 'GET ' + path + ' HTTP/1.1'#13#10'Host: ' + host + IfThen(((not sec) and (port <> 80)) or (sec and (port <> 443)), ':' + IntToStr(port), '') +
    #13#10'Upgrade: websocket'#13#10'Connection: Upgrade'#13#10'Sec-WebSocket-Key: ' + key +
    #13#10'Sec-WebSocket-Version: 13'#13#10'User-Agent: tDesKit'#13#10#13#10;   {noi18n}
  if not RawWrite(req) then
  begin
    Err := 'send';   {noi18n}
    Exit;
  end;
  FBuf := '';
  repeat
    i := Pos(#13#10#13#10, FBuf);
    if i > 0 then
      Break;
    hdr := RawRead(4096);
    if hdr = '' then
    begin
      Err := 'no response';   {noi18n}
      Exit;
    end;
    FBuf := FBuf + hdr;
  until Length(FBuf) > 16384;
  i := Pos(#13#10#13#10, FBuf);
  if i = 0 then
  begin
    Err := 'bad response';   {noi18n}
    Exit;
  end;
  hdr := Copy(FBuf, 1, i);
  Delete(FBuf, 1, i + 3);
  FStatus := StrToIntDef(Copy(hdr, 10, 3), 0);   // "HTTP/1.1 101 …"
  if FStatus <> 101 then
  begin
    Err := 'HTTP ' + IntToStr(FStatus);   {noi18n}
    Exit;
  end;
  Result := True;
end;

function TWsConn.SendBin(const Data: string): Boolean;
begin
  Result := SendFrame(2, Data);
end;

function TWsConn.SendText(const S: string): Boolean;
begin
  Result := SendFrame(1, S);
end;

function TWsConn.Recv(out Data: string; out IsText: Boolean; TimeoutMs: Integer): Integer;
var
  b0, b1, op: Byte;
  len: QWord;
  hl, i: Integer;
  fin: Boolean;
  t0: QWord;
  fds: TFDSet;
  tv: TTimeVal;
  ready: Boolean;
  payload: string;
begin
  Data := '';
  IsText := False;
  Result := -1;
  t0 := GetTickCount64;
  repeat
    if FClosed or (FSock = nil) then
      Exit;
    // có sẵn byte (trong FBuf hoặc bộ đệm SSL) hay socket có dữ liệu? – không giữ khoá khi chờ
    FLock.Enter;
    try
      ready := Length(FBuf) > 0;
      if not ready and (FHnd <> nil) and (TOpenSSLSocketHandler(FHnd).SSL <> nil) then
        ready := TOpenSSLSocketHandler(FHnd).SSL.Pending > 0;
    finally
      FLock.Leave;
    end;
    if not ready then
    begin
      fpFD_ZERO(fds);
      fpFD_SET(TInetSocket(FSock).Handle, fds);
      tv.tv_sec := 0;
      tv.tv_usec := 20000;
      ready := fpSelect(TInetSocket(FSock).Handle + 1, @fds, nil, nil, @tv) > 0;
      if not ready then
      begin
        if (TimeoutMs >= 0) and (GetTickCount64 - t0 >= QWord(TimeoutMs)) then
          Exit(0);
        Continue;
      end;
    end;
    // đọc trọn một tin (các khung tiếp nối) – dữ liệu đã tới nên chờ phần còn lại là ngắn
    FLock.Enter;
    try
      repeat
        if not Need(2) then
        begin
          FClosed := True;
          Exit(-1);
        end;
        b0 := Ord(FBuf[1]);
        b1 := Ord(FBuf[2]);
        fin := (b0 and $80) <> 0;
        op := b0 and $0F;
        len := b1 and $7F;
        hl := 2;
        if len = 126 then
        begin
          if not Need(4) then Exit(-1);
          len := (Ord(FBuf[3]) shl 8) or Ord(FBuf[4]);
          hl := 4;
        end
        else if len = 127 then
        begin
          if not Need(10) then Exit(-1);
          len := 0;
          for i := 3 to 10 do
            len := (len shl 8) or Ord(FBuf[i]);
          hl := 10;
        end;
        if (b1 and $80) <> 0 then
          Inc(hl, 4);   // máy chủ không được che – vẫn bỏ qua cho an toàn
        if len > 16 * 1024 * 1024 then
        begin
          FClosed := True;
          Exit(-1);
        end;
        if not Need(hl + Integer(len)) then
        begin
          FClosed := True;
          Exit(-1);
        end;
        payload := Copy(FBuf, hl + 1, len);
        Delete(FBuf, 1, hl + Integer(len));
        case op of
          8:
            begin
              FClosed := True;
              Exit(-1);
            end;
          9: RawWrite(#$8A#$80 + RandomBytes(4));   // ping → pong (che mặt nạ rỗng)
          10: ;
        else
          begin
            if op in [1, 2] then
              IsText := op = 1;
            Data := Data + payload;
            if Length(Data) > 16 * 1024 * 1024 then
            begin
              FClosed := True;   // tin ghép từ nhiều khung quá lớn
              Exit(-1);
            end;
            if fin then
              Exit(1);
          end;
        end;
      until False;
    finally
      FLock.Leave;
    end;
  until False;
end;

procedure TWsConn.Close;
begin
  // không giải phóng socket ở đây – luồng khác có thể đang chờ trong Recv; chỉ ngắt, giải phóng trong destructor
  // ngắt chiều đọc trước, ngoài khoá: Recv đang giữ khoá chờ dữ liệu sẽ trả lỗi ngay, Close không phải đợi nó
  if (FSock <> nil) and not FClosed then
    fpShutdown(TInetSocket(FSock).Handle, 0);
  FLock.Enter;
  try
    if (FSock <> nil) and not FClosed then
    begin
      RawWrite(#$88#$80 + RandomBytes(4));
      fpShutdown(TInetSocket(FSock).Handle, 2);
    end;
    FClosed := True;
  finally
    FLock.Leave;
  end;
end;
{$ENDIF}

{$IFDEF UNIX}
initialization
  // socket / TLS bị đóng giữa chừng → write trả lỗi thay vì SIGPIPE giết cả app
  fpSignal(SIGPIPE, signalhandler(SIG_IGN));
{$ENDIF}
end.

{ tDesKit – tìm TV trong mạng nội bộ: dò cổng của app tDesKit trên TV (8765), của gỡ lỗi Android (5555) và của điều khiển từ xa Android TV
  (6466 – TV Android / Google TV nào cũng mở, kể cả khi chưa bật gỡ lỗi), hỏi tên TV. Chỉ dò dải địa chỉ riêng của chính máy này,
  chỉ mở rồi đóng kết nối, không gửi khóa ghép cho máy lạ. Không phụ thuộc LCL. }
unit tdk_tvfind;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TTvFound = record
    Ip, Name, Id: string;
    AppVer: string;            // app tDesKit đang mở trên TV; '' = không thấy
    AdbPort: Integer;          // 0 = chưa bật gỡ lỗi
    NeedPair: Boolean;         // gỡ lỗi không dây kiểu mới: phải ghép bằng mã 6 số trước
  end;
  TTvFounds = array of TTvFound;
  TStopCheck = function: Boolean of object;

{ AppOnly: chỉ tìm TV đang mở app tDesKit. Extra: địa chỉ hỏi thêm (TV đã nhớ), kể cả khi khác dải mạng của máy này }
function TvScan(AppOnly: Boolean; Stop: TStopCheck; const Extra: TStringArray = nil): TTvFounds;
{ các dải mạng của máy này, VD 192.168.2.x }
function TvNets: TStringArray;
{ hỏi app tDesKit ở địa chỉ này; False nếu không phải TV chạy app từ 0.6.1 }
function TvWho(const Ip: string; var F: TTvFound): Boolean;
{ mã nhận diện TV suy từ khóa ghép – khớp WebServer.idOf của app TV }
function TvIdOf(const Token: string): string;
function LanIp(const Ip: string): Boolean;
{ cổng có mở không (chờ tối đa WAIT_MS) }
function OpenPort(const Ip: string; Port: Integer): Boolean;

implementation

uses
  {$IFDEF WINDOWS}WinSock2,{$ELSE}BaseUnix,{$ENDIF}
  Math, StrUtils, SyncObjs, Sockets, fphttpclient, fpjson, jsonparser, tdk_netif, tkit_sha256;

const
  P_APP = 8765;
  P_ADB = 5555;
  P_TV = 6466;
  { TV nối Wi-Fi đang tiết kiệm điện hay bỏ lỡ gói đầu; hệ điều hành gửi lại sau 1 giây, nên phải chờ quá mốc đó }
  WAIT_MS = 2600;
  AT_ONCE = 16;                // số máy mỗi luồng hỏi cùng lúc (× 3 cổng, dưới mức 64 socket của Windows)

type
  TProbe = record
    Ip: string;
    Port: Integer;
    H: TSocket;
    Wait, Open: Boolean;
  end;
  TProbes = array of TProbe;

  TScanJob = class
    Lock: TCriticalSection;
    Ips: TStringList;
    Next: Integer;
    AppOnly: Boolean;
    Stop: TStopCheck;
    Res: TTvFounds;
    function Take(out A: TStringArray): Boolean;
    procedure Put(const F: TTvFound);
  end;

  TScanThread = class(TThread)
  private
    FJob: TScanJob;
  protected
    procedure Execute; override;
  public
    constructor Create(AJob: TScanJob);
  end;

function LanIp(const Ip: string): Boolean;
var
  p: TStringArray;
  a: Integer;
begin
  p := Ip.Split(['.']);
  Result := (Length(p) = 4) and (StartsStr('10.', Ip) or StartsStr('192.168.', Ip) or
    ((p[0] = '172') and TryStrToInt(p[1], a) and (a >= 16) and (a <= 31)));
end;

function TvIdOf(const Token: string): string;
begin
  Result := LowerCase(Copy(Sha256String('tdk-tv-id:' + Token), 1, 16));   {noi18n}
end;

{ không dùng kết nối có hẹn giờ của ssockets: FPC 3.2.2 bỏ phần lẻ dưới một giây (500 ms thành 0) nên chỉ thấy máy trả lời tức thì }
{$IFDEF WINDOWS}
function StartConn(H: TSocket; const A: TInetSockAddr): Boolean;
var
  v: LongWord;
begin
  v := 1;
  ioctlsocket(H, LongInt(FIONBIO), @v);
  Result := (fpConnect(H, @A, SizeOf(A)) = 0) or (SocketError = WSAEWOULDBLOCK);
end;

procedure WaitConn(var P: TProbes; Ms: Integer);
var
  w, e: TFDSet;
  tv: TTimeVal;
  i: Integer;
begin
  FD_ZERO(w);
  FD_ZERO(e);
  for i := 0 to High(P) do
    if P[i].Wait then
    begin
      FD_SET(P[i].H, w);
      FD_SET(P[i].H, e);
    end;
  tv.tv_sec := Ms div 1000;
  tv.tv_usec := (Ms mod 1000) * 1000;
  if select(0, nil, @w, @e, @tv) <= 0 then
    Exit;
  for i := 0 to High(P) do
    if P[i].Wait and (FD_ISSET(P[i].H, w) or FD_ISSET(P[i].H, e)) then
    begin
      P[i].Wait := False;
      P[i].Open := FD_ISSET(P[i].H, w);
    end;
end;
{$ELSE}
function StartConn(H: TSocket; const A: TInetSockAddr): Boolean;
begin
  FpFcntl(H, F_SETFL, FpFcntl(H, F_GETFL, 0) or O_NONBLOCK);
  Result := (fpConnect(H, @A, SizeOf(A)) = 0) or (SocketError = ESysEINPROGRESS);
end;

procedure WaitConn(var P: TProbes; Ms: Integer);
var
  f: array of tpollfd;
  k: array of Integer;
  i, n: Integer;
  e, len: LongInt;
begin
  f := nil;
  k := nil;
  SetLength(f, Length(P));
  SetLength(k, Length(P));
  n := 0;
  for i := 0 to High(P) do
    if P[i].Wait then
    begin
      f[n].fd := P[i].H;
      f[n].events := POLLOUT;
      f[n].revents := 0;
      k[n] := i;
      Inc(n);
    end;
  if fpPoll(@f[0], n, Ms) <= 0 then
    Exit;
  for i := 0 to n - 1 do
    if f[i].revents <> 0 then
    begin
      e := -1;
      len := SizeOf(e);
      fpgetsockopt(P[k[i]].H, SOL_SOCKET, SO_ERROR, @e, @len);
      P[k[i]].Wait := False;
      P[k[i]].Open := e = 0;
    end;
end;
{$ENDIF}

{ thử mở nhiều cổng cùng lúc, chờ chung tối đa Ms }
procedure ProbeAll(var P: TProbes; Ms: Integer; Stop: TStopCheck);
var
  i, left: Integer;
  a: TInetSockAddr;
  t0: QWord;
begin
  for i := 0 to High(P) do
  begin
    P[i].Open := False;
    P[i].H := fpSocket(AF_INET, SOCK_STREAM, 0);
    a := Default(TInetSockAddr);
    a.sin_family := AF_INET;
    a.sin_port := htons(P[i].Port);
    a.sin_addr := StrToNetAddr(P[i].Ip);
    P[i].Wait := (P[i].H <> TSocket(-1)) and StartConn(P[i].H, a);
  end;
  t0 := GetTickCount64;
  repeat
    left := 0;
    for i := 0 to High(P) do
      Inc(left, Ord(P[i].Wait));
    if (left = 0) or (GetTickCount64 - t0 >= QWord(Ms)) or (Assigned(Stop) and Stop()) then
      Break;
    WaitConn(P, 200);
  until False;
  for i := 0 to High(P) do
    if P[i].H <> TSocket(-1) then
      CloseSocket(P[i].H);
end;

function OpenPort(const Ip: string; Port: Integer): Boolean;
var
  p: TProbes;
begin
  p := nil;
  SetLength(p, 1);
  p[0].Ip := Ip;
  p[0].Port := Port;
  ProbeAll(p, WAIT_MS, nil);
  Result := p[0].Open;
end;

{ chỉ gọi khi cổng đã mở được: không đặt hẹn giờ kết nối (xem trên) }
function AskText(const Url: string): string;
var
  c: TFPHTTPClient;
begin
  Result := '';
  c := TFPHTTPClient.Create(nil);
  try
    c.IOTimeout := 4000;
    c.AllowRedirect := False;
    try
      Result := c.Get(Url);
    except
      Result := '';
    end;
  finally
    c.Free;
  end;
end;

function AskObj(const Url: string): TJSONObject;
var
  d: TJSONData;
  t: string;
begin
  Result := nil;
  t := AskText(Url);
  if (t = '') or (Length(t) > 65536) or (t[1] <> '{') then
    Exit;
  d := nil;
  try
    d := GetJSON(t);
  except
    d := nil;
  end;
  if d is TJSONObject then
    Result := TJSONObject(d)
  else
    d.Free;
end;

{ tên do thiết bị khác trong mạng gửi về: chỉ giữ một dòng ngắn }
function CleanName(const T: string): string;
var
  i: Integer;
begin
  Result := Trim(Copy(T, 1, 80));
  for i := 1 to Length(Result) do
    if Result[i] < ' ' then
      Result[i] := ' ';
end;

function WhoAt(const Ip: string; var F: TTvFound): Boolean;
var
  o: TJSONObject;
begin
  Result := False;
  o := AskObj('http://' + Ip + ':' + IntToStr(P_APP) + '/api/who');   {noi18n}
  if o = nil then
    Exit;
  try
    if o.Get('app', '') <> 'tDesKit-TV' then   {noi18n}
      Exit;
    F.Ip := Ip;
    F.AppVer := CleanName(o.Get('version', ''));
    F.Id := CleanName(o.Get('id', ''));
    if CleanName(o.Get('name', '')) <> '' then
      F.Name := CleanName(o.Get('name', ''));
    Result := True;
  finally
    o.Free;
  end;
end;

function TvWho(const Ip: string; var F: TTvFound): Boolean;
begin
  Result := OpenPort(Ip, P_APP) and WhoAt(Ip, F);
end;

function TScanJob.Take(out A: TStringArray): Boolean;
begin
  A := nil;
  Lock.Enter;
  try
    if Assigned(Stop) and Stop() then
      Exit(False);
    while (Next < Ips.Count) and (Length(A) < AT_ONCE) do
    begin
      SetLength(A, Length(A) + 1);
      A[High(A)] := Ips[Next];
      Inc(Next);
    end;
    Result := A <> nil;
  finally
    Lock.Leave;
  end;
end;

procedure TScanJob.Put(const F: TTvFound);
begin
  Lock.Enter;
  try
    SetLength(Res, Length(Res) + 1);
    Res[High(Res)] := F;
  finally
    Lock.Leave;
  end;
end;

constructor TScanThread.Create(AJob: TScanJob);
begin
  FJob := AJob;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TScanThread.Execute;
const
  PORTS: array[0..2] of Integer = (P_APP, P_TV, P_ADB);
var
  a: TStringArray;
  p: TProbes;
  f: TTvFound;
  o: TJSONObject;
  i, k, n: Integer;
  app: Boolean;
begin
  n := IfThen(FJob.AppOnly, 1, 3);
  while FJob.Take(a) do
  begin
    p := nil;
    SetLength(p, Length(a) * n);
    for i := 0 to High(p) do
    begin
      p[i].Ip := a[i div n];
      p[i].Port := PORTS[i mod n];
    end;
    ProbeAll(p, WAIT_MS, FJob.Stop);
    for i := 0 to High(a) do
    begin
      f := Default(TTvFound);
      f.Ip := a[i];
      app := p[i * n].Open and WhoAt(f.Ip, f);
      if FJob.AppOnly then
      begin
        if app then
          FJob.Put(f);
        Continue;
      end;
      k := i * n;
      if p[k + 2].Open then
        f.AdbPort := P_ADB;
      if not (app or p[k + 1].Open or p[k + 2].Open) then
        Continue;
      if (f.Name = '') and OpenPort(f.Ip, 8008) then
      begin
        // phần Google Cast có sẵn trên TV cho biết tên đặt trong Cài đặt
        o := AskObj('http://' + f.Ip + ':8008/setup/eureka_info?params=name');   {noi18n}
        if o <> nil then
        try
          f.Name := CleanName(o.Get('name', ''));
        finally
          o.Free;
        end;
      end;
      FJob.Put(f);
    end;
  end;
end;

function TvNets: TStringArray;
var
  n: TNetIf;
  b, x: string;
  has: Boolean;
begin
  Result := nil;
  for n in LocalNets do
    if LanIp(n.Addr) then
    begin
      b := Copy(n.Addr, 1, RPos('.', n.Addr)) + 'x';
      has := False;
      for x in Result do
        has := has or (x = b);
      if not has then
        Insert(b, Result, Length(Result));
    end;
end;

function TvScan(AppOnly: Boolean; Stop: TStopCheck; const Extra: TStringArray): TTvFounds;
var
  j: TScanJob;
  nets: TNetIfs;
  own: TStringList;
  t: array of TScanThread;
  i, k: Integer;
  b: string;
  x: TTvFound;
begin
  j := TScanJob.Create;
  j.Lock := TCriticalSection.Create;
  j.Ips := TStringList.Create;
  own := TStringList.Create;
  try
    j.AppOnly := AppOnly;
    j.Stop := Stop;
    for b in Extra do
      if LanIp(b) and (j.Ips.IndexOf(b) < 0) then
        j.Ips.Add(b);
    nets := LocalNets;
    for i := 0 to High(nets) do
      if LanIp(nets[i].Addr) and (own.Count < 8) then
      begin
        b := Copy(nets[i].Addr, 1, RPos('.', nets[i].Addr));
        if own.IndexOf(b) < 0 then
        begin
          own.Add(b);
          for k := 1 to 254 do
            if (b + IntToStr(k) <> nets[i].Addr) and (j.Ips.IndexOf(b + IntToStr(k)) < 0) then
              j.Ips.Add(b + IntToStr(k));
        end;
      end;
    if GetEnvironmentVariable('TDK_TV_SCAN') <> '' then
    begin
      // chỉ để thử: danh sách địa chỉ thay cho cả dải mạng
      j.Ips.Clear;
      j.Ips.CommaText := GetEnvironmentVariable('TDK_TV_SCAN');
    end;
    t := nil;
    // Linux giới hạn 1024 tệp mở mỗi chương trình nên hỏi ít máy hơn cùng lúc
    SetLength(t, Min({$IFDEF WINDOWS}64{$ELSE}14{$ENDIF}, (j.Ips.Count + AT_ONCE - 1) div AT_ONCE));
    for i := 0 to High(t) do
    begin
      t[i] := TScanThread.Create(j);
      Sleep(15);               // rải ra, không dồn cả nghìn gói một lúc vào Wi-Fi
    end;
    for i := 0 to High(t) do
    begin
      t[i].WaitFor;
      t[i].Free;
    end;
    Result := j.Res;
  finally
    own.Free;
    j.Ips.Free;
    j.Lock.Free;
    j.Free;
  end;
  // TV có tên lên trước, rồi theo địa chỉ
  for i := 1 to High(Result) do
  begin
    x := Result[i];
    k := i - 1;
    while (k >= 0) and ((Ord(Result[k].Name = '') > Ord(x.Name = '')) or
      (Ord(Result[k].Name = '') = Ord(x.Name = '')) and (Length(Result[k].Ip) * 1000 + StrToIntDef(Copy(Result[k].Ip, RPos('.', Result[k].Ip) + 1, 3), 0) >
      Length(x.Ip) * 1000 + StrToIntDef(Copy(x.Ip, RPos('.', x.Ip) + 1, 3), 0))) do
    begin
      Result[k + 1] := Result[k];
      Dec(k);
    end;
    Result[k + 1] := x;
  end;
end;

end.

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

{ AppOnly: chỉ tìm TV đang mở app tDesKit (nhanh hơn) }
function TvScan(AppOnly: Boolean; Stop: TStopCheck): TTvFounds;
{ hỏi app tDesKit ở địa chỉ này; False nếu không phải TV chạy app từ 0.6.1 }
function TvWho(const Ip: string; var F: TTvFound): Boolean;
{ mã nhận diện TV suy từ khóa ghép – khớp WebServer.idOf của app TV }
function TvIdOf(const Token: string): string;
function LanIp(const Ip: string): Boolean;

implementation

uses
  StrUtils, SyncObjs, ssockets, fphttpclient, fpjson, jsonparser, tdk_netif, tkit_sha256;

const
  P_APP = 8765;
  P_ADB = 5555;
  P_TV = 6466;

type
  TScanJob = class
    Lock: TCriticalSection;
    Ips: TStringList;
    Next: Integer;
    AppOnly: Boolean;
    Stop: TStopCheck;
    Res: TTvFounds;
    function Take(out Ip: string): Boolean;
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

function OpenPort(const Ip: string; Port, Ms: Integer): Boolean;
var
  c: TInetSocket;
begin
  Result := False;
  try
    c := TInetSocket.Create(Ip, Port, Ms);
    c.Free;
    Result := True;
  except
  end;
end;

function AskText(const Url: string): string;
var
  c: TFPHTTPClient;
begin
  Result := '';
  c := TFPHTTPClient.Create(nil);
  try
    c.ConnectTimeout := 800;
    c.IOTimeout := 2500;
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

function TvWho(const Ip: string; var F: TTvFound): Boolean;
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

function TScanJob.Take(out Ip: string): Boolean;
begin
  Lock.Enter;
  try
    Result := (Next < Ips.Count) and not (Assigned(Stop) and Stop());
    if Result then
      Ip := Ips[Next];
    Inc(Next);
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
var
  ip: string;
  f: TTvFound;
  o: TJSONObject;
  app, tv: Boolean;
begin
  while FJob.Take(ip) do
  begin
    f := Default(TTvFound);
    f.Ip := ip;
    app := OpenPort(ip, P_APP, 500);
    if FJob.AppOnly then
    begin
      if app and TvWho(ip, f) then
        FJob.Put(f);
      Continue;
    end;
    tv := OpenPort(ip, P_TV, 500);
    if OpenPort(ip, P_ADB, 500) then
      f.AdbPort := P_ADB;
    if app then
      app := TvWho(ip, f);
    if not (app or tv or (f.AdbPort > 0)) then
      Continue;
    if f.Name = '' then
    begin
      // phần Google Cast có sẵn trên TV cho biết tên đặt trong Cài đặt
      o := AskObj('http://' + ip + ':8008/setup/eureka_info?params=name');   {noi18n}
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

function TvScan(AppOnly: Boolean; Stop: TStopCheck): TTvFounds;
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
    nets := LocalNets;
    for i := 0 to High(nets) do
      if LanIp(nets[i].Addr) and (own.Count < 4) then
      begin
        b := Copy(nets[i].Addr, 1, RPos('.', nets[i].Addr));
        if own.IndexOf(b) < 0 then
        begin
          own.Add(b);
          for k := 1 to 254 do
            if b + IntToStr(k) <> nets[i].Addr then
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
    SetLength(t, 64);
    for i := 0 to High(t) do
      t[i] := TScanThread.Create(j);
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

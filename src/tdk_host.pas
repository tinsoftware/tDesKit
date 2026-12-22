{ tDesKit – máy được điều khiển (Host) của Remote Desktop. Không phụ thuộc LCL (giao diện và tDesKit-cli --host dùng chung).
  - Nghe TCP (mặc định 47590) – chỉ khi chủ máy bật "Cho phép điều khiển máy này"; trả lời tìm máy trong LAN (UDP 47591).
  - Mỗi kết nối một luồng: bắt tay mã hóa (tdk_proto) → kiểm mật khẩu (sai 5 lần → khoá địa chỉ đó 60 giây, tăng dần) →
    hỏi chủ máy Chấp nhận / Từ chối (mật khẩu một lần) hoặc vào thẳng (mật khẩu cố định + đã bật truy cập không người trực) →
    gửi hình (ffmpeg quay màn hình → H.264 độ trễ thấp) và nhận chuột / phím nếu đã cấp quyền điều khiển.
  - Quyền kiểm tra ở máy này với từng tin (không tin máy kia); thu hồi được bất cứ lúc nào; mất kết nối → nhả mọi phím.
  - Giao diện hỏi trạng thái theo bộ đếm giờ (Sessions, PendingId, PopLog, PopClip) – luồng nền không gọi ngược vào giao diện. }
unit tdk_host;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, Process, sockets, ssockets, tdk_proto, tdk_capture;

type
  THostOpts = record
    Name: string;               // tên hiển thị (VD "Mac mini phòng IT")
    Alias: string;              // alias để gõ kết nối trong LAN (NormAlias), '' = không có
    Port: Integer;
    AllowControl: Boolean;      // mặc định cho phiên mới
    AllowClipboard: Boolean;
    Unattended: Boolean;        // mật khẩu cố định vào thẳng không cần bấm Chấp nhận
    AutoAccept: Boolean;        // (dòng lệnh) mật khẩu đúng là vào – chủ máy đã tự chạy --host
    Fps: Integer;
    Quality: Integer;           // 0 nhanh · 1 cân bằng · 2 nét
    Listen: Boolean;            // bật nhận kết nối khi mở app
    RememberPass: Boolean;      // (máy điều khiển) lưu mã hóa mật khẩu cố định của máy kia sau khi vào được
  end;

  TSessState = (ssHandshake, ssWaiting, ssActive, ssClosed);

  TSessionInfo = record
    Id: Integer;
    Addr, Name: string;
    State: TSessState;
    Started: TDateTime;
    Control, Clipboard, ViewOnly: Boolean;
    Kbps: Integer;
    Screen: Integer;
  end;
  TSessionInfos = array of TSessionInfo;

  THostServer = class;

  { luồng ffmpeg quay màn hình → H.264 → gửi qua Conn }
  TVideoPump = class(TThread)
  private
    FConn: TSecConn;
    FRect: TCapRect;
    FFps, FQuality, FMaxW, FScreen: Integer;
    FProc: TProcess;
    FStopFlag: Boolean;
    FErr, FLastMsg: string;
    function Launch(out OW, OH: Integer; out Enc: string): Boolean;
    procedure ReadErr;
    function Stream: Boolean;
    procedure Report(const Msg: string);
    procedure Nap(Ms: Integer);
  protected
    procedure Execute; override;
  public
    constructor Create(AConn: TSecConn; const R: TCapRect; AFps, AQuality, AMaxW, AScreen: Integer);
    procedure StopPump;
  end;

  TSessionThread = class(TThread)
  private
    FServer: THostServer;
    FSock: TSocket;
    FConn: TSecConn;
    FPump: TVideoPump;
    FInfo: TSessionInfo;
    FDecided: Integer;        // 0 chưa · 1 chấp nhận · 2 từ chối
    FKick: Boolean;
    FScreens: TMonitorList;
    FCfgFps, FCfgQuality, FCfgMaxW, FCfgScreen: Integer;
    FLastBytes: Int64;
    FLastTick: QWord;
    procedure StartPump;
    procedure StopPumpWait;
    procedure HandleInput(const P: string);
    procedure HandleConfig(const P: string);
    function MapX(N: Integer): Integer;
    function MapY(N: Integer): Integer;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: THostServer; ASock: TSocket; const AAddr: string; AId: Integer);
    destructor Destroy; override;
    procedure Kick;
    procedure SendPerms;
  end;

  TListenThread = class(TThread)
  private
    FServer: THostServer;
    FSock: TSocket;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: THostServer; ASock: TSocket);
  end;

  TDiscoveryThread = class(TThread)
  private
    FServer: THostServer;
    FSock: TSocket;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: THostServer);
    procedure StopIt;
  end;

  TFailRec = record
    Addr: string;
    Count: Integer;
    Until_: QWord;
  end;

  THostServer = class
  private
    FLock: TCriticalSection;
    FOpts: THostOpts;
    FId: THostIdentity;
    FListenSock: TSocket;
    FListener: TListenThread;
    FDisco: TDiscoveryThread;
    FSessions: TList;
    FNextId: Integer;
    FSessKey, FFixedKey: string;
    FFails: array of TFailRec;
    FLog, FClipIn: TStringList;
    FRunning: Boolean;
    procedure AddLog(const S: string);
    function IsBlocked(const Addr: string; out RetrySec: Integer): Boolean;
    procedure RecordFail(const Addr: string);
    procedure ClearFail(const Addr: string);
    procedure Reap;
  public
    constructor Create;
    destructor Destroy; override;
    function Start(const AOpts: THostOpts; out Err: string): Boolean;
    procedure Stop;
    procedure SetOpts(const AOpts: THostOpts);
    { mật khẩu một lần ('' = tắt) / khoá mật khẩu cố định (PassKey – '' = không có) }
    procedure SetSessionPassword(const P: string);
    procedure SetFixedKey(const K: string);
    function Sessions: TSessionInfos;
    { phiên đầu tiên đang chờ chủ máy chấp nhận; -1 nếu không có }
    function PendingId: Integer;
    procedure Decide(AId: Integer; Accept, Control, Clip: Boolean);
    procedure SetPerms(AId: Integer; Control, Clip: Boolean);
    procedure Kick(AId: Integer);
    procedure KickAll;
    procedure BroadcastClip(const S: string);
    function PopClip(out S: string): Boolean;
    function PopLog(out S: string): Boolean;
    function ActiveCount: Integer;
    property Running: Boolean read FRunning;
    property Identity: THostIdentity read FId;
    property Opts: THostOpts read FOpts;
  end;

function DefaultHostOpts: THostOpts;
function MachineName: string;
{ remote.json – cài đặt Remote Desktop; mật khẩu cố định chỉ lưu khoá PBKDF2 đã mã hóa bằng khoá của máy }
function LoadHostOpts: THostOpts;
procedure SaveHostOpts(const O: THostOpts);
function LoadFixedKey: string;
procedure SaveFixedPassword(const Pass: string);
procedure ClearFixedPassword;
function HasFixedPassword: Boolean;
{ địa chỉ IPv4 của máy này (để người kia nhập) }
function LocalAddresses: TStringArray;
{ tham số ffmpeg: quay vùng R → H.264 độ trễ thấp ra stdout; OW / OH = kích thước gửi đi }
function HostVideoArgs(const R: TCapRect; Fps, Quality, MaxW: Integer; out OW, OH: Integer;
  UseDda: Boolean = False; MonIdx: Integer = 0): TStringArray;

implementation

uses
  {$IFDEF UNIX}Unix, BaseUnix,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Math, fpjson, jsonparser, tdk_netif, tdk_sys, tdk_tools, tdk_crypto, tdk_input, tdk_i18n, tdk_brand;

function DefaultHostOpts: THostOpts;
begin
  Result := Default(THostOpts);
  Result.Name := MachineName;
  Result.Port := TDK_PORT;
  Result.AllowControl := True;
  Result.AllowClipboard := False;
  Result.Unattended := False;
  Result.RememberPass := True;
  Result.Fps := 30;
  Result.Quality := 1;
end;

function MachineName: string;
begin
  {$IFDEF WINDOWS}
  Result := SysUtils.GetEnvironmentVariable('COMPUTERNAME');
  {$ELSE}
  Result := GetHostName;
  {$ENDIF}
  if Result = '' then
    Result := 'tDesKit';   {noi18n}
end;

function OptsFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'remote.json';
end;

function ReadJsonFile(const FN: string): TJSONObject;
var
  L: TStringList;
  d: TJSONData;
begin
  Result := nil;
  if not FileExists(FN) then
    Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(FN);
      d := GetJSON(L.Text);
      if d is TJSONObject then
        Result := TJSONObject(d)
      else
        d.Free;
    except
      Result := nil;
    end;
  finally
    L.Free;
  end;
end;

procedure WriteJsonFile(const FN: string; O: TJSONObject);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    L.Text := O.FormatJSON;
    try
      ForceDirectories(ExtractFileDir(FN));
      L.SaveToFile(FN);
      {$IFDEF UNIX}
      FpChmod(FN, &600);
      {$ENDIF}
    except
    end;
  finally
    L.Free;
  end;
end;

function LoadHostOpts: THostOpts;
var
  o: TJSONObject;
begin
  Result := DefaultHostOpts;
  o := ReadJsonFile(OptsFile);
  if o = nil then
    Exit;
  try
    Result.Name := o.Get('name', Result.Name);
    Result.Alias := NormAlias(o.Get('alias', ''));
    Result.Port := o.Get('port', Result.Port);
    Result.AllowControl := o.Get('allowControl', Result.AllowControl);
    Result.AllowClipboard := o.Get('allowClipboard', Result.AllowClipboard);
    Result.Unattended := o.Get('unattended', Result.Unattended);
    Result.RememberPass := o.Get('rememberPass', Result.RememberPass);   {noi18n}
    Result.Fps := o.Get('fps', Result.Fps);
    Result.Quality := o.Get('quality', Result.Quality);
    Result.Listen := o.Get('listen', Result.Listen);
  finally
    o.Free;
  end;
  if (Result.Port < 1) or (Result.Port > 65535) then
    Result.Port := TDK_PORT;
end;

procedure SaveHostOpts(const O: THostOpts);
var
  j: TJSONObject;
begin
  j := ReadJsonFile(OptsFile);
  if j = nil then
    j := TJSONObject.Create;
  try
    j.Strings['name'] := O.Name;
    j.Strings['alias'] := NormAlias(O.Alias);
    j.Integers['port'] := O.Port;
    j.Booleans['allowControl'] := O.AllowControl;
    j.Booleans['allowClipboard'] := O.AllowClipboard;
    j.Booleans['unattended'] := O.Unattended;
    j.Booleans['rememberPass'] := O.RememberPass;   {noi18n}
    j.Integers['fps'] := O.Fps;
    j.Integers['quality'] := O.Quality;
    j.Booleans['listen'] := O.Listen;
    WriteJsonFile(OptsFile, j);
  finally
    j.Free;
  end;
end;

function StoreKey: string;
var
  id: THostIdentity;
  e: string;
begin
  Result := '';
  if LoadOrCreateIdentity(id, e) then
    Result := Sha256Raw(BCat(['tdk1 store', id.Sk]));
end;

function LoadFixedKey: string;
var
  o: TJSONObject;
  enc, n, plain: string;
begin
  Result := '';
  o := ReadJsonFile(OptsFile);
  if o = nil then
    Exit;
  try
    enc := o.Get('fixedPass', '');
  finally
    o.Free;
  end;
  if Length(enc) < 2 * (12 + 16 + 32) then
    Exit;
  enc := HexToBin(enc);
  n := Copy(enc, 1, 12);
  if AeadOpen(StoreKey, n, Copy(enc, 13, MaxInt), 'tdk1 fixed', plain) and (Length(plain) = 32) then
    Result := plain;
end;

procedure SaveFixedPassword(const Pass: string);
var
  j: TJSONObject;
  id: THostIdentity;
  e, n: string;
begin
  if not LoadOrCreateIdentity(id, e) then
    Exit;
  j := ReadJsonFile(OptsFile);
  if j = nil then
    j := TJSONObject.Create;
  try
    n := RandomBytes(12);
    j.Strings['fixedPass'] := BinToHexStr(BCat([n, AeadSeal(StoreKey, n, PassKey(Pass, id.Salt), 'tdk1 fixed')]));
    WriteJsonFile(OptsFile, j);
  finally
    j.Free;
  end;
end;

procedure ClearFixedPassword;
var
  j: TJSONObject;
begin
  j := ReadJsonFile(OptsFile);
  if j = nil then
    Exit;
  try
    j.Delete('fixedPass');
    WriteJsonFile(OptsFile, j);
  finally
    j.Free;
  end;
end;

function HasFixedPassword: Boolean;
begin
  Result := LoadFixedKey <> '';
end;

function LocalAddresses: TStringArray;
var
  n: TNetIfs;
  i: Integer;
begin
  n := LocalNets;
  SetLength(Result, Length(n));
  for i := 0 to High(n) do
    Result[i] := n[i].Addr;
end;

function HostVideoArgs(const R: TCapRect; Fps, Quality, MaxW: Integer; out OW, OH: Integer;
  UseDda: Boolean; MonIdx: Integer): TStringArray;
var
  inp: TStringArray;
  flt, vf, crf, maxr, bufs: string;
  i: Integer;
begin
  if Fps < 5 then
    Fps := 5;
  if Fps > 60 then
    Fps := 60;
  if (MaxW > 0) and (R.W > MaxW) then
  begin
    OW := EvenDown(MaxW);
    OH := EvenDown(Round(R.H * MaxW / R.W));
  end
  else
  begin
    OW := EvenDown(R.W);
    OH := EvenDown(R.H);
  end;
  if UseDda then
    inp := DdaInputArgs(MonIdx, CapRect(0, 0, 0, 0), Fps, True, flt)
  else
    inp := CaptureInputArgs(R, Fps, True, flt);
  vf := 'scale=' + IntToStr(OW) + ':' + IntToStr(OH) + ':flags=bicubic,format=yuv420p';
  if flt <> '' then
    vf := flt + ',' + vf;
  case Quality of
    0: begin crf := '30'; maxr := '3M'; bufs := '1M'; end;
    2: begin crf := '20'; maxr := '20M'; bufs := '4M'; end;
  else
    begin crf := '25'; maxr := '8M'; bufs := '2M'; end;
  end;
  Result := ['-hide_banner', '-nostdin', '-loglevel', 'error'];
  for i := 0 to High(inp) do
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := inp[i];
  end;
  Result := Concat(Result, ['-an', '-vf', vf]);
  {$IFDEF DARWIN}
  Result := Concat(Result, ['-c:v', 'h264_videotoolbox', '-realtime', '1', '-b:v', maxr, '-g', IntToStr(Fps * 2)]);
  {$ELSE}
  Result := Concat(Result, ['-c:v', 'libx264', '-preset', 'ultrafast', '-tune', 'zerolatency', '-crf', crf,
    '-maxrate', maxr, '-bufsize', bufs, '-g', IntToStr(Fps * 2), '-keyint_min', IntToStr(Fps),
    '-x264-params', 'repeat-headers=1']);
  {$ENDIF}
  Result := Concat(Result, ['-flush_packets', '1', '-f', 'h264', 'pipe:1']);
end;

{ ---------------- TVideoPump ---------------- }

constructor TVideoPump.Create(AConn: TSecConn; const R: TCapRect; AFps, AQuality, AMaxW, AScreen: Integer);
begin
  FConn := AConn;
  FRect := R;
  FFps := AFps;
  FQuality := AQuality;
  FMaxW := AMaxW;
  FScreen := AScreen;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TVideoPump.StopPump;
begin
  FStopFlag := True;
  if FProc <> nil then
  try
    FProc.Terminate(0);
  except
  end;
end;

procedure TVideoPump.ReadErr;
var
  buf: array[0..4095] of Byte;
  n: Integer;
  s: string;
begin
  if FProc = nil then
    Exit;
  while FProc.Stderr.NumBytesAvailable > 0 do
  begin
    n := FProc.Stderr.Read(buf, SizeOf(buf));
    if n <= 0 then
      Break;
    SetLength(s, n);
    Move(buf, s[1], n);
    FErr := FErr + s;
    if Length(FErr) > 3000 then
      FErr := Copy(FErr, Length(FErr) - 1500, 1600);
  end;
end;

procedure TVideoPump.Nap(Ms: Integer);
var
  t0: QWord;
begin
  t0 := GetTickCount64;
  while not FStopFlag and not Terminated and not FConn.Closed and (GetTickCount64 - t0 < QWord(Ms)) do
    Sleep(50);
end;

{ gửi thông báo cho máy điều khiển – chỉ khi khác lần trước (thử lại mỗi vài giây không làm nhiễu) }
procedure TVideoPump.Report(const Msg: string);
begin
  if Msg = FLastMsg then
    Exit;
  FLastMsg := Msg;
  FConn.Send(M_ERROR, Msg);
end;

{ chạy ffmpeg: Windows thử Desktop Duplication (ddagrab – pixel thật) trước, không được thì gdigrab; True khi đã có byte hình đầu }
function TVideoPump.Launch(out OW, OH: Integer; out Enc: string): Boolean;
var
  args: TStringArray;
  i, modes, attempt: Integer;
  useDda: Boolean;
  t0: QWord;
begin
  Result := False;
  Enc := 'x264';   {noi18n}
  {$IFDEF WINDOWS}
  modes := 2;
  {$ELSE}
  modes := 1;
  {$ENDIF}
  FErr := '';
  for attempt := 1 to modes do
  begin
    useDda := (modes = 2) and (attempt = 1);
    args := HostVideoArgs(FRect, FFps, FQuality, FMaxW, OW, OH, useDda, FScreen);
    FProc := TProcess.Create(nil);
    FProc.Executable := FFmpegExe;
    for i := 0 to High(args) do
      FProc.Parameters.Add(args[i]);
    FProc.Options := [poUsePipes, poNoConsole];
    FProc.ShowWindow := swoHIDE;
    if not useDda then
      FFmpegEnv(FProc.Environment);
    try
      FProc.Execute;
    except
      on E: Exception do
      begin
        FErr := FErr + E.Message + LineEnding;
        FreeAndNil(FProc);
        Continue;
      end;
    end;
    // chờ khung hình đầu (tối đa 6 giây); ffmpeg thoát trước đó = cách chụp này không chạy lúc này
    t0 := GetTickCount64;
    while not FStopFlag and FProc.Running and (FProc.Output.NumBytesAvailable = 0) and (GetTickCount64 - t0 < 6000) do
      Sleep(20);
    if not FStopFlag and (FProc.Output.NumBytesAvailable > 0) then
    begin
      if useDda then Enc := 'dda' else Enc := 'gdi';   {noi18n}
      {$IFDEF DARWIN}
      Enc := 'videotoolbox';   {noi18n}
      {$ENDIF}
      Exit(True);
    end;
    ReadErr;
    try
      if FProc.Running then
        FProc.Terminate(0);
    except
    end;
    FreeAndNil(FProc);
    if FStopFlag then
      Exit;
  end;
end;

{ chuyển byte hình ffmpeg → M_VIDEO tới khi dừng / mất kết nối (False) hoặc ffmpeg tự thoát (True – VD màn hình vừa khoá) }
function TVideoPump.Stream: Boolean;
var
  buf: array[0..65535] of Byte;
  n: Integer;
  s: string;
begin
  Result := False;
  FErr := '';
  while not FStopFlag and not Terminated do
  begin
    n := FProc.Output.NumBytesAvailable;
    if n > 0 then
    begin
      if n > SizeOf(buf) then
        n := SizeOf(buf);
      n := FProc.Output.Read(buf, n);
      if n > 0 then
      begin
        SetLength(s, n);
        Move(buf, s[1], n);
        if not FConn.Send(M_VIDEO, s) then
          Exit;
      end;
    end
    else
    begin
      ReadErr;
      if not FProc.Running then
      begin
        ReadErr;
        Exit(True);
      end;
      Sleep(2);
    end;
  end;
end;

procedure TVideoPump.Execute;
var
  ow, oh: Integer;
  enc, why, code, msg: string;
  again: Boolean;
begin
  if FFmpegExe = '' then
  begin
    FConn.Send(M_ERROR, _('Máy được điều khiển chưa có ffmpeg – mở tDesKit trên máy đó để tải về.'));
    Exit;
  end;
  // không bỏ cuộc khi chưa chụp được (màn hình khoá, hộp thoại UAC, phiên RDP ngắt…): báo rõ lý do rồi thử lại mỗi 3 giây
  while not FStopFlag and not Terminated and not FConn.Closed do
  begin
    if not DesktopReady(why, code) then
    begin
      Report(why + ' ' + _('tDesKit tự thử lại…'));
      Nap(3000);
      Continue;
    end;
    again := False;
    if Launch(ow, oh, enc) then
    try
      FLastMsg := '';
      if not FConn.Send(M_VIDEO_START, Format('{"w":%d,"h":%d,"fps":%d,"screen":%d,"enc":"%s"}',   {noi18n}
        [ow, oh, FFps, FScreen, enc])) then
        Exit;
      again := Stream;
    finally
      try
        if FProc.Running then
          FProc.Terminate(0);
      except
      end;
      FreeAndNil(FProc);
    end
    else
      again := True;
    if not again or FStopFlag then
      Exit;
    // ffmpeg không chạy / vừa dừng: xem lại trạng thái màn hình để báo đúng nguyên nhân
    if not DesktopReady(why, code) then
      msg := why
    else
    begin
      msg := _('Không quay được màn hình máy này.');
      if Pos('access denied', LowerCase(FErr)) + Pos('error 5)', FErr) > 0 then   {noi18n}
        msg := msg + ' ' + _('Windows từ chối quyền chụp: màn hình có thể đang khoá, tắt hoặc ở chế độ ngủ, hoặc máy đang được mở qua Remote Desktop của Windows mà cửa sổ đó bị thu nhỏ / đã đóng.')
      else
        msg := msg + ' ' + Trim(Copy(FErr, 1, 400));
      if code = 'rdp' then   {noi18n}
        msg := msg + ' ' + _('Máy này đang chạy trong phiên Remote Desktop – chỉ chụp được khi cửa sổ đó đang mở.');
    end;
    Report(msg + ' ' + _('tDesKit tự thử lại…'));
    Nap(3000);
  end;
end;

{ ---------------- TSessionThread ---------------- }

constructor TSessionThread.Create(AServer: THostServer; ASock: TSocket; const AAddr: string; AId: Integer);
begin
  FServer := AServer;
  FSock := ASock;
  FInfo.Id := AId;
  FInfo.Addr := AAddr;
  FInfo.State := ssHandshake;
  FInfo.Started := Now;
  FCfgFps := AServer.FOpts.Fps;
  FCfgQuality := AServer.FOpts.Quality;
  FCfgMaxW := 1920;
  FCfgScreen := 0;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TSessionThread.Destroy;
begin
  FreeAndNil(FConn);
  inherited Destroy;
end;

procedure TSessionThread.Kick;
begin
  FKick := True;
  if FConn <> nil then
  begin
    if FInfo.State = ssActive then
      FConn.Send(M_BYE, 'kicked');   // báo máy kia lý do trước khi cắt   {noi18n}
    FConn.Close;
  end;
end;

procedure TSessionThread.SendPerms;
begin
  if (FConn <> nil) and (FInfo.State = ssActive) then
    FConn.Send(M_PERMS, Format('{"control":%s,"clipboard":%s}',
      [BoolToStr(FInfo.Control and not FInfo.ViewOnly, 'true', 'false'), BoolToStr(FInfo.Clipboard, 'true', 'false')]));   {noi18n}
end;

procedure TSessionThread.StartPump;
var
  r: TCapRect;
begin
  StopPumpWait;
  if Length(FScreens) = 0 then
    FScreens := ListMonitors;
  if Length(FScreens) = 0 then
  begin
    FConn.Send(M_ERROR, _('Không đọc được màn hình của máy này.'));
    Exit;
  end;
  if (FCfgScreen < 0) or (FCfgScreen > High(FScreens)) then
    FCfgScreen := 0;
  r := MonitorRect(FScreens[FCfgScreen]);
  FServer.FLock.Enter;
  FInfo.Screen := FCfgScreen;
  FServer.FLock.Leave;
  FPump := TVideoPump.Create(FConn, r, FCfgFps, FCfgQuality, FCfgMaxW, FCfgScreen);
end;

procedure TSessionThread.StopPumpWait;
begin
  if FPump = nil then
    Exit;
  FPump.StopPump;
  FPump.WaitFor;
  FreeAndNil(FPump);
end;

function TSessionThread.MapX(N: Integer): Integer;
var
  m: TMonitorInfo;
begin
  m := FScreens[FInfo.Screen];
  Result := m.X + Round(N * (m.W - 1) / 65535);
end;

function TSessionThread.MapY(N: Integer): Integer;
var
  m: TMonitorInfo;
begin
  m := FScreens[FInfo.Screen];
  Result := m.Y + Round(N * (m.H - 1) / 65535);
end;

procedure TSessionThread.HandleInput(const P: string);
var
  k: Integer;
begin
  if (P = '') or not FInfo.Control or FInfo.ViewOnly or (Length(FScreens) = 0) then
    Exit;   // không có quyền điều khiển: bỏ qua (kiểm ở máy này, không tin máy kia)
  k := Ord(P[1]);
  case k of
    IN_MOVE:
      if Length(P) >= 5 then
        InjectMove(MapX(GetU16(P, 2)), MapY(GetU16(P, 4)));
    IN_BUTTON:
      if Length(P) >= 7 then
      begin
        InjectMove(MapX(GetU16(P, 4)), MapY(GetU16(P, 6)));
        InjectButton(Ord(P[2]), P[3] <> #0);
      end;
    IN_WHEEL:
      if Length(P) >= 5 then
        InjectWheel(GetI16(P, 2), GetI16(P, 4));
    IN_KEY:
      if Length(P) >= 4 then
        InjectKey(GetU16(P, 2), P[4] <> #0);
    IN_TEXT:
      InjectText(Copy(P, 2, 4096));
    IN_RELEASE:
      InjectReleaseAll;
  end;
end;

procedure TSessionThread.HandleConfig(const P: string);
var
  d: TJSONData;
  o: TJSONObject;
  sc, fps, q, mw: Integer;
begin
  try
    d := GetJSON(AsUtf8(P));
  except
    Exit;
  end;
  try
    if not (d is TJSONObject) then
      Exit;
    o := TJSONObject(d);
    sc := o.Get('screen', FCfgScreen);
    fps := o.Get('fps', FCfgFps);
    q := o.Get('quality', FCfgQuality);
    mw := o.Get('maxw', FCfgMaxW);
  finally
    d.Free;
  end;
  if mw < 320 then
    mw := 320;
  if (sc <> FCfgScreen) or (fps <> FCfgFps) or (q <> FCfgQuality) or (mw <> FCfgMaxW) or (FPump = nil) then
  begin
    InjectReleaseAll;
    FCfgScreen := sc;
    FCfgFps := fps;
    FCfgQuality := q;
    FCfgMaxW := mw;
    StartPump;
  end;
end;

function JsonStr(const S: string): string;
begin
  Result := '"' + StringToJSONString(S) + '"';
end;

procedure TSessionThread.Execute;
var
  info: THandshakeInfo;
  err, p, proof, proof2, scr, acc: string;
  t: Byte;
  retry, i: Integer;
  okSess, okFixed, autoIn: Boolean;
  waitStart: QWord;
  lst: TMonitorList;
begin
  try
    SockSetBlocking(FSock);
    SockSetTimeout(FSock, 15000);
    TuneSocket(FSock, 256 * 1024);   // bộ đệm gửi nhỏ – mạng chậm thì ffmpeg chờ, không dồn hình cũ
    FConn := TSecConn.Create(TSocketStream.Create(FSock), FInfo.Addr);
    if not HostHandshake(FConn, FServer.FId, FServer.FOpts.Name, info, err) then
    begin
      FServer.AddLog(Format(_('%s: bắt tay thất bại (%s)'), [FInfo.Addr, err + ' / ' + IntToStr(FConn.LastErr)]));
      Exit;
    end;
    FServer.FLock.Enter;
    FInfo.Name := info.PeerName;
    FServer.FLock.Leave;
    if not FConn.Recv(t, p) or (t <> M_AUTH) or (Length(p) < 33) then
      Exit;
    if FServer.IsBlocked(FInfo.Addr, retry) then
    begin
      FConn.Send(M_AUTH_RESULT, Format('{"ok":false,"err":"blocked","retry":%d}', [retry]));   {noi18n}
      FServer.AddLog(Format(_('%s: đang bị khoá vì nhập sai mật khẩu nhiều lần'), [FInfo.Addr]));
      Sleep(500);
      Exit;
    end;
    proof := Copy(p, 1, 32);
    proof2 := Copy(p, 34, 32);
    if Length(proof2) <> 32 then
      proof2 := '';
    FInfo.ViewOnly := (Ord(p[33]) and 1) <> 0;
    FServer.FLock.Enter;
    try
      // bằng chứng 1: mật khẩu như đã gõ · bằng chứng 2 (nếu có): chữ thường – mật khẩu một lần không phân biệt hoa thường
      okSess := (FServer.FSessKey <> '') and (SameBytes(proof, AuthProof(FServer.FSessKey, info.Transcript)) or
        ((proof2 <> '') and SameBytes(proof2, AuthProof(FServer.FSessKey, info.Transcript))));
      okFixed := (FServer.FFixedKey <> '') and SameBytes(proof, AuthProof(FServer.FFixedKey, info.Transcript));
      autoIn := FServer.FOpts.AutoAccept or (okFixed and FServer.FOpts.Unattended);
      FInfo.Control := FServer.FOpts.AllowControl;
      FInfo.Clipboard := FServer.FOpts.AllowClipboard;
    finally
      FServer.FLock.Leave;
    end;
    if not (okSess or okFixed) then
    begin
      FServer.RecordFail(FInfo.Addr);
      FServer.AddLog(Format(_('%s (%s): sai mật khẩu'), [FInfo.Addr, FInfo.Name]));
      Sleep(800);   // làm chậm dò mật khẩu
      FConn.Send(M_AUTH_RESULT, '{"ok":false,"err":"password"}');   {noi18n}
      Sleep(200);
      Exit;
    end;
    FServer.ClearFail(FInfo.Addr);
    if not autoIn then
    begin
      FConn.Send(M_AUTH_RESULT, Format('{"ok":true,"wait":true,"fixed":%s}', [BoolToStr(okFixed and not okSess, 'true', 'false')]));   {noi18n}
      FServer.FLock.Enter;
      FInfo.State := ssWaiting;
      FServer.FLock.Leave;
      FServer.AddLog(Format(_('%s (%s) xin điều khiển máy này – chờ chấp nhận'), [FInfo.Name, FInfo.Addr]));
      waitStart := GetTickCount64;
      while (FDecided = 0) and not FKick and not Terminated and (GetTickCount64 - waitStart < 60000) do
        Sleep(100);
      if FDecided <> 1 then
      begin
        FConn.Send(M_BYE, 'denied');   {noi18n}
        FServer.AddLog(Format(_('%s (%s): không được chấp nhận'), [FInfo.Name, FInfo.Addr]));
        Sleep(200);
        Exit;
      end;
    end
    else
      FConn.Send(M_AUTH_RESULT, Format('{"ok":true,"wait":false,"fixed":%s}', [BoolToStr(okFixed and not okSess, 'true', 'false')]));   {noi18n}
    // vào phiên
    lst := ListMonitors;
    FScreens := lst;
    scr := '';
    for i := 0 to High(lst) do
    begin
      if scr <> '' then
        scr := scr + ',';
      scr := scr + Format('{"x":%d,"y":%d,"w":%d,"h":%d,"primary":%s}',
        [lst[i].X, lst[i].Y, lst[i].W, lst[i].H, BoolToStr(lst[i].Primary, 'true', 'false')]);   {noi18n}
    end;
    FServer.FLock.Enter;
    FInfo.State := ssActive;
    FInfo.Started := Now;
    acc := Format('{"name":%s,"os":"%s","ver":"%s","screens":[%s],"control":%s,"clipboard":%s}',
      [JsonStr(FServer.FOpts.Name), OSName, AppVersion, scr, BoolToStr(FInfo.Control and not FInfo.ViewOnly, 'true', 'false'),
       BoolToStr(FInfo.Clipboard, 'true', 'false')]);   {noi18n}
    FServer.FLock.Leave;
    if not FConn.Send(M_ACCEPT, acc) then
      Exit;
    FServer.AddLog(Format(_('%s (%s) đang xem / điều khiển máy này'), [FInfo.Name, FInfo.Addr]));
    StartPump;
    SockSetTimeout(FSock, 20000);   // máy kia gửi ping mỗi 2 giây
    FLastTick := GetTickCount64;
    while not FKick and not Terminated do
    begin
      if not FConn.Recv(t, p) then
        Break;
      case t of
        M_INPUT: HandleInput(p);
        M_CONFIG: HandleConfig(p);
        M_PING: FConn.Send(M_PONG, p);
        M_CLIP:
          if FInfo.Clipboard and (Length(p) <= 1024 * 1024) then
          begin
            FServer.FLock.Enter;
            FServer.FClipIn.Add(p);
            FServer.FLock.Leave;
          end;
        M_BYE: Break;
      end;
      if GetTickCount64 - FLastTick >= 1000 then
      begin
        FServer.FLock.Enter;
        FInfo.Kbps := Round((FConn.BytesOut - FLastBytes) * 8 / (GetTickCount64 - FLastTick));
        FServer.FLock.Leave;
        FLastBytes := FConn.BytesOut;
        FLastTick := GetTickCount64;
      end;
    end;
    FServer.AddLog(Format(_('%s (%s) đã ngắt kết nối'), [FInfo.Name, FInfo.Addr]));
  finally
    InjectReleaseAll;
    StopPumpWait;
    if FConn <> nil then
      FConn.Close
    else
      CloseSocket(FSock);
    FServer.FLock.Enter;
    FInfo.State := ssClosed;
    FServer.FLock.Leave;
  end;
end;

{ ---------------- TListenThread ---------------- }

constructor TListenThread.Create(AServer: THostServer; ASock: TSocket);
begin
  FServer := AServer;
  FSock := ASock;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TListenThread.Execute;
var
  addr: TInetSockAddr;
  len: TSockLen;
  c: TSocket;
  s: TSessionThread;
  ip: string;
begin
  while not Terminated do
  begin
    len := SizeOf(addr);
    c := fpaccept(FSock, @addr, @len);
    if Terminated then
    begin
      if c >= 0 then
        CloseSocket(c);
      Break;
    end;
    if c < 0 then
    begin
      Sleep(50);
      Continue;
    end;
    ip := NetAddrToStr(addr.sin_addr);
    FServer.FLock.Enter;
    try
      FServer.Reap;
      if FServer.FSessions.Count >= 8 then
      begin
        CloseSocket(c);   // quá nhiều kết nối cùng lúc
        Continue;
      end;
      Inc(FServer.FNextId);
      s := TSessionThread.Create(FServer, c, ip, FServer.FNextId);
      FServer.FSessions.Add(s);
    finally
      FServer.FLock.Leave;
    end;
  end;
end;

{ ---------------- TDiscoveryThread ---------------- }

constructor TDiscoveryThread.Create(AServer: THostServer);
begin
  FServer := AServer;
  FSock := -1;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TDiscoveryThread.StopIt;
begin
  Terminate;
  if FSock >= 0 then
  begin
    fpshutdown(FSock, 2);
    CloseSocket(FSock);
    FSock := -1;
  end;
end;

procedure TDiscoveryThread.Execute;
var
  addr, from: TInetSockAddr;
  len: TSockLen;
  buf: array[0..511] of Char;
  n: Integer;
  one: LongInt;
  reply: string;
begin
  FSock := fpsocket(AF_INET, SOCK_DGRAM, 0);
  if FSock < 0 then
    Exit;
  one := 1;
  {$IFNDEF WINDOWS}
  fpsetsockopt(FSock, SOL_SOCKET, SO_REUSEADDR, @one, SizeOf(one));
  {$ENDIF}
  FillChar(addr, SizeOf(addr), 0);
  addr.sin_family := AF_INET;
  addr.sin_port := htons(TDK_DISCOVERY_PORT);
  addr.sin_addr.s_addr := 0;
  if fpbind(FSock, @addr, SizeOf(addr)) <> 0 then
    Exit;   // cổng bận (một phiên khác) – bỏ qua, vẫn nhập IP được
  SockSetTimeout(FSock, 500);
  while not Terminated do
  begin
    len := SizeOf(from);
    n := fprecvfrom(FSock, @buf, SizeOf(buf), 0, @from, @len);
    if Terminated then
      Break;
    if (n >= 5) and (Copy(string(buf), 1, 5) = 'TDK?1') then
    begin
      FServer.FLock.Enter;
      try
        reply := Format('{"app":"tDesKit","name":%s,"id":"%s","alias":"%s","fp":"%s","port":%d,"os":"%s","ver":"%s"}',
          [JsonStr(FServer.FOpts.Name), DeviceId(FServer.FId.Pk), FServer.FOpts.Alias, Fingerprint(FServer.FId.Pk),
           FServer.FOpts.Port, OSName, AppVersion]);   {noi18n}
      finally
        FServer.FLock.Leave;
      end;
      fpsendto(FSock, @reply[1], Length(reply), 0, @from, len);
    end;
  end;
end;

{ ---------------- THostServer ---------------- }

constructor THostServer.Create;
begin
  FLock := SyncObjs.TCriticalSection.Create;
  FSessions := TList.Create;
  FLog := TStringList.Create;
  FClipIn := TStringList.Create;
  FListenSock := -1;
  FOpts := DefaultHostOpts;
end;

destructor THostServer.Destroy;
begin
  Stop;
  FSessions.Free;
  FLog.Free;
  FClipIn.Free;
  FLock.Free;
  inherited Destroy;
end;

procedure THostServer.AddLog(const S: string);
begin
  FLock.Enter;
  try
    FLog.Add(FormatDateTime('hh:nn:ss', Now) + '  ' + S);
    while FLog.Count > 200 do
      FLog.Delete(0);
  finally
    FLock.Leave;
  end;
end;

function THostServer.PopLog(out S: string): Boolean;
begin
  FLock.Enter;
  try
    Result := FLog.Count > 0;
    if Result then
    begin
      S := FLog[0];
      FLog.Delete(0);
    end;
  finally
    FLock.Leave;
  end;
end;

function THostServer.PopClip(out S: string): Boolean;
begin
  FLock.Enter;
  try
    Result := FClipIn.Count > 0;
    if Result then
    begin
      S := FClipIn[FClipIn.Count - 1];   // chỉ cần bản mới nhất
      FClipIn.Clear;
    end;
  finally
    FLock.Leave;
  end;
end;

function THostServer.IsBlocked(const Addr: string; out RetrySec: Integer): Boolean;
var
  i: Integer;
  now_: QWord;
begin
  Result := False;
  RetrySec := 0;
  now_ := GetTickCount64;
  FLock.Enter;
  try
    for i := 0 to High(FFails) do
      if (FFails[i].Addr = Addr) and (FFails[i].Until_ > now_) then
      begin
        RetrySec := (FFails[i].Until_ - now_) div 1000 + 1;
        Exit(True);
      end;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.RecordFail(const Addr: string);
var
  i, k: Integer;
begin
  FLock.Enter;
  try
    k := -1;
    for i := 0 to High(FFails) do
      if FFails[i].Addr = Addr then
        k := i;
    if k < 0 then
    begin
      if Length(FFails) > 500 then
        SetLength(FFails, 0);
      SetLength(FFails, Length(FFails) + 1);
      k := High(FFails);
      FFails[k].Addr := Addr;
      FFails[k].Count := 0;
    end;
    Inc(FFails[k].Count);
    if FFails[k].Count >= 5 then
      FFails[k].Until_ := GetTickCount64 + QWord(60000) shl Min(6, FFails[k].Count - 5);   // 1 phút, 2, 4… tối đa ~1 giờ
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.ClearFail(const Addr: string);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to High(FFails) do
      if FFails[i].Addr = Addr then
      begin
        FFails[i].Count := 0;
        FFails[i].Until_ := 0;
      end;
  finally
    FLock.Leave;
  end;
end;

{ gỡ phiên đã xong (gọi khi đang giữ khoá) }
procedure THostServer.Reap;
var
  i: Integer;
  s: TSessionThread;
begin
  for i := FSessions.Count - 1 downto 0 do
  begin
    s := TSessionThread(FSessions[i]);
    if s.Finished then
    begin
      FSessions.Delete(i);
      s.Free;
    end;
  end;
end;

function THostServer.Start(const AOpts: THostOpts; out Err: string): Boolean;
var
  addr: TInetSockAddr;
  one: LongInt;
begin
  Result := False;
  Err := '';
  if FRunning then
    Stop;
  FOpts := AOpts;
  if not LoadOrCreateIdentity(FId, Err) then
    Exit;
  FFixedKey := LoadFixedKey;
  FListenSock := fpsocket(AF_INET, SOCK_STREAM, 0);
  if FListenSock < 0 then
  begin
    Err := _('Không tạo được cổng mạng.');
    Exit;
  end;
  one := 1;
  {$IFNDEF WINDOWS}
  fpsetsockopt(FListenSock, SOL_SOCKET, SO_REUSEADDR, @one, SizeOf(one));
  {$ENDIF}
  FillChar(addr, SizeOf(addr), 0);
  addr.sin_family := AF_INET;
  addr.sin_port := htons(FOpts.Port);
  addr.sin_addr.s_addr := 0;
  if (fpbind(FListenSock, @addr, SizeOf(addr)) <> 0) or (fplisten(FListenSock, 8) <> 0) then
  begin
    Err := Format(_('Cổng %d đang được chương trình khác dùng.'), [FOpts.Port]);
    CloseSocket(FListenSock);
    FListenSock := -1;
    Exit;
  end;
  FListener := TListenThread.Create(Self, FListenSock);
  FDisco := TDiscoveryThread.Create(Self);
  FRunning := True;
  AddLog(Format(_('Bắt đầu nhận kết nối – cổng %d'), [FOpts.Port]));
  Result := True;
end;

procedure THostServer.Stop;
var
  i: Integer;
  L: TList;
begin
  if FListener <> nil then
  begin
    FListener.Terminate;
    fpshutdown(FListenSock, 2);
    CloseSocket(FListenSock);
    FListener.WaitFor;
    FreeAndNil(FListener);
    FListenSock := -1;
  end;
  if FDisco <> nil then
  begin
    FDisco.StopIt;
    FDisco.WaitFor;
    FreeAndNil(FDisco);
  end;
  FLock.Enter;
  L := TList.Create;
  try
    for i := 0 to FSessions.Count - 1 do
      L.Add(FSessions[i]);
    FSessions.Clear;
  finally
    FLock.Leave;
  end;
  for i := 0 to L.Count - 1 do
    TSessionThread(L[i]).Kick;
  for i := 0 to L.Count - 1 do
  begin
    TSessionThread(L[i]).WaitFor;
    TSessionThread(L[i]).Free;
  end;
  L.Free;
  if FRunning then
    AddLog(_('Đã dừng nhận kết nối'));
  FRunning := False;
end;

procedure THostServer.SetOpts(const AOpts: THostOpts);
begin
  FLock.Enter;
  try
    FOpts.Name := AOpts.Name;
    FOpts.Alias := NormAlias(AOpts.Alias);
    FOpts.AllowControl := AOpts.AllowControl;
    FOpts.AllowClipboard := AOpts.AllowClipboard;
    FOpts.Unattended := AOpts.Unattended;
    FOpts.Fps := AOpts.Fps;
    FOpts.Quality := AOpts.Quality;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.SetSessionPassword(const P: string);
var
  k, e: string;
begin
  k := '';
  if (P <> '') and ((FId.Salt <> '') or LoadOrCreateIdentity(FId, e)) then
    k := PassKey(LowerCase(Trim(P)), FId.Salt);
  FLock.Enter;
  FSessKey := k;
  FLock.Leave;
end;

procedure THostServer.SetFixedKey(const K: string);
begin
  FLock.Enter;
  FFixedKey := K;
  FLock.Leave;
end;

function THostServer.Sessions: TSessionInfos;
var
  i: Integer;
begin
  Result := nil;
  FLock.Enter;
  try
    Reap;
    for i := 0 to FSessions.Count - 1 do
      if TSessionThread(FSessions[i]).FInfo.State in [ssWaiting, ssActive] then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := TSessionThread(FSessions[i]).FInfo;
      end;
  finally
    FLock.Leave;
  end;
end;

function THostServer.ActiveCount: Integer;
var
  a: TSessionInfos;
  i: Integer;
begin
  Result := 0;
  a := Sessions;
  for i := 0 to High(a) do
    if a[i].State = ssActive then
      Inc(Result);
end;

function THostServer.PendingId: Integer;
var
  i: Integer;
begin
  Result := -1;
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if (FInfo.State = ssWaiting) and (FDecided = 0) then
          Exit(FInfo.Id);
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.Decide(AId: Integer; Accept, Control, Clip: Boolean);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if FInfo.Id = AId then
        begin
          FInfo.Control := Control;
          FInfo.Clipboard := Clip;
          if Accept then
            FDecided := 1
          else
            FDecided := 2;
        end;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.SetPerms(AId: Integer; Control, Clip: Boolean);
var
  i: Integer;
  s: TSessionThread;
begin
  s := nil;
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      if TSessionThread(FSessions[i]).FInfo.Id = AId then
      begin
        s := TSessionThread(FSessions[i]);
        s.FInfo.Control := Control;
        s.FInfo.Clipboard := Clip;
      end;
  finally
    FLock.Leave;
  end;
  if s <> nil then
  begin
    if not Control then
      InjectReleaseAll;
    s.SendPerms;
  end;
end;

procedure THostServer.Kick(AId: Integer);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      if TSessionThread(FSessions[i]).FInfo.Id = AId then
        TSessionThread(FSessions[i]).Kick;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.KickAll;
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      TSessionThread(FSessions[i]).Kick;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.BroadcastClip(const S: string);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if (FInfo.State = ssActive) and FInfo.Clipboard and (FConn <> nil) then
          FConn.Send(M_CLIP, S);
  finally
    FLock.Leave;
  end;
end;

end.

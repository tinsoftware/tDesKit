{ tDesKit – Capture Engine (lõi dùng chung, không phụ thuộc LCL): liệt kê màn hình và dựng tham số ffmpeg để lấy hình
  màn hình / một vùng – Remote Desktop (tdk_host) và Quay màn hình (tdk_recorder) dùng chung.
  Toạ độ theo pixel vật lý của màn hình ảo (desktop ảo – màn hình bên trái / trên có thể âm).
  - Windows: gdigrab (GDI) – mọi bản Windows 10/11; ffmpeg là chương trình riêng.
  - Linux: x11grab (X11). Wayland chưa hỗ trợ (cần xdg-desktop-portal + PipeWire) – báo rõ.
  - macOS: avfoundation ("Capture screen N") – chưa có gói macOS, giữ sẵn để thử. }
unit tdk_capture;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TMonitorInfo = record
    X, Y, W, H: Integer;
    Primary: Boolean;
    Name: string;
  end;
  TMonitorList = array of TMonitorInfo;

  TCapRect = record
    X, Y, W, H: Integer;
  end;

{ danh sách màn hình (màn hình chính đứng đầu); rỗng nếu không đọc được }
function ListMonitors: TMonitorList;
{ khung bao mọi màn hình (desktop ảo) }
function VirtualDesktop(const L: TMonitorList): TCapRect;
function CapRect(X, Y, W, H: Integer): TCapRect;
function MonitorRect(const M: TMonitorInfo): TCapRect;
{ máy này quay màn hình được không; Why = lý do (đã dịch) }
function CaptureSupported(out Why: string): Boolean;
{ lúc này Windows có cho chụp màn hình không: False + Why (đã dịch) khi màn hình đang khoá / hộp thoại UAC / Ctrl+Alt+Del
  (màn hình bảo mật), hoặc phiên Windows đang ngắt (Remote Desktop đã đóng). Code = locked | rdp-off | rdp | '' – chỉ đọc
  trạng thái, không vượt cơ chế bảo vệ của hệ điều hành }
function DesktopReady(out Why, Code: string): Boolean;
{ tiến trình này chạy trong một phiên Remote Desktop (RDP) của Windows – mất hình khi cửa sổ RDP thu nhỏ / đóng }
function InRemoteSession: Boolean;
{ máy đang mở cửa sổ Remote Desktop (mstsc): vẫn vẽ màn hình phiên khi thu nhỏ – khoá chính thức
  HKCU\Software\Microsoft\Terminal Server Client\RemoteDesktop_SuppressWhenMinimized = 2 (không cần quyền quản trị) }
function RdpKeepRenderOn: Boolean;
function SetRdpKeepRender(Enable: Boolean): Boolean;

var
  { tiến trình phụ của dịch vụ Windows (LocalSystem trong phiên console – tdk_winsvc): chụp / điều khiển được cả màn hình
    khoá, đăng nhập, UAC bằng cách chạy ffmpeg & gửi phím trên đúng desktop đang nhận nhập (Default / Winlogon) }
  ServiceAgentMode: Boolean = False;

{ Windows: tên desktop đang nhận nhập ("Default", "Winlogon"…); '' nếu không mở được (tiến trình thường khi màn hình khoá) }
function InputDesktopName: string;
{ Windows, chế độ dịch vụ: gắn luồng gọi vào desktop đang nhận nhập (trước SendInput) – luồng không được có cửa sổ }
procedure AttachInputDesktop;
{ tham số ffmpeg phần nguồn hình (trước -i … ) cho vùng R; Filter = bộ lọc cần thêm đầu chuỗi -vf (macOS cắt vùng), '' nếu không }
function CaptureInputArgs(const R: TCapRect; Fps: Integer; Cursor: Boolean; out Filter: string): TStringArray;
{ Windows – Desktop Duplication (ddagrab): chụp theo pixel thật, không phụ thuộc DPI, dùng GPU. OutIdx = màn hình thứ mấy
  (màn hình chính = 0); Rel = vùng tính từ góc màn hình đó (W = 0: cả màn hình). Filter = bộ lọc phải đứng đầu -vf. }
function DdaInputArgs(OutIdx: Integer; const Rel: TCapRect; Fps: Integer; Cursor: Boolean; out Filter: string): TStringArray;
{ vùng R nằm trọn trong một màn hình → Idx (theo ListMonitors, màn hình chính = 0) + vùng tương đối }
function MonitorOf(const R: TCapRect; const L: TMonitorList; out Idx: Integer; out Rel: TCapRect): Boolean;
{ môi trường cho tiến trình ffmpeg: Windows thêm __COMPAT_LAYER=HighDpiAware – ffmpeg (gdigrab) dùng toạ độ pixel thật như
  tDesKit, không bị Windows co giãn theo DPI (125 %, 150 %…) làm vùng chụp lệch / "Failed to capture image (error 5)" }
procedure FFmpegEnv(Env: TStrings);
{ Windows: bật nhận biết DPI cho tiến trình (toạ độ pixel vật lý) – gọi sớm lúc khởi động }
procedure EnableDpiAwareness;
{ "1920×1080 tại (0, 0)" }
function MonitorLabel(const M: TMonitorInfo; Idx: Integer): string;
{ làm chẵn (bộ mã hóa yuv420p cần chiều chẵn) }
function EvenDown(V: Integer): Integer;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  tdk_sys, tdk_i18n;

function CapRect(X, Y, W, H: Integer): TCapRect;
begin
  Result.X := X;
  Result.Y := Y;
  Result.W := W;
  Result.H := H;
end;

function MonitorRect(const M: TMonitorInfo): TCapRect;
begin
  Result := CapRect(M.X, M.Y, M.W, M.H);
end;

function EvenDown(V: Integer): Integer;
begin
  Result := V and not 1;
  if Result < 2 then
    Result := 2;
end;

function MonitorLabel(const M: TMonitorInfo; Idx: Integer): string;
begin
  Result := Format(_('Màn hình %d'), [Idx + 1]) + ' · ' + IntToStr(M.W) + '×' + IntToStr(M.H);
  if M.Primary then
    Result := Result + ' · ' + _('chính');
end;

function VirtualDesktop(const L: TMonitorList): TCapRect;
var
  i, x2, y2: Integer;
begin
  if Length(L) = 0 then
    Exit(CapRect(0, 0, 0, 0));
  Result := CapRect(L[0].X, L[0].Y, 0, 0);
  x2 := L[0].X + L[0].W;
  y2 := L[0].Y + L[0].H;
  for i := 1 to High(L) do
  begin
    if L[i].X < Result.X then
      Result.X := L[i].X;
    if L[i].Y < Result.Y then
      Result.Y := L[i].Y;
    if L[i].X + L[i].W > x2 then
      x2 := L[i].X + L[i].W;
    if L[i].Y + L[i].H > y2 then
      y2 := L[i].Y + L[i].H;
  end;
  Result.W := x2 - Result.X;
  Result.H := y2 - Result.Y;
end;

procedure PrimaryFirst(var L: TMonitorList);
var
  i: Integer;
  t: TMonitorInfo;
begin
  for i := 1 to High(L) do
    if L[i].Primary then
    begin
      t := L[0];
      L[0] := L[i];
      L[i] := t;
      Break;
    end;
end;

{$IFDEF WINDOWS}
type
  TMonitorInfoExW = record
    cbSize: DWORD;
    rcMonitor, rcWork: TRect;
    dwFlags: DWORD;
    szDevice: array[0..31] of WideChar;
  end;
  PMonitorInfoExW = ^TMonitorInfoExW;

function GetMonitorInfoW_(hMon: THandle; lpmi: PMonitorInfoExW): BOOL; stdcall; external 'user32.dll' name 'GetMonitorInfoW';
function EnumDisplayMonitors_(hdc: HDC; lprcClip: PRect; lpfnEnum: Pointer; dwData: LPARAM): BOOL; stdcall;
  external 'user32.dll' name 'EnumDisplayMonitors';

type
  PMonitorList = ^TMonitorList;

{ danh sách riêng mỗi lần gọi (qua dwData) – nhiều luồng (phiên, tShare, tRecord) gọi cùng lúc không lẫn nhau }
function MonEnumProc(hMon: THandle; hdcMon: HDC; lprc: PRect; dwData: LPARAM): BOOL; stdcall;
var
  mi: TMonitorInfoExW;
  m: TMonitorInfo;
begin
  FillChar(mi, SizeOf(mi), 0);
  mi.cbSize := SizeOf(mi);
  if GetMonitorInfoW_(hMon, @mi) then
  begin
    m.X := mi.rcMonitor.Left;
    m.Y := mi.rcMonitor.Top;
    m.W := mi.rcMonitor.Right - mi.rcMonitor.Left;
    m.H := mi.rcMonitor.Bottom - mi.rcMonitor.Top;
    m.Primary := (mi.dwFlags and 1) <> 0;
    m.Name := UTF8Encode(WideString(PWideChar(@mi.szDevice[0])));
    SetLength(PMonitorList(dwData)^, Length(PMonitorList(dwData)^) + 1);
    PMonitorList(dwData)^[High(PMonitorList(dwData)^)] := m;
  end;
  Result := True;
end;

function ListMonitors: TMonitorList;
begin
  EnableDpiAwareness;
  Result := nil;
  EnumDisplayMonitors_(0, nil, @MonEnumProc, LPARAM(@Result));
  PrimaryFirst(Result);
end;

var
  DpiDone: Boolean = False;

procedure EnableDpiAwareness;
type
  TSetCtx = function(v: PtrInt): BOOL; stdcall;
  TSetAware = function: BOOL; stdcall;
var
  h: THandle;
  f1: TSetCtx;
  f2: TSetAware;
begin
  if DpiDone then
    Exit;
  DpiDone := True;
  h := GetModuleHandle('user32.dll');
  if h = 0 then
    Exit;
  Pointer(f1) := GetProcAddress(h, 'SetProcessDpiAwarenessContext');
  if Assigned(f1) and f1(-4) then   // DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2
    Exit;
  Pointer(f2) := GetProcAddress(h, 'SetProcessDPIAware');
  if Assigned(f2) then
    f2();
end;
{$ELSE}
procedure EnableDpiAwareness;
begin
end;

function DisplayName: string;
begin
  Result := GetEnvironmentVariable('DISPLAY');
  if Result = '' then
    Result := ':0';
end;

{ " 0: +*DP-1 1920/527x1080/296+0+0  DP-1" }
function ParseXrandr(const Txt: string): TMonitorList;
var
  L: TStringList;
  i, p, q: Integer;
  ln, geo, nm: string;
  m: TMonitorInfo;
  parts: TStringArray;
begin
  Result := nil;
  L := TStringList.Create;
  try
    L.Text := Txt;
    for i := 0 to L.Count - 1 do
    begin
      ln := Trim(L[i]);
      p := Pos(':', ln);
      if (p < 2) or not (ln[1] in ['0'..'9']) then
        Continue;
      parts := Trim(Copy(ln, p + 1, MaxInt)).Split([' '], TStringSplitOptions.ExcludeEmpty);
      if Length(parts) < 2 then
        Continue;
      nm := parts[0];
      geo := parts[1];   // 1920/527x1080/296+0+0
      m := Default(TMonitorInfo);
      m.Primary := Pos('*', nm) > 0;
      m.Name := StringReplace(StringReplace(nm, '+', '', []), '*', '', []);
      q := Pos('x', geo);
      if q = 0 then
        Continue;
      m.W := StrToIntDef(Copy(geo, 1, Pos('/', geo + '/') - 1), 0);
      geo := Copy(geo, q + 1, MaxInt);    // 1080/296+0+0
      m.H := StrToIntDef(Copy(geo, 1, Pos('/', geo + '/') - 1), 0);
      p := Pos('+', geo);
      if p = 0 then
        Continue;
      geo := Copy(geo, p + 1, MaxInt);    // 0+0
      q := Pos('+', geo);
      m.X := StrToIntDef(Copy(geo, 1, q - 1), 0);
      m.Y := StrToIntDef(Copy(geo, q + 1, MaxInt), 0);
      if (m.W > 0) and (m.H > 0) then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := m;
      end;
    end;
  finally
    L.Free;
  end;
end;

{ xdpyinfo: "  dimensions:    1280x800 pixels (338x211 millimeters)" }
function ParseXdpyinfo(const Txt: string): TMonitorList;
var
  p, q: Integer;
  t: string;
begin
  Result := nil;
  p := Pos('dimensions:', Txt);
  if p = 0 then
    Exit;
  t := Trim(Copy(Txt, p + 11, 40));
  q := Pos('x', t);
  if q = 0 then
    Exit;
  SetLength(Result, 1);
  Result[0] := Default(TMonitorInfo);
  Result[0].W := StrToIntDef(Copy(t, 1, q - 1), 0);
  t := Copy(t, q + 1, MaxInt);
  Result[0].H := StrToIntDef(Copy(t, 1, Pos(' ', t + ' ') - 1), 0);
  Result[0].Primary := True;
  Result[0].Name := 'screen';   {noi18n}
  if (Result[0].W <= 0) or (Result[0].H <= 0) then
    Result := nil;
end;

function ListMonitors: TMonitorList;
var
  outp: string;
  parts: TStringArray;
  i, w, h, x, y: Integer;
begin
  Result := nil;
  // kiểm thử nhiều màn hình trên Xvfb (không giả được RandR): TDK_MONITORS="1280x800+0+0,1280x800+1280+0"
  outp := GetEnvironmentVariable('TDK_MONITORS');
  if outp <> '' then
  begin
    parts := outp.Split([',']);
    for i := 0 to High(parts) do
      if SScanf(parts[i], '%dx%d+%d+%d', [@w, @h, @x, @y]) = 4 then   {noi18n}
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := Default(TMonitorInfo);
        Result[High(Result)].X := x;
        Result[High(Result)].Y := y;
        Result[High(Result)].W := w;
        Result[High(Result)].H := h;
        Result[High(Result)].Primary := i = 0;
        Result[High(Result)].Name := 'TEST-' + IntToStr(i);   {noi18n}
      end;
    if Length(Result) > 0 then
      Exit;
  end;
  {$IFDEF DARWIN}
  // macOS: chưa đọc toạ độ từng màn hình – ffmpeg avfoundation lấy theo số thứ tự; dùng system_profiler sau
  SetLength(Result, 1);
  Result[0] := Default(TMonitorInfo);
  Result[0].W := 1920;
  Result[0].H := 1080;
  Result[0].Primary := True;
  Result[0].Name := 'Capture screen 0';   {noi18n}
  Exit;
  {$ENDIF}
  if RunCapture('xrandr', ['--listmonitors'], outp, 5000) = 0 then
    Result := ParseXrandr(outp);
  if (Length(Result) = 0) and (RunCapture('xdpyinfo', [], outp, 5000) = 0) then
    Result := ParseXdpyinfo(outp);
  PrimaryFirst(Result);
end;
{$ENDIF}

function DdaInputArgs(OutIdx: Integer; const Rel: TCapRect; Fps: Integer; Cursor: Boolean; out Filter: string): TStringArray;
var
  src: string;
begin
  if Fps < 1 then
    Fps := 30;
  src := 'ddagrab=output_idx=' + IntToStr(OutIdx) + ':framerate=' + IntToStr(Fps) + ':draw_mouse=' + IntToStr(Ord(Cursor));   {noi18n}
  if (Rel.W > 0) and (Rel.H > 0) then
    src := src + ':video_size=' + IntToStr(Rel.W) + 'x' + IntToStr(Rel.H) + ':offset_x=' + IntToStr(Rel.X) + ':offset_y=' +
      IntToStr(Rel.Y);   {noi18n}
  Result := ['-f', 'lavfi', '-i', src];
  Filter := 'hwdownload,format=bgra';   {noi18n}
end;

function MonitorOf(const R: TCapRect; const L: TMonitorList; out Idx: Integer; out Rel: TCapRect): Boolean;
var
  i: Integer;
begin
  Result := False;
  Idx := -1;
  Rel := CapRect(0, 0, 0, 0);
  for i := 0 to High(L) do
    if (R.X >= L[i].X) and (R.Y >= L[i].Y) and (R.X + R.W <= L[i].X + L[i].W) and (R.Y + R.H <= L[i].Y + L[i].H) then
    begin
      Idx := i;
      if (R.X = L[i].X) and (R.Y = L[i].Y) and (R.W = L[i].W) and (R.H = L[i].H) then
        Rel := CapRect(0, 0, 0, 0)   // cả màn hình
      else
        Rel := CapRect(R.X - L[i].X, R.Y - L[i].Y, R.W, R.H);
      Exit(True);
    end;
end;

procedure FFmpegEnv(Env: TStrings);
{$IFDEF WINDOWS}
var
  i: Integer;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  Env.Clear;
  for i := 1 to GetEnvironmentVariableCount do
    if Pos('__COMPAT_LAYER=', UpperCase(GetEnvironmentString(i))) <> 1 then
      Env.Add(GetEnvironmentString(i));
  Env.Add('__COMPAT_LAYER=HighDpiAware');   {noi18n}
  {$ENDIF}
end;

{$IFDEF WINDOWS}
function OpenInputDesktop_(dwFlags: DWORD; fInherit: BOOL; dwDesiredAccess: DWORD): THandle; stdcall;
  external 'user32.dll' name 'OpenInputDesktop';
function CloseDesktop_(h: THandle): BOOL; stdcall; external 'user32.dll' name 'CloseDesktop';
function GetUserObjectInformationW_(h: THandle; nIndex: Integer; pvInfo: Pointer; nLength: DWORD; lpnLengthNeeded: PDWORD): BOOL;
  stdcall; external 'user32.dll' name 'GetUserObjectInformationW';

{ trạng thái kết nối của phiên Windows hiện tại (WTSConnectState): 0 = đang dùng, 4 = đã ngắt; -1 = không đọc được }
function SessionConnectState: Integer;
type
  TQuery = function(hServer: THandle; SessionId: DWORD; InfoClass: Integer; out Buf: Pointer; out Bytes: DWORD): BOOL; stdcall;
  TFree = procedure(p: Pointer); stdcall;
var
  h: THandle;
  q: TQuery;
  f: TFree;
  b: Pointer;
  n: DWORD;
begin
  Result := -1;
  h := LoadLibrary('wtsapi32.dll');
  if h = 0 then
    Exit;
  try
    Pointer(q) := GetProcAddress(h, 'WTSQuerySessionInformationW');
    Pointer(f) := GetProcAddress(h, 'WTSFreeMemory');
    if not Assigned(q) or not Assigned(f) then
      Exit;
    b := nil;
    if q(0, DWORD(-1), 8, b, n) and (b <> nil) then   // WTS_CURRENT_SESSION, WTSConnectState
    begin
      if n >= 4 then
        Result := PInteger(b)^;
      f(b);
    end;
  finally
    FreeLibrary(h);
  end;
end;
{$ENDIF}

{$IFDEF WINDOWS}
function SetThreadDesktop_(h: THandle): BOOL; stdcall; external 'user32.dll' name 'SetThreadDesktop';

function DeskName(h: THandle): string;
var
  nm: array[0..63] of WideChar;
  need: DWORD;
begin
  Result := '';
  FillChar(nm, SizeOf(nm), 0);
  if GetUserObjectInformationW_(h, 2, @nm[0], SizeOf(nm) - 2, @need) then
    Result := UTF8Encode(WideString(PWideChar(@nm[0])));
end;

function InputDesktopName: string;
var
  h: THandle;
begin
  Result := '';
  h := OpenInputDesktop_(0, False, 1);
  if h <> 0 then
  begin
    Result := DeskName(h);
    CloseDesktop_(h);
  end;
end;

threadvar
  TvDesk: string;
  TvTick: QWord;
  TvHandle: THandle;   // desktop luồng đang gắn – đóng khi chuyển sang desktop khác (không rò mỗi lần khoá / mở khoá)

procedure AttachInputDesktop;
var
  h: THandle;
  nm: string;
begin
  if not ServiceAgentMode or (GetTickCount64 - TvTick < 250) then
    Exit;
  TvTick := GetTickCount64;
  h := OpenInputDesktop_(0, False, $01FF);   // GENERIC_ALL cho desktop
  if h = 0 then
    Exit;
  nm := DeskName(h);
  if (nm <> TvDesk) and SetThreadDesktop_(h) then
  begin
    TvDesk := nm;   // giữ handle mở trong lúc luồng còn gắn vào
    if TvHandle <> 0 then
      CloseDesktop_(TvHandle);
    TvHandle := h;
  end
  else
    CloseDesktop_(h);
end;
{$ELSE}
function InputDesktopName: string;
begin
  Result := '';
end;

procedure AttachInputDesktop;
begin
end;
{$ENDIF}

function DesktopReady(out Why, Code: string): Boolean;
{$IFDEF WINDOWS}
var
  h: THandle;
  nm: array[0..63] of WideChar;
  need: DWORD;
  dn: string;
{$ENDIF}
begin
  Why := '';
  Code := '';
  Result := True;
  {$IFDEF WINDOWS}
  if SessionConnectState = 4 then
  begin
    Code := 'rdp-off';   {noi18n}
    Why := _('Phiên Windows của máy kia đang ngắt (cửa sổ Remote Desktop đã đóng) nên không có màn hình để chụp. Đăng nhập lại trên máy đó, hoặc cài Chế độ dịch vụ Windows ở đó.');
    Exit(False);
  end;
  dn := '';
  h := OpenInputDesktop_(0, False, 1);   // DESKTOP_READOBJECTS
  if h <> 0 then
  begin
    FillChar(nm, SizeOf(nm), 0);
    if GetUserObjectInformationW_(h, 2, @nm[0], SizeOf(nm) - 2, @need) then   // UOI_NAME
      dn := UTF8Encode(WideString(PWideChar(@nm[0])));
    CloseDesktop_(h);
  end;
  if ServiceAgentMode then
  begin
    if (dn <> '') and not SameText(dn, 'Default') then
      Code := 'secure';   {noi18n}  // dịch vụ chụp được cả màn hình khoá / UAC
    Exit(True);
  end;
  if (h = 0) or ((dn <> '') and not SameText(dn, 'Default')) then
  begin
    Code := 'locked';   {noi18n}
    Why := _('Máy kia đang khoá màn hình hoặc đang hiện hộp thoại bảo mật (UAC, Ctrl+Alt+Del) – Windows không cho chụp lúc này. Mở khoá / trả lời hộp thoại trên máy đó.');
    Exit(False);
  end;
  if GetSystemMetrics($1000) <> 0 then   // SM_REMOTESESSION: chụp được, nhưng chỉ khi cửa sổ Remote Desktop đang mở
    Code := 'rdp';   {noi18n}
  {$ENDIF}
end;

function InRemoteSession: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := GetSystemMetrics($1000) <> 0;   // SM_REMOTESESSION
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

{$IFDEF WINDOWS}
const
  RDP_KEY = 'Software\Microsoft\Terminal Server Client';   {noi18n}
  RDP_KEY32 = 'Software\Wow6432Node\Microsoft\Terminal Server Client';   {noi18n}
  RDP_VAL: UnicodeString = 'RemoteDesktop_SuppressWhenMinimized';   {noi18n}

function RegOpenKeyExW_(h: HKEY; sub: PWideChar; opt: DWORD; sam: DWORD; out r: HKEY): LongInt; stdcall; external 'advapi32.dll' name 'RegOpenKeyExW';
function RegCreateKeyExW_(h: HKEY; sub: PWideChar; res: DWORD; cls: PWideChar; opt, sam: DWORD; sec: Pointer; out r: HKEY; disp: PDWORD): LongInt; stdcall; external 'advapi32.dll' name 'RegCreateKeyExW';
function RegQueryValueExW_(h: HKEY; nm: PWideChar; res: PDWORD; typ: PDWORD; data: Pointer; len: PDWORD): LongInt; stdcall; external 'advapi32.dll' name 'RegQueryValueExW';
function RegSetValueExW_(h: HKEY; nm: PWideChar; res: DWORD; typ: DWORD; data: Pointer; len: DWORD): LongInt; stdcall; external 'advapi32.dll' name 'RegSetValueExW';
function RegDeleteValueW_(h: HKEY; nm: PWideChar): LongInt; stdcall; external 'advapi32.dll' name 'RegDeleteValueW';
function RegCloseKey_(h: HKEY): LongInt; stdcall; external 'advapi32.dll' name 'RegCloseKey';
{$ENDIF}

function RdpKeepRenderOn: Boolean;
{$IFDEF WINDOWS}
var
  k: HKEY;
  v, n: DWORD;
  ks: UnicodeString;
{$ENDIF}
begin
  Result := False;
  {$IFDEF WINDOWS}
  ks := UnicodeString(RDP_KEY);
  if RegOpenKeyExW_(HKEY_CURRENT_USER, PWideChar(ks), 0, KEY_READ, k) = 0 then
  begin
    v := 0;
    n := SizeOf(v);
    Result := (RegQueryValueExW_(k, PWideChar(RDP_VAL), nil, nil, @v, @n) = 0) and (v = 2);
    RegCloseKey_(k);
  end;
  {$ENDIF}
end;

function SetRdpKeepRender(Enable: Boolean): Boolean;
{$IFDEF WINDOWS}
var
  k: HKEY;
  v: DWORD;
  i: Integer;
  ks: UnicodeString;
{$ENDIF}
begin
  Result := False;
  {$IFDEF WINDOWS}
  v := 2;
  for i := 0 to 1 do   // mstsc 64 bit và 32 bit
  begin
    if i = 0 then ks := UnicodeString(RDP_KEY) else ks := UnicodeString(RDP_KEY32);
    if RegCreateKeyExW_(HKEY_CURRENT_USER, PWideChar(ks), 0, nil, 0, KEY_WRITE, nil, k, nil) = 0 then
    begin
      if Enable then
        Result := (RegSetValueExW_(k, PWideChar(RDP_VAL), 0, REG_DWORD, @v, SizeOf(v)) = 0) or Result
      else
      begin
        RegDeleteValueW_(k, PWideChar(RDP_VAL));
        Result := True;
      end;
      RegCloseKey_(k);
    end;
  end;
  {$ENDIF}
end;

function CaptureSupported(out Why: string): Boolean;
begin
  Why := '';
  Result := True;
  {$IFDEF LINUX}
  if SameText(GetEnvironmentVariable('XDG_SESSION_TYPE'), 'wayland') and (GetEnvironmentVariable('DISPLAY') = '') then
  begin
    Why := _('Phiên Wayland chưa được hỗ trợ: đăng nhập bằng phiên "Ubuntu on Xorg" / X11 để quay và điều khiển màn hình.');
    Exit(False);
  end;
  if GetEnvironmentVariable('DISPLAY') = '' then
  begin
    Why := _('Không thấy màn hình X11 (biến DISPLAY trống).');
    Exit(False);
  end;
  {$ENDIF}
end;

function CaptureInputArgs(const R: TCapRect; Fps: Integer; Cursor: Boolean; out Filter: string): TStringArray;
var
  cur: string;
begin
  Filter := '';
  if Fps < 1 then
    Fps := 30;
  if Cursor then
    cur := '1'
  else
    cur := '0';
  {$IFDEF WINDOWS}
  Result := ['-f', 'gdigrab', '-framerate', IntToStr(Fps), '-draw_mouse', cur, '-offset_x', IntToStr(R.X),
    '-offset_y', IntToStr(R.Y), '-video_size', IntToStr(R.W) + 'x' + IntToStr(R.H), '-i', 'desktop'];   {noi18n}
  {$ELSE}
  {$IFDEF DARWIN}
  Result := ['-f', 'avfoundation', '-framerate', IntToStr(Fps), '-capture_cursor', cur, '-pixel_format', 'nv12',
    '-i', 'Capture screen 0:none'];   {noi18n}
  Filter := 'crop=' + IntToStr(R.W) + ':' + IntToStr(R.H) + ':' + IntToStr(R.X) + ':' + IntToStr(R.Y);
  {$ELSE}
  Result := ['-f', 'x11grab', '-framerate', IntToStr(Fps), '-draw_mouse', cur, '-video_size',
    IntToStr(R.W) + 'x' + IntToStr(R.H), '-i', DisplayName + '+' + IntToStr(R.X) + ',' + IntToStr(R.Y)];   {noi18n}
  {$ENDIF}
  {$ENDIF}
end;

end.

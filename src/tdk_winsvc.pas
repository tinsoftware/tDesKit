{ tDesKit – **chế độ dịch vụ Windows** (truy cập không người trực kể cả khi màn hình khoá, màn hình đăng nhập, UAC, sau khi phiên
  Remote Desktop ngắt hoặc máy vừa khởi động lại chưa ai đăng nhập) – cùng cách các phần mềm điều khiển từ xa chuyên nghiệp làm:

  - Dịch vụ `tDesKit` (LocalSystem, tự chạy) = `tDesKit-cli.exe --service`: theo dõi **phiên console đang hiện**
    (WTSGetActiveConsoleSessionId) và giữ một **tiến trình phụ** `tDesKit-cli.exe --service-agent` chạy trong phiên đó bằng
    token LocalSystem (DuplicateTokenEx + TokenSessionId + CreateProcessAsUserW) – phiên đổi (đăng xuất, RDP ngắt, người khác đăng
    nhập) thì mở lại trong phiên mới. Tiến trình phụ và mọi ffmpeg con nằm trong một Job (KILL_ON_JOB_CLOSE) – dịch vụ dừng là dừng hết.
  - Tiến trình phụ (`ServiceAgentMode`): máy chủ tDK1 bình thường, **chỉ nhận mật khẩu cố định** (không có mật khẩu một lần, không ai
    bấm Chấp nhận), chạy ffmpeg / gửi phím trên đúng desktop đang nhận nhập (Default / Winlogon), dải báo nổi `tdk_winbanner` có nút Ngắt,
    Ctrl+Alt+Del qua SendSAS.
  - Cài / gỡ cần quyền quản trị (UAC – chủ máy đồng ý); dữ liệu dịch vụ ở `%ProgramData%\tDesKit\service\` chỉ SYSTEM + Administrators
    đọc được: bản sao host.key (cùng ID máy) + remote.json (mật khẩu cố định đã mã hóa) + svc.ini (thư mục ffmpeg, chính sách SAS cũ).
  Các nền tảng khác: hàm trả "không hỗ trợ". Không phụ thuộc LCL. }
unit tdk_winsvc;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  SVC_NAME = 'tDesKit';                         {noi18n}
  SVC_DISPLAY = 'tDesKit Remote Service';       {noi18n}
  SVC_FW_RULE = 'tDesKit Service';              {noi18n}

{ -1 chưa cài (hoặc không phải Windows) · 0 đã dừng · 1 đang chạy · 2 đang khởi động / dừng }
function SvcState: Integer;
function ServiceDataDir: string;
{ cài (hoặc cài lại) dịch vụ – cần quyền quản trị. FromData = thư mục dữ liệu của người dùng (host.key, remote.json có mật khẩu cố định) }
function SvcInstall(const FromData: string; out Err: string): Boolean;
function SvcUninstall(out Err: string): Boolean;
{ tDesKit-cli --service (Trình quản lý dịch vụ gọi) – trả mã thoát }
function SvcRunDispatcher: Integer;
{ tiến trình phụ: đặt thư mục dữ liệu / ffmpeg của dịch vụ, bật ServiceAgentMode }
procedure SvcAgentPrepare;
procedure SvcLog(const S: string);
{ giao diện: chạy tDesKit-cli bằng quyền quản trị (UAC) với tham số, chờ xong; Out = nội dung tệp kết quả }
function RunCliElevated(const Params: string; out Output: string; out Code: Integer): Boolean;

var
  { giao diện gán (Application.ProcessMessages) để cửa sổ không đơ trong lúc chờ cài / gỡ dịch vụ }
  ElevatedWaitTick: procedure = nil;

implementation

uses
  {$IFDEF WINDOWS}Windows, Registry, ShellApi,{$ENDIF}
  Process, IniFiles, StrUtils, tdk_sys, tdk_i18n, tdk_capture, tdk_tools, tdk_host, tdk_proto;

function ServiceDataDir: string;
var
  pd: string;
begin
  pd := EnvUtf8('ProgramData');
  if pd = '' then
    pd := 'C:\ProgramData';   {noi18n}
  Result := IncludeTrailingPathDelimiter(pd) + 'tDesKit' + PathDelim + 'service' + PathDelim;   {noi18n}
end;

procedure SvcLog(const S: string);
var
  f: TextFile;
  fn: string;
begin
  fn := ServiceDataDir + 'service.log';
  try
    ForceDirectories(ServiceDataDir);
    if FileExists(fn) and (FileSizeOf(fn) > 512 * 1024) then
    begin
      SysUtils.DeleteFile(fn + '.1');
      SysUtils.RenameFile(fn, fn + '.1');
    end;
    AssignFile(f, fn);
    if FileExists(fn) then Append(f) else Rewrite(f);
    WriteLn(f, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), '  ', S);
    CloseFile(f);
  except
  end;
end;

procedure SvcAgentPrepare;
var
  ini: TIniFile;
  ff: string;
begin
  ServiceAgentMode := True;
  {$IFDEF WINDOWS}
  SetEnvironmentVariableW('TDK_DATA', PWideChar(UnicodeString(ServiceDataDir)));
  ini := TIniFile.Create(ServiceDataDir + 'svc.ini');
  try
    ff := ini.ReadString('service', 'ffmpeg_dir', '');
  finally
    ini.Free;
  end;
  if ff <> '' then
    SetEnvironmentVariableW('TDK_FFMPEG_DIR', PWideChar(UnicodeString(ff)));
  // chỉ dùng ffmpeg trong thư mục của dịch vụ – không tìm cạnh exe / PATH (thư mục người dùng ghi được)
  SetEnvironmentVariableW('TDK_FFMPEG_ONLY', '1');
  {$ENDIF}
end;

{$IFDEF WINDOWS}
{$PACKRECORDS C}
type
  TSvcStatus = record
    dwServiceType, dwCurrentState, dwControlsAccepted, dwWin32ExitCode, dwServiceSpecificExitCode, dwCheckPoint, dwWaitHint: DWORD;
  end;
  TSvcTableEntry = record
    Name: PWideChar;
    Proc: Pointer;
  end;
  TScAction = record
    AType, Delay: DWORD;
  end;
  TFailureActions = record
    dwResetPeriod: DWORD;
    lpRebootMsg, lpCommand: PWideChar;
    cActions: DWORD;
    lpsaActions: Pointer;
  end;
  TJobBasic = record
    PerProcessUserTimeLimit, PerJobUserTimeLimit: Int64;
    LimitFlags: DWORD;
    MinimumWorkingSetSize, MaximumWorkingSetSize: PtrUInt;
    ActiveProcessLimit: DWORD;
    Affinity: PtrUInt;
    PriorityClass, SchedulingClass: DWORD;
  end;
  TJobExt = record
    Basic: TJobBasic;
    Io: array[0..5] of QWord;
    ProcessMemoryLimit, JobMemoryLimit, PeakProcessMemoryUsed, PeakJobMemoryUsed: PtrUInt;
  end;

const
  ADV = 'advapi32.dll';
  SC_MANAGER_CONNECT = 1;
  SC_MANAGER_ALL_ACCESS_ = $F003F;
  SERVICE_ALL_ACCESS_ = $F01FF;
  SERVICE_QUERY_STATUS_ = 4;
  SERVICE_WIN32_OWN_PROCESS_ = $10;
  SERVICE_AUTO_START_ = 2;
  SERVICE_ERROR_NORMAL_ = 1;
  ST_STOPPED = 1; ST_START_PENDING = 2; ST_STOP_PENDING = 3; ST_RUNNING = 4;
  CTL_STOP = 1; CTL_INTERROGATE = 4; CTL_SHUTDOWN = 5; CTL_SESSIONCHANGE = $E;
  ACCEPT_STOP = 1; ACCEPT_SHUTDOWN = 4; ACCEPT_SESSIONCHANGE = $80;

function OpenSCManagerW_(m, db: PWideChar; acc: DWORD): THandle; stdcall; external ADV name 'OpenSCManagerW';
function CreateServiceW_(sc: THandle; name, disp: PWideChar; acc, typ, start, errc: DWORD; bin, grp: PWideChar; tag: PDWORD;
  deps, user, pw: PWideChar): THandle; stdcall; external ADV name 'CreateServiceW';
function OpenServiceW_(sc: THandle; name: PWideChar; acc: DWORD): THandle; stdcall; external ADV name 'OpenServiceW';
function DeleteService_(h: THandle): BOOL; stdcall; external ADV name 'DeleteService';
function StartServiceW_(h: THandle; n: DWORD; args: Pointer): BOOL; stdcall; external ADV name 'StartServiceW';
function ControlService_(h: THandle; c: DWORD; var st: TSvcStatus): BOOL; stdcall; external ADV name 'ControlService';
function QueryServiceStatus_(h: THandle; var st: TSvcStatus): BOOL; stdcall; external ADV name 'QueryServiceStatus';
function CloseServiceHandle_(h: THandle): BOOL; stdcall; external ADV name 'CloseServiceHandle';
function ChangeServiceConfig2W_(h: THandle; lvl: DWORD; info: Pointer): BOOL; stdcall; external ADV name 'ChangeServiceConfig2W';
function StartServiceCtrlDispatcherW_(t: Pointer): BOOL; stdcall; external ADV name 'StartServiceCtrlDispatcherW';
function RegisterServiceCtrlHandlerExW_(name: PWideChar; proc, ctx: Pointer): THandle; stdcall;
  external ADV name 'RegisterServiceCtrlHandlerExW';
function SetServiceStatus_(h: THandle; var st: TSvcStatus): BOOL; stdcall; external ADV name 'SetServiceStatus';
function OpenProcessToken_(p: THandle; acc: DWORD; var tok: THandle): BOOL; stdcall; external ADV name 'OpenProcessToken';
function DuplicateTokenEx_(h: THandle; acc: DWORD; sa: Pointer; imp, typ: Integer; var nh: THandle): BOOL; stdcall;
  external ADV name 'DuplicateTokenEx';
function SetTokenInformation_(h: THandle; cls: Integer; info: Pointer; len: DWORD): BOOL; stdcall;
  external ADV name 'SetTokenInformation';
function CreateProcessAsUserW_(tok: THandle; app, cmd: PWideChar; pa, ta: Pointer; inh: BOOL; flags: DWORD; env: Pointer;
  dir: PWideChar; var si: TStartupInfoW; var pi: TProcessInformation): BOOL; stdcall; external ADV name 'CreateProcessAsUserW';
function WTSGetActiveConsoleSessionId_: DWORD; stdcall; external 'kernel32.dll' name 'WTSGetActiveConsoleSessionId';
function CreateJobObjectW_(sa: Pointer; name: PWideChar): THandle; stdcall; external 'kernel32.dll' name 'CreateJobObjectW';
function SetInformationJobObject_(h: THandle; cls: Integer; info: Pointer; len: DWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'SetInformationJobObject';
function AssignProcessToJobObject_(job, proc: THandle): BOOL; stdcall; external 'kernel32.dll' name 'AssignProcessToJobObject';
function TerminateJobObject_(job: THandle; code: UINT): BOOL; stdcall; external 'kernel32.dll' name 'TerminateJobObject';

function CliExe: string;
begin
  Result := ExeDir + 'tDesKit-cli.exe';   {noi18n}
  if not FileExists(Result) then
    Result := ExpandFileName(ParamStr(0));
end;

function SvcState: Integer;
var
  sc, h: THandle;
  st: TSvcStatus;
begin
  Result := -1;
  sc := OpenSCManagerW_(nil, nil, SC_MANAGER_CONNECT);
  if sc = 0 then
    Exit;
  h := OpenServiceW_(sc, SVC_NAME, SERVICE_QUERY_STATUS_);
  if h <> 0 then
  begin
    FillChar(st, SizeOf(st), 0);
    if QueryServiceStatus_(h, st) then
      case st.dwCurrentState of
        ST_STOPPED: Result := 0;
        ST_RUNNING: Result := 1;
      else
        Result := 2;
      end;
    CloseServiceHandle_(h);
  end;
  CloseServiceHandle_(sc);
end;

function RunHidden(const Exe: string; const Args: array of string): string;
var
  i: Integer;
  a: TStringArray;
begin
  SetLength(a, Length(Args));
  for i := 0 to High(Args) do
    a[i] := Args[i];
  RunCapture(Exe, a, Result, 30000);
end;

procedure StopAndWait(h: THandle);
var
  st: TSvcStatus;
  i: Integer;
begin
  FillChar(st, SizeOf(st), 0);
  ControlService_(h, CTL_STOP, st);
  for i := 1 to 40 do
  begin
    if QueryServiceStatus_(h, st) and (st.dwCurrentState = ST_STOPPED) then
      Break;
    Sleep(250);
  end;
end;

procedure FirewallRules(Add: Boolean);
var
  ns, exe: string;
begin
  ns := EnvUtf8('SystemRoot') + '\System32\netsh.exe';   {noi18n}
  exe := ServiceDataDir + 'bin' + PathDelim + ExtractFileName(CliExe);   // đúng tệp dịch vụ chạy (không phải bản người dùng ghi được)
  RunHidden(ns, ['advfirewall', 'firewall', 'delete', 'rule', 'name=' + SVC_FW_RULE]);   {noi18n}
  if not Add then
    Exit;
  RunHidden(ns, ['advfirewall', 'firewall', 'add', 'rule', 'name=' + SVC_FW_RULE, 'dir=in', 'action=allow', 'profile=private,domain',
    'program=' + exe, 'protocol=TCP', 'localport=' + IntToStr(TDK_PORT)]);   {noi18n}
  RunHidden(ns, ['advfirewall', 'firewall', 'add', 'rule', 'name=' + SVC_FW_RULE, 'dir=in', 'action=allow', 'profile=private,domain',
    'program=' + exe, 'protocol=UDP', 'localport=' + IntToStr(TDK_DISCOVERY_PORT)]);   {noi18n}
end;

const
  SAS_KEY = '\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System';   {noi18n}

{ chính sách "Bật / tắt tạo Ctrl+Alt+Del bằng phần mềm": 1 = Dịch vụ (cho SendSAS của dịch vụ). Trả giá trị cũ (-1 = chưa đặt) }
function SetSasPolicy(V: Integer): Integer;
var
  r: TRegistry;
begin
  Result := -1;
  r := TRegistry.Create(KEY_READ or KEY_WRITE or KEY_WOW64_64KEY);
  try
    r.RootKey := HKEY_LOCAL_MACHINE;
    if r.OpenKey(SAS_KEY, True) then
    begin
      if r.ValueExists('SoftwareSASGeneration') then   {noi18n}
        Result := r.ReadInteger('SoftwareSASGeneration');   {noi18n}
      if V < 0 then
        r.DeleteValue('SoftwareSASGeneration')   {noi18n}
      else
        r.WriteInteger('SoftwareSASGeneration', V);   {noi18n}
    end;
  finally
    r.Free;
  end;
end;

function CopyFileRaw(const A, B: string): Boolean;
begin
  Result := CopyFileW(PWideChar(UnicodeString(A)), PWideChar(UnicodeString(B)), False);
end;

{ chép tDesKit-cli.exe + ffmpeg.exe (+ *.dll cạnh ffmpeg) vào Dst (thư mục của dịch vụ, chỉ SYSTEM + Administrators ghi được) }
procedure RemoveServiceBinaries(const Dst: string); forward;

function CopyServiceBinaries(const Dst, FFDir: string; out Err: string): Boolean;
var
  sr: TSearchRec;
  d: string;
begin
  Result := False;
  Err := '';
  d := IncludeTrailingPathDelimiter(Dst);
  RemoveServiceBinaries(Dst);   // tệp cũ / hard link đặt sẵn: xoá tên, chép bản mới
  ForceDirectories(d);
  if not CopyFileRaw(CliExe, d + ExtractFileName(CliExe)) or
    not CopyFileRaw(IncludeTrailingPathDelimiter(FFDir) + 'ffmpeg.exe', d + 'ffmpeg.exe') then
  begin
    Err := Format(_('Không chép được tDesKit-cli / ffmpeg sang %s (dịch vụ cũ còn chạy?).'), [d]);
    Exit;
  end;
  if FindFirst(IncludeTrailingPathDelimiter(FFDir) + '*.dll', faAnyFile, sr) = 0 then
  try
    repeat
      // chỉ DLL của ffmpeg (bản "shared") – không mang DLL lạ trong thư mục người dùng vào nơi chạy bằng quyền SYSTEM
      if AnsiStartsText('av', sr.Name) or AnsiStartsText('sw', sr.Name) or AnsiStartsText('postproc', sr.Name) then
        CopyFileRaw(IncludeTrailingPathDelimiter(FFDir) + sr.Name, d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  Result := True;
end;

{ xoá service\bin khi gỡ dịch vụ }
procedure RemoveServiceBinaries(const Dst: string);
var
  sr: TSearchRec;
  d: string;
begin
  d := IncludeTrailingPathDelimiter(Dst);
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) = 0 then
        SysUtils.DeleteFile(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  RemoveDir(d);
end;

{ chiếm lại và khoá thư mục dịch vụ: %ProgramData% cho người dùng thường TẠO thư mục con (và làm chủ nó) – kẻ xấu tạo sẵn
  %ProgramData%\tDesKit\service\bin rồi đợi quản trị cài dịch vụ là thay được tDesKit-cli / ffmpeg / DLL chạy bằng quyền SYSTEM.
  Không nhận liên kết / junction; đổi chủ cả cây về Administrators, đặt lại quyền (bỏ mọi quyền riêng), khoá: ProgramData\tDesKit
  SYSTEM + Administrators toàn quyền, Users chỉ đọc; service chỉ SYSTEM + Administrators. Lệnh nào lỗi → không cài }
function SecureServiceDirs(const Sd: string; out Err: string): Boolean;
var
  top, svc, ic, outp: string;
  a: DWORD;
  rc: Integer;
begin
  Result := False;
  svc := ExcludeTrailingPathDelimiter(Sd);
  top := ExtractFileDir(svc);
  ForceDirectories(svc);
  a := GetFileAttributesW(PWideChar(UnicodeString(top)));
  if (a = DWORD($FFFFFFFF)) or ((a and FILE_ATTRIBUTE_REPARSE_POINT) <> 0) then
  begin
    Err := Format(_('Thư mục %s không an toàn (liên kết / không tạo được) – xoá nó rồi cài lại.'), [top]);
    Exit;
  end;
  a := GetFileAttributesW(PWideChar(UnicodeString(svc)));
  if (a = DWORD($FFFFFFFF)) or ((a and FILE_ATTRIBUTE_REPARSE_POINT) <> 0) then
  begin
    Err := Format(_('Thư mục %s không an toàn (liên kết / không tạo được) – xoá nó rồi cài lại.'), [svc]);
    Exit;
  end;
  ic := EnvUtf8('SystemRoot') + '\System32\icacls.exe';   {noi18n}
  rc := RunCapture(ic, [top, '/setowner', '*S-1-5-32-544', '/T', '/C', '/Q'], outp, 60000);   {noi18n}
  if rc = 0 then
    rc := RunCapture(ic, [top, '/reset', '/T', '/C', '/Q'], outp, 60000);   {noi18n}
  if rc = 0 then
    rc := RunCapture(ic, [top, '/inheritance:r', '/grant:r', '*S-1-5-18:(OI)(CI)F', '/grant:r', '*S-1-5-32-544:(OI)(CI)F',
      '/grant:r', '*S-1-5-32-545:(OI)(CI)RX', '/Q'], outp, 60000);   {noi18n}
  if rc = 0 then
    rc := RunCapture(ic, [svc, '/inheritance:r', '/grant:r', '*S-1-5-18:(OI)(CI)F', '/grant:r', '*S-1-5-32-544:(OI)(CI)F', '/Q'],
      outp, 60000);   {noi18n}
  if rc <> 0 then
  begin
    Err := Format(_('Không khoá được quyền thư mục dịch vụ %s (icacls mã %d).'), [svc, rc]) + ' ' + Trim(Copy(outp, 1, 300));
    Exit;
  end;
  Result := True;
end;

function SvcInstall(const FromData: string; out Err: string): Boolean;
var
  sc, h: THandle;
  bin, desc, sd, ff, from: UnicodeString;
  dsc: PWideChar;
  fa: TFailureActions;
  acts: array[0..2] of TScAction;
  ini: TIniFile;
  o: THostOpts;
  prev: Integer;
  oldData: string;
begin
  Result := False;
  Err := '';
  sc := OpenSCManagerW_(nil, nil, SC_MANAGER_ALL_ACCESS_);
  if sc = 0 then
  begin
    Err := _('Cần quyền quản trị để cài dịch vụ.');
    Exit;
  end;
  try
    from := UnicodeString(IncludeTrailingPathDelimiter(FromData));
    oldData := EnvUtf8('TDK_DATA');
    // 1. đọc dữ liệu người dùng: phải có mật khẩu cố định + ffmpeg
    SetEnvironmentVariableW('TDK_DATA', PWideChar(from));
    if not HasFixedPassword then
    begin
      Err := _('Đặt mật khẩu cố định trước (dịch vụ chỉ nhận kết nối bằng mật khẩu cố định).');
      Exit;
    end;
    ff := UnicodeString(ExtractFileDir(FFmpegExe));
    if ff = '' then
    begin
      Err := _('Chưa có ffmpeg – mở tDesKit để tải về trước.');
      Exit;
    end;
    // 2. dừng bản cũ, chép danh tính + cấu hình sang thư mục dịch vụ (chỉ SYSTEM + Administrators)
    h := OpenServiceW_(sc, SVC_NAME, SERVICE_ALL_ACCESS_);
    if h <> 0 then
    begin
      StopAndWait(h);
      DeleteService_(h);
      CloseServiceHandle_(h);
      Sleep(500);
    end;
    sd := UnicodeString(ServiceDataDir);
    if not SecureServiceDirs(string(sd), Err) then
      Exit;
    // tệp đích có thể là hard link do người khác đặt sẵn – xoá tên trước rồi mới chép (không ghi xuyên vào tệp của họ)
    SysUtils.DeleteFile(string(sd) + 'host.key');
    SysUtils.DeleteFile(string(sd) + 'remote.json');
    if not CopyFileRaw(string(from) + 'host.key', string(sd) + 'host.key') or
      not CopyFileRaw(string(from) + 'remote.json', string(sd) + 'remote.json') then
    begin
      Err := Format(_('Không chép được dữ liệu sang %s.'), [string(sd)]);
      Exit;
    end;
    SetEnvironmentVariableW('TDK_DATA', PWideChar(sd));
    o := LoadHostOpts;
    o.Listen := True;
    o.Unattended := True;
    o.AutoAccept := False;
    SaveHostOpts(o);
    // 3. chính sách Ctrl+Alt+Del bằng phần mềm cho dịch vụ (ghi lại giá trị cũ để gỡ thì trả lại)
    ini := TIniFile.Create(string(sd) + 'svc.ini');
    try
      ini.WriteString('service', 'ffmpeg_dir', string(ff));
      ini.WriteString('service', 'exe', CliExe);
      ini.WriteString('service', 'installed', FormatDateTime('yyyy-mm-dd hh:nn', Now));
      if not ini.ValueExists('service', 'sas_prev') then
      begin
        prev := SetSasPolicy(1);
        ini.WriteInteger('service', 'sas_prev', prev);
      end
      else
        SetSasPolicy(1);
    finally
      ini.Free;
    end;
    // 3b. dịch vụ chạy LocalSystem: KHÔNG chạy tệp trong thư mục người dùng ghi được (thay tệp = chạy mã bằng quyền SYSTEM) –
    //     chép tDesKit-cli + ffmpeg (kèm DLL nếu có) vào service\bin (chỉ SYSTEM + Administrators, kế thừa từ icacls ở trên)
    if not CopyServiceBinaries(string(sd) + 'bin', string(ff), Err) then
      Exit;
    ini := TIniFile.Create(string(sd) + 'svc.ini');
    try
      ini.WriteString('service', 'ffmpeg_dir', string(sd) + 'bin');
      ini.WriteString('service', 'exe', string(sd) + 'bin' + PathDelim + ExtractFileName(CliExe));
    finally
      ini.Free;
    end;
    FirewallRules(True);
    // 4. tạo dịch vụ tự chạy, tự khởi động lại khi lỗi
    bin := UnicodeString('"' + string(sd) + 'bin' + PathDelim + ExtractFileName(CliExe) + '" --service');   {noi18n}
    h := CreateServiceW_(sc, SVC_NAME, SVC_DISPLAY, SERVICE_ALL_ACCESS_, SERVICE_WIN32_OWN_PROCESS_, SERVICE_AUTO_START_,
      SERVICE_ERROR_NORMAL_, PWideChar(bin), nil, nil, nil, nil, nil);
    if h = 0 then
    begin
      Err := Format(_('Không tạo được dịch vụ (mã %d).'), [GetLastError]);
      Exit;
    end;
    desc := UnicodeString(_('tDesKit – truy cập không người trực (mật khẩu cố định) kể cả khi màn hình khoá / màn hình đăng nhập.'));
    dsc := PWideChar(desc);
    ChangeServiceConfig2W_(h, 1, @dsc);
    acts[0].AType := 1; acts[0].Delay := 5000;
    acts[1].AType := 1; acts[1].Delay := 10000;
    acts[2].AType := 1; acts[2].Delay := 30000;
    FillChar(fa, SizeOf(fa), 0);
    fa.dwResetPeriod := 86400;
    fa.cActions := 3;
    fa.lpsaActions := @acts[0];
    ChangeServiceConfig2W_(h, 2, @fa);
    if not StartServiceW_(h, 0, nil) then
      Err := Format(_('Đã cài dịch vụ nhưng chưa chạy được (mã %d).'), [GetLastError]);
    CloseServiceHandle_(h);
    Result := Err = '';
    SetEnvironmentVariableW('TDK_DATA', PWideChar(UnicodeString(oldData)));
  finally
    CloseServiceHandle_(sc);
  end;
end;

function SvcUninstall(out Err: string): Boolean;
var
  sc, h: THandle;
  ini: TIniFile;
  prev: Integer;
begin
  Result := False;
  Err := '';
  sc := OpenSCManagerW_(nil, nil, SC_MANAGER_ALL_ACCESS_);
  if sc = 0 then
  begin
    Err := _('Cần quyền quản trị để gỡ dịch vụ.');
    Exit;
  end;
  try
    h := OpenServiceW_(sc, SVC_NAME, SERVICE_ALL_ACCESS_);
    if h <> 0 then
    begin
      StopAndWait(h);
      DeleteService_(h);
      CloseServiceHandle_(h);
    end;
    FirewallRules(False);
    if FileExists(ServiceDataDir + 'svc.ini') then
    begin
      ini := TIniFile.Create(ServiceDataDir + 'svc.ini');
      try
        prev := ini.ReadInteger('service', 'sas_prev', -1);
      finally
        ini.Free;
      end;
      SetSasPolicy(prev);
    end;
    Sleep(500);
    SysUtils.DeleteFile(ServiceDataDir + 'host.key');
    SysUtils.DeleteFile(ServiceDataDir + 'remote.json');
    SysUtils.DeleteFile(ServiceDataDir + 'svc.ini');
    RemoveServiceBinaries(ServiceDataDir + 'bin');
    Result := True;
  finally
    CloseServiceHandle_(sc);
  end;
end;

{ ---------- dịch vụ đang chạy ---------- }

var
  GStatusH: THandle;
  GStatus: TSvcStatus;
  GStopEv: THandle;

procedure Report(State: DWORD);
begin
  GStatus.dwServiceType := SERVICE_WIN32_OWN_PROCESS_;
  GStatus.dwCurrentState := State;
  if State = ST_RUNNING then
    GStatus.dwControlsAccepted := ACCEPT_STOP or ACCEPT_SHUTDOWN or ACCEPT_SESSIONCHANGE
  else
    GStatus.dwControlsAccepted := 0;
  GStatus.dwWin32ExitCode := 0;
  if State in [ST_START_PENDING, ST_STOP_PENDING] then
  begin
    Inc(GStatus.dwCheckPoint);
    GStatus.dwWaitHint := 5000;
  end
  else
  begin
    GStatus.dwCheckPoint := 0;
    GStatus.dwWaitHint := 0;
  end;
  SetServiceStatus_(GStatusH, GStatus);
end;

function SvcCtrl(Ctrl, EvType: DWORD; EvData, Ctx: Pointer): DWORD; stdcall;
begin
  Result := 0;
  case Ctrl of
    CTL_STOP, CTL_SHUTDOWN:
      begin
        Report(ST_STOP_PENDING);
        SetEvent(GStopEv);
      end;
    CTL_INTERROGATE: ;
    CTL_SESSIONCHANGE: ;   // vòng lặp tự thấy phiên console đổi
  else
    Result := 120;   // ERROR_CALL_NOT_IMPLEMENTED
  end;
end;

{ mở tiến trình phụ trong phiên Sid bằng token LocalSystem của dịch vụ, gắn vào Job }
function LaunchAgent(Sid: DWORD; Job: THandle; out PH: THandle): Boolean;
var
  tok, prim: THandle;
  si: TStartupInfoW;
  pi: TProcessInformation;
  cmd, desk: UnicodeString;
begin
  Result := False;
  PH := 0;
  tok := 0;
  prim := 0;
  if not OpenProcessToken_(GetCurrentProcess, $F01FF, tok) then
  begin
    SvcLog('OpenProcessToken ' + IntToStr(GetLastError));   {noi18n}
    Exit;
  end;
  try
    if not DuplicateTokenEx_(tok, $F01FF, nil, 2, 1, prim) then
    begin
      SvcLog('DuplicateTokenEx ' + IntToStr(GetLastError));   {noi18n}
      Exit;
    end;
    if not SetTokenInformation_(prim, 12, @Sid, SizeOf(Sid)) then
    begin
      SvcLog('SetTokenInformation ' + IntToStr(GetLastError));   {noi18n}
      Exit;
    end;
    cmd := UnicodeString('"' + ExpandFileName(ParamStr(0)) + '" --service-agent');   {noi18n}
    UniqueString(cmd);
    desk := 'winsta0\default';   {noi18n}
    FillChar(si, SizeOf(si), 0);
    si.cb := SizeOf(si);
    PPointer(@si.lpDesktop)^ := PWideChar(desk);   // FPC khai báo lpDesktop của TStartupInfoW là PChar
    si.dwFlags := STARTF_USESHOWWINDOW;
    si.wShowWindow := SW_HIDE;
    FillChar(pi, SizeOf(pi), 0);
    if not CreateProcessAsUserW_(prim, nil, PWideChar(cmd), nil, nil, False, CREATE_NO_WINDOW or CREATE_SUSPENDED, nil, nil, si, pi) then
    begin
      SvcLog('CreateProcessAsUser ' + IntToStr(GetLastError));   {noi18n}
      Exit;
    end;
    AssignProcessToJobObject_(Job, pi.hProcess);
    ResumeThread(pi.hThread);
    CloseHandle(pi.hThread);
    PH := pi.hProcess;
    Result := True;
  finally
    if prim <> 0 then CloseHandle(prim);
    if tok <> 0 then CloseHandle(tok);
  end;
end;

function NewJob: THandle;
var
  info: TJobExt;
begin
  Result := CreateJobObjectW_(nil, nil);
  if Result = 0 then
    Exit;
  FillChar(info, SizeOf(info), 0);
  info.Basic.LimitFlags := $2000;   // JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
  SetInformationJobObject_(Result, 9, @info, SizeOf(info));
end;

procedure SvcMain(Argc: DWORD; Argv: Pointer); stdcall;
var
  job, agent: THandle;
  sid, agentSid, code: DWORD;
  lastLaunch: QWord;
begin
  GStatusH := RegisterServiceCtrlHandlerExW_(SVC_NAME, @SvcCtrl, nil);
  if GStatusH = 0 then
    Exit;
  FillChar(GStatus, SizeOf(GStatus), 0);
  Report(ST_START_PENDING);
  GStopEv := CreateEventW(nil, True, False, nil);
  job := NewJob;
  agent := 0;
  agentSid := $FFFFFFFF;
  lastLaunch := 0;
  Report(ST_RUNNING);
  SvcLog('service started');   {noi18n}
  while WaitForSingleObject(GStopEv, 1000) = WAIT_TIMEOUT do
  begin
    sid := WTSGetActiveConsoleSessionId_;
    if sid = $FFFFFFFF then
      Continue;   // đang chuyển phiên
    code := 0;
    if (agent <> 0) and GetExitCodeProcess(agent, code) and (code = STILL_ACTIVE) and (sid = agentSid) then
      Continue;
    if GetTickCount64 - lastLaunch < 3000 then
      Continue;   // tránh mở lại liên tục khi tiến trình phụ lỗi
    // phiên console đổi hoặc tiến trình phụ đã thoát → dừng cả Job (kèm ffmpeg) rồi mở lại trong phiên mới
    if agent <> 0 then
    begin
      TerminateJobObject_(job, 0);
      CloseHandle(agent);
      agent := 0;
      CloseHandle(job);
      job := NewJob;
    end;
    lastLaunch := GetTickCount64;
    if LaunchAgent(sid, job, agent) then
    begin
      agentSid := sid;
      SvcLog('agent started in session ' + IntToStr(sid));   {noi18n}
    end;
  end;
  TerminateJobObject_(job, 0);
  if agent <> 0 then
    CloseHandle(agent);
  CloseHandle(job);
  SvcLog('service stopped');   {noi18n}
  Report(ST_STOPPED);
end;

var
  GTable: array[0..1] of TSvcTableEntry;

function SvcRunDispatcher: Integer;
begin
  GTable[0].Name := SVC_NAME;
  GTable[0].Proc := @SvcMain;
  GTable[1].Name := nil;
  GTable[1].Proc := nil;
  if StartServiceCtrlDispatcherW_(@GTable[0]) then
    Result := 0
  else
  begin
    WriteLn(StdErr, _('--service chỉ dùng cho Trình quản lý dịch vụ Windows. Cài bằng: tDesKit-cli --service-install'));
    Result := 2;
  end;
end;

function RunCliElevated(const Params: string; out Output: string; out Code: Integer): Boolean;
var
  sei: TShellExecuteInfoW;
  exe, par: UnicodeString;
  res, rd: string;
  ec: DWORD;
  sl: TStringList;
  g: TGUID;
  t0: QWord;
begin
  Result := False;
  Output := '';
  Code := -1;
  // tên khó đoán trong thư mục mới tạo: tiến trình khác cùng người dùng không đặt sẵn liên kết để lái chỗ ghi của tiến trình quản trị
  CreateGUID(g);
  rd := IncludeTrailingPathDelimiter(GetTempDir) + 'tdk-svc-' + Copy(GUIDToString(g), 2, 36);   {noi18n}
  if not CreateDir(rd) then
    Exit;
  res := rd + PathDelim + 'result.txt';   {noi18n}
  exe := UnicodeString(CliExe);
  par := UnicodeString(Params + ' --result-file "' + res + '"');   {noi18n}
  FillChar(sei, SizeOf(sei), 0);
  sei.cbSize := SizeOf(sei);
  sei.fMask := SEE_MASK_NOCLOSEPROCESS;
  sei.lpVerb := 'runas';
  sei.lpFile := PWideChar(exe);
  sei.lpParameters := PWideChar(par);
  sei.nShow := SW_HIDE;
  if not ShellExecuteExW(@sei) then
    Exit;
  if sei.hProcess <> 0 then
  begin
    // chờ nhưng vẫn cho giao diện vẽ lại (cài dịch vụ: dừng bản cũ, icacls, netsh… có thể vài chục giây)
    t0 := GetTickCount64;
    while (WaitForSingleObject(sei.hProcess, 100) = WAIT_TIMEOUT) and (GetTickCount64 - t0 < 180000) do
      if Assigned(ElevatedWaitTick) then
        ElevatedWaitTick();
    ec := 1;
    GetExitCodeProcess(sei.hProcess, ec);
    Code := ec;
    CloseHandle(sei.hProcess);
  end;
  if FileExists(res) then
  begin
    sl := TStringList.Create;
    try
      sl.LoadFromFile(res);
      Output := Trim(sl.Text);
    finally
      sl.Free;
    end;
    SysUtils.DeleteFile(res);
  end;
  RemoveDir(rd);
  Result := True;
end;
{$ELSE}
function SvcState: Integer;
begin
  Result := -1;
end;

function SvcInstall(const FromData: string; out Err: string): Boolean;
begin
  Err := _('Chế độ dịch vụ chỉ có trên Windows.');
  Result := False;
end;

function SvcUninstall(out Err: string): Boolean;
begin
  Err := _('Chế độ dịch vụ chỉ có trên Windows.');
  Result := False;
end;

function SvcRunDispatcher: Integer;
begin
  WriteLn(StdErr, _('Chế độ dịch vụ chỉ có trên Windows.'));
  Result := 2;
end;

function RunCliElevated(const Params: string; out Output: string; out Code: Integer): Boolean;
begin
  Output := '';
  Code := -1;
  Result := False;
end;
{$ENDIF}

end.

{ tDesKit – bản dòng lệnh (dùng chung cho tDesKit --… và tDesKit-cli). Không phụ thuộc LCL.
  Remote Desktop: --host (máy được điều khiển, chạy nền), --connect (máy điều khiển – thử / tự động hoá), --discover, --screens.
  Quay màn hình: --record-screen. Kiểm thử: --selftest-crypto. tKit Link: --capabilities, --find-app. }
unit tdk_cli;

{$mode objfpc}{$H+}

interface

function IsCliMode: Boolean;
{ chạy lệnh, trả về mã thoát }
function RunCli: Integer;

implementation

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}{$IFDEF WINDOWS}Windows,{$ENDIF}
  Classes, SysUtils, StrUtils, Math, tdk_brand, tdk_sys, tdk_i18n, tdk_tools, tkit_link, tdk_kitlink, tdk_crypto,
  tdk_x25519, tdk_proto, tdk_capture, tdk_host, tdk_client, tdk_recorder, tdk_input, tdk_winsvc, tdk_winbanner, tdk_xfer, tdk_media, tdk_tvcore, tdk_tvfind, tdk_tvadb, tdk_audio, tdk_wol, tdk_batch, tdk_sync, tkit_browser, tdk_nativehost;

const
  CMDS: array[0..36] of string = ('--browser-status', '--browser-install', '--browser-uninstall', '--sync', '--send-many', '--wake', '--audio-check', '--history', '--version', '--help', '-h', '--capabilities', '--find-app', '--host', '--connect',
    '--discover', '--screens', '--record-screen', '--selftest-crypto', '--install-ffmpeg', '--id', '--new-id',
    '--service', '--service-agent', '--service-install', '--service-uninstall', '--service-status',
    '--tv-check', '--tv-update', '--tv-send', '--tv-get', '--tv-scan', '--tv-install', '--tv-apps', '--tv-app-off', '--tv-app-on', '--tv-selftest');

var
  StopFlag: Boolean = False;

function IsCliMode: Boolean;
var
  a: string;
  i: Integer;
begin
  Result := False;
  if ArgCount < 1 then
    Exit;
  a := Arg(1);
  for i := 0 to High(CMDS) do
    if a = CMDS[i] then
      Exit(True);
end;

function Opt(const Name, Def: string): string;
var
  i: Integer;
begin
  Result := Def;
  for i := 2 to ArgCount - 1 do
    if Arg(i) = Name then
      Exit(Arg(i + 1));
end;

function Flag(const Name: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 2 to ArgCount do
    if Arg(i) = Name then
      Exit(True);
end;

{ tham số vị trí thứ N sau lệnh (bỏ qua --tên giá trị) }
function Pos1(N: Integer): string;
const
  // mọi cờ không kèm giá trị (thiếu ở đây thì "--relay-only 123456789" nuốt mất địa chỉ)
  FLAGS = ' --trust --view-only --json --mic --no-cursor --unattended --preview --dry-run --hwenc --no-audio --no-relay --no-p2p' +
    ' --no-save-pass --relay --relay-only --talk --talk-accept ';
var
  i, k: Integer;
begin
  Result := '';
  k := 0;
  i := 2;
  while i <= ArgCount do
  begin
    if StartsStr('--', Arg(i)) then
    begin
      if Pos(' ' + Arg(i) + ' ', FLAGS) = 0 then
        Inc(i);
    end
    else
    begin
      Inc(k);
      if k = N then
        Exit(Arg(i));
    end;
    Inc(i);
  end;
end;

{$IFDEF UNIX}
procedure OnSignal(Sig: cint); cdecl;
begin
  StopFlag := True;
end;
{$ENDIF}
{$IFDEF WINDOWS}
function OnCtrl(CtrlType: DWORD): BOOL; stdcall;
begin
  StopFlag := True;
  Result := True;
end;
{$ENDIF}

procedure CatchStop;
begin
  {$IFDEF UNIX}
  FpSignal(SIGINT, @OnSignal);
  FpSignal(SIGTERM, @OnSignal);
  {$ENDIF}
  {$IFDEF WINDOWS}
  SetConsoleCtrlHandler(@OnCtrl, True);
  {$ENDIF}
end;

procedure Usage;
begin
  WriteLn(AppName, ' ', AppVersion, ' – ', _('bản dòng lệnh'));
  WriteLn;
  WriteLn(_('Điều khiển từ xa (Remote Desktop):'));
  WriteLn('  --service-install [--fixed-password <mk>] | --service-uninstall | --service-status   (Windows, ' + _('quyền quản trị') + ')');   {noi18n}
  WriteLn('  --host [--port 47590] [--password <mk>] [--name <tên>] [--alias <alias>] [--seconds N] [--present <mã> [--present-screen N] [--tv <IP[:cổng]> --pin <6 số>]] [--chat-reply <chữ>] [--hwenc] [--talk-accept]');   {noi18n}
  WriteLn('      ', _('cho phép điều khiển máy này (chạy đến khi Ctrl+C). Mật khẩu lấy từ --password hoặc biến TDK_PASSWORD;'));
  WriteLn('      ', _('không có thì tạo mật khẩu một lần. Ai có mật khẩu là vào được – chỉ chạy khi bạn chủ động cho phép.'));
  WriteLn('  --connect <IP[:cổng] | ID 9 số | alias> [--password <mk>] [--fp <mã xác minh> | --trust] [--view-only]');   {noi18n}
  WriteLn('            [--seconds N] [--save <tệp.h264>] [--type <chữ>] [--click X,Y] [--key <mã VK>]');   {noi18n}
  WriteLn('            [--talk [--save-voice <tệp.ogg>]] [--save-audio <tệp.ogg>] [--no-audio]');   {noi18n}
  WriteLn('            [--screen <số | all>] [--chat <tin nhắn>]   (' + _('tin nhắn máy kia gửi in dạng "chat …"') + ')');   {noi18n}
  WriteLn('      ', _('kết nối thử tới máy kia (không giao diện): in trạng thái, độ trễ, tốc độ; X,Y là tỉ lệ 0..1 trên màn hình máy kia'));
  WriteLn('      ', _('Mật khẩu cũng lấy được từ biến TDK_PASSWORD – nên dùng: tham số --password hiện trong danh sách tiến trình của máy.'));
  WriteLn('  --discover [--json]          ', _('tìm máy tDesKit đang nhận kết nối trong mạng nội bộ'));
  WriteLn('  --id                         ', _('in ID 9 số của máy này'));
  WriteLn('  --new-id                     ', _('tạo ID mới cho máy này (khi chép thư mục dữ liệu từ máy khác)'));
  WriteLn('  --screens [--json]           ', _('liệt kê màn hình của máy này'));
  WriteLn('  --history [--limit N]        ', _('lịch sử kết nối tới máy này'));
  WriteLn('  --wake <ID | tên | MAC>      ', _('bật máy đã tin bằng Wake-on-LAN (cùng mạng nội bộ)'));   {noi18n}
  WriteLn('  --send-many <ID,… | all> --send <tệp> [--to <thư mục>]   ', _('gửi tệp tới nhiều máy đã tin có mật khẩu cố định'));   {noi18n}
  WriteLn('  --sync <thư mục> --to <thư mục máy kia> [--machines <ID,… | all>] [--dry-run]   ', _('đồng bộ một chiều: chỉ gửi tệp mới / đã đổi, không xoá bên kia'));   {noi18n}
  WriteLn;
  WriteLn(_('Quay màn hình:'));
  WriteLn('  --record-screen <tệp.mp4|.mkv> [--monitor N | --region X,Y,W,H] [--canvas WxH] [--fit fit|fill|stretch]');   {noi18n}
  WriteLn('                  [--fps 30] [--quality 0|1|2] [--seconds N] [--mic] [--no-cursor]');   {noi18n}
  WriteLn;
  WriteLn(_('Màn hình TV (tTVKit):'));
  WriteLn('  --tv-check <hồ sơ.zip>       ', _('kiểm tra hồ sơ và in tóm tắt'));   {noi18n}
  WriteLn('  --tv-send <hồ sơ.zip> --tv <IP[:cổng]> --pin <6 số> [--preview]   --tv-get <hồ sơ.zip> --tv <IP> --pin <6 số>');   {noi18n}
  WriteLn('  --tv-apps <IP>   --tv-app-off | --tv-app-on <IP> <tên gói>');   {noi18n}
  WriteLn('  --tv-scan   --tv-install <IP[:cổng]> [--apk tệp.apk] [--pair-port cổng --code 6 số]');   {noi18n}
  WriteLn('  --tv-update [tệp.apk] --tv <IP[:cổng]> [--pin <6 số>]');   {noi18n}
  WriteLn;
  WriteLn(_('Khác:'));
  WriteLn('  --install-ffmpeg   --selftest-crypto   --capabilities   --find-app <khoá>   --version   --help');   {noi18n}
  WriteLn('  --browser-status   --browser-install [chrome,edge,chromium,brave,cốc cốc,firefox]   --browser-uninstall [ds]');   {noi18n}
  WriteLn('                     ' + _('kết nối extension trình duyệt tKit tinsoftware (không ghi danh sách = mọi trình duyệt có trên máy)'));   {noi18n}
end;

function NeedFFmpeg: Boolean;
var
  err: string;
begin
  Result := FFmpegExe <> '';
  if Result then
    Exit;
  WriteLn(StdErr, _('Chưa có ffmpeg – đang tải…'));
  Result := InstallFFmpeg(nil, err);
  if not Result then
    WriteLn(StdErr, _('Không tải được ffmpeg: '), err);
end;

{ --send-many <ID | tên,… | all> --send <tệp | thư mục> [--send …] [--to <thư mục máy kia>]: gửi cùng tệp tới nhiều máy đã tin có mật khẩu
  cố định đã lưu; in "batch <tên> ok | fail …" cho từng máy; mã thoát 0 khi mọi máy nhận đủ }
function CmdSendMany: Integer;
var
  all: TBatchTargets;
  jobs: array of TBatchJob;
  files, want: TStringList;
  i, j: Integer;
  busy, bad: Boolean;
  k: string;
begin
  Result := 1;
  all := BatchTargets;
  files := TStringList.Create;
  want := TStringList.Create;
  try
    for i := 1 to ArgCount - 1 do
      if Arg(i) = '--send' then
        files.Add(ExpandFileName(Arg(i + 1)));
    if files.Count = 0 then
    begin
      WriteLn(StdErr, _('Thiếu --send <tệp hoặc thư mục>.'));
      Exit;
    end;
    want.CommaText := Arg(2);
    jobs := nil;
    for i := 0 to High(all) do
    begin
      k := '';
      for j := 0 to want.Count - 1 do
        if SameText(want[j], 'all') or SameText(want[j], all[i].Name) or (want[j] = all[i].Fp) or   {noi18n}
          (StringReplace(want[j], ' ', '', [rfReplaceAll]) = all[i].Target) then
          k := want[j];
      if k = '' then
        Continue;
      SetLength(jobs, Length(jobs) + 1);
      jobs[High(jobs)] := TBatchJob.Create(all[i], files, Opt('--to', ''));
    end;
    if Length(jobs) = 0 then
    begin
      WriteLn(StdErr, _('Không có máy nào khớp – chỉ gửi được tới máy đã tin có lưu mật khẩu cố định (kết nối một lần bằng mật khẩu cố định).'));
      Exit;
    end;
    repeat
      Sleep(200);
      busy := False;
      for i := 0 to High(jobs) do
      begin
        jobs[i].Tick;
        if jobs[i].State in [bsConnecting, bsSending] then
          busy := True;
      end;
    until not busy or StopFlag;
    bad := False;
    for i := 0 to High(jobs) do
    begin
      if jobs[i].State = bsDone then
        WriteLn('batch ', jobs[i].Target.Name, ' ok ', jobs[i].FilesOk, ' ', jobs[i].TotalBytes)   {noi18n}
      else
      begin
        WriteLn('batch ', jobs[i].Target.Name, ' fail ', jobs[i].Msg);   {noi18n}
        bad := True;
      end;
      jobs[i].Free;
    end;
    if not bad then
      Result := 0;
  finally
    files.Free;
    want.Free;
  end;
end;

{ --sync <thư mục máy này> --to <thư mục máy kia> --machines <ID | tên,… | all> [--dry-run]: đồng bộ một chiều (chỉ gửi tệp mới / đã đổi,
  không xoá bên kia, bản cũ được thay vào Thùng rác bên kia); in "sync | dry <tên> new= changed= same= conflict= …" }
function CmdSync: Integer;
var
  all: TBatchTargets;
  jobs: array of TSyncJob;
  want: TStringList;
  i, j: Integer;
  busy, bad, hit: Boolean;
  dry: Boolean;
begin
  Result := 1;
  dry := Flag('--dry-run');
  if (Arg(2) = '') or (Opt('--to', '') = '') then
  begin
    WriteLn(StdErr, _('Cách dùng: --sync <thư mục máy này> --to <thư mục máy kia> --machines <ID, tên… hoặc all> [--dry-run]'));
    Exit;
  end;
  all := BatchTargets;
  want := TStringList.Create;
  try
    want.CommaText := Opt('--machines', 'all');   {noi18n}
    jobs := nil;
    for i := 0 to High(all) do
    begin
      hit := False;
      for j := 0 to want.Count - 1 do
        if SameText(want[j], 'all') or SameText(want[j], all[i].Name) or (want[j] = all[i].Fp) or   {noi18n}
          (StringReplace(want[j], ' ', '', [rfReplaceAll]) = all[i].Target) then
          hit := True;
      if not hit then
        Continue;
      SetLength(jobs, Length(jobs) + 1);
      jobs[High(jobs)] := TSyncJob.Create(all[i], ExpandFileName(Arg(2)), Opt('--to', ''), dry);
    end;
    if Length(jobs) = 0 then
    begin
      WriteLn(StdErr, _('Không có máy nào khớp – chỉ gửi được tới máy đã tin có lưu mật khẩu cố định (kết nối một lần bằng mật khẩu cố định).'));
      Exit;
    end;
    repeat
      Sleep(200);
      busy := False;
      for i := 0 to High(jobs) do
      begin
        jobs[i].Tick;
        if not (jobs[i].State in [syDone, syFailed]) then
          busy := True;
      end;
    until not busy or StopFlag;
    bad := False;
    for i := 0 to High(jobs) do
    begin
      if jobs[i].State = syDone then
      begin
        WriteLn(IfThen(dry, 'dry ', 'sync '), jobs[i].Target.Name, ' ', IfThen(jobs[i].Bad = 0, 'ok', 'partial'),   {noi18n}
          ' new=', jobs[i].NewCount, ' changed=', jobs[i].ChangedCount, ' same=', jobs[i].SameCount,   {noi18n}
          ' conflict=', jobs[i].ConflictCount, ' bytes=', jobs[i].SendBytes, ' failed=', jobs[i].Bad);   {noi18n}
        for j := 0 to jobs[i].Conflicts.Count - 1 do
          WriteLn('  conflict ', jobs[i].Conflicts[j]);   {noi18n}
        if jobs[i].Bad > 0 then
        begin
          WriteLn('  ', jobs[i].Msg);
          bad := True;
        end;
      end
      else
      begin
        WriteLn('sync ', jobs[i].Target.Name, ' fail ', jobs[i].Msg);   {noi18n}
        bad := True;
      end;
      jobs[i].Free;
    end;
    if not bad then
      Result := 0;
  finally
    want.Free;
  end;
end;

{ --wake <ID | tên | mã xác minh | MAC>: bật máy đã tin bằng Wake-on-LAN }
function CmdWake: Integer;
var
  spec, nm, err: string;
begin
  Result := 1;
  spec := FindWake(Arg(2), nm);
  if (spec = '') and (NormMac(Arg(2)) <> '') then
    spec := NormMac(Arg(2));
  if spec = '' then
  begin
    WriteLn(StdErr, _('Chưa biết địa chỉ MAC của máy này – cần kết nối thành công tới máy đó ít nhất một lần (cùng mạng nội bộ).'));
    Exit;
  end;
  if not SendWake(spec, err) then
  begin
    WriteLn(StdErr, _('Không gửi được gói bật máy: '), err);
    Exit;
  end;
  WriteLn('wake sent ', IfThen(nm <> '', nm + ' ', ''), spec);   {noi18n}
  Result := 0;
end;

{ lịch sử kết nối tới máy này (mới nhất trước) }
{ extension trình duyệt tKit tinsoftware: --browser-status · --browser-install [chrome,edge,…] · --browser-uninstall [ds] }
function CmdBrowser(const A: string): Integer;
var
  b: TKitBrowser;
  st: TKitBrowserState;
  lst, m, nm: string;
  ok: Boolean;
begin
  Result := 0;
  lst := '';
  if ArgCount >= 2 then
    lst := LowerCase(Arg(2));
  if (lst <> '') and (lst[1] = '-') then
    lst := '';
  // không ghi danh sách: đăng ký mọi trình duyệt có trên máy – không có trình duyệt nào thì báo + mã 1
  if (A = '--browser-install') and (lst = '') then
  begin
    if KitBrowserInstallAll('tdk', BrowserCliExe, m) = 0 then   {noi18n}
      Result := 1;
    WriteLn(Trim(m));
    Exit;
  end;
  for b := Low(TKitBrowser) to High(TKitBrowser) do
  begin
    st := KitBrowserState('tdk', b);   {noi18n}
    if A = '--browser-status' then
    begin
      WriteLn(Format('%-15s %s', [KIT_BROWSER_NAMES[b], IfThen(not st.Present, _('không có'),
        IfThen(st.Registered, _('đã kết nối'), _('chưa kết nối')))]));   {noi18n}
      if st.Registered then
        WriteLn('                ' + st.Detail);   {noi18n}
      Continue;
    end;
    // không ghi danh sách → mọi trình duyệt có trên máy; có danh sách → đúng các trình duyệt đó (kể cả chưa thấy thư mục)
    nm := LowerCase(StringReplace(StringReplace(KIT_BROWSER_NAMES[b], 'Google ', '', []), 'Microsoft ', '', []));   {noi18n}
    if lst = '' then
    begin
      if not st.Present then
        Continue;
    end
    else if Pos(nm, lst) = 0 then
      Continue;
    if A = '--browser-install' then
      ok := KitBrowserInstall('tdk', BrowserCliExe, b, m)   {noi18n}
    else
      ok := KitBrowserUninstall('tdk', b, m);   {noi18n}
    WriteLn(m);
    if not ok then
      Result := 1;
  end;
end;

function CmdHistory: Integer;
var
  h: THistRecs;
  i: Integer;
begin
  h := LoadHistory;
  if Length(h) = 0 then
    WriteLn(_('Chưa có kết nối nào tới máy này.'));
  for i := 0 to Min(High(h), StrToIntDef(Opt('--limit', '50'), 50) - 1) do
    WriteLn(FormatDateTime('yyyy-mm-dd hh:nn', h[i].Start), '  ', Format('%5d s', [Round((h[i].Stop - h[i].Start) * 86400)]), '  ',   {noi18n}
      HistoryResultText(h[i].Result), '  ', h[i].Name, '  ', h[i].Addr);
  Result := 0;
end;

function CmdScreens: Integer;
var
  m: TMonitorList;
  i: Integer;
  why, code: string;
begin
  m := ListMonitors;
  if Length(m) = 0 then
  begin
    CaptureSupported(why);
    WriteLn(StdErr, _('Không đọc được màn hình.'), ' ', why);
    Exit(1);
  end;
  if Flag('--json') then
  begin
    Write('[');
    for i := 0 to High(m) do
    begin
      if i > 0 then
        Write(',');
      Write(Format('{"index":%d,"x":%d,"y":%d,"w":%d,"h":%d,"primary":%s}',
        [i, m[i].X, m[i].Y, m[i].W, m[i].H, BoolToStr(m[i].Primary, 'true', 'false')]));   {noi18n}
    end;
    WriteLn(']');
  end
  else
    for i := 0 to High(m) do
      WriteLn(i, #9, m[i].W, 'x', m[i].H, #9, m[i].X, ',', m[i].Y, #9, IfThen(m[i].Primary, _('chính'), ''), #9, m[i].Name);
  // trạng thái chụp lúc này (Windows: khoá màn hình / UAC / phiên RDP ngắt) – ra stderr để --json vẫn sạch
  if not DesktopReady(why, code) then
    WriteLn(StdErr, 'desktop=', code, #9, why)   {noi18n}
  else if code <> '' then
    WriteLn(StdErr, 'desktop=', code);   {noi18n}
  Result := 0;
end;

{ kết quả cho giao diện gọi bằng quyền quản trị (--result-file <tệp>): dòng đầu "ok" hoặc lỗi }
procedure WriteResult(const S: string);
var
  sl: TStringList;
begin
  if Opt('--result-file', '') = '' then
    Exit;
  sl := TStringList.Create;
  try
    sl.Text := S;
    try
      sl.SaveToFile(Opt('--result-file', ''));
    except
    end;
  finally
    sl.Free;
  end;
end;

function CmdServiceInstall: Integer;
var
  err, from: string;
begin
  from := Opt('--from-data', '');
  if from = '' then
    from := DataDir;
  if Opt('--fixed-password', '') <> '' then
  begin
    if Length(Opt('--fixed-password', '')) < FIXED_PASS_MIN then
    begin
      WriteLn(StdErr, _('Mật khẩu cố định cần ít nhất 10 ký tự.'));
      WriteResult(_('Mật khẩu cố định cần ít nhất 10 ký tự.'));
      Exit(2);
    end;
    {$IFDEF WINDOWS}
    SetEnvironmentVariableW('TDK_DATA', PWideChar(UnicodeString(from)));
    {$ENDIF}
    SaveFixedPassword(Opt('--fixed-password', ''));
  end;
  if SvcInstall(from, err) then
  begin
    WriteLn(_('Đã cài và chạy dịch vụ tDesKit.'));
    WriteResult('ok');
    Result := 0;
  end
  else
  begin
    WriteLn(StdErr, err);
    WriteResult(err);
    Result := 1;
  end;
end;

function CmdServiceUninstall: Integer;
var
  err: string;
begin
  if SvcUninstall(err) then
  begin
    WriteLn(_('Đã gỡ dịch vụ tDesKit.'));
    WriteResult('ok');
    Result := 0;
  end
  else
  begin
    WriteLn(StdErr, err);
    WriteResult(err);
    Result := 1;
  end;
end;

function CmdServiceStatus: Integer;
begin
  case SvcState of
    -1: WriteLn('not-installed');   {noi18n}
    0: WriteLn('stopped');          {noi18n}
    1: WriteLn('running');          {noi18n}
  else
    WriteLn('pending');             {noi18n}
  end;
  Result := 0;
end;

{ tiến trình phụ của dịch vụ: máy chủ tDK1 chỉ nhận mật khẩu cố định, chụp / điều khiển trên desktop đang hiện, dải báo Win32 }
function CmdServiceAgent: Integer;
var
  srv: THostServer;
  o: THostOpts;
  err, s, names: string;
  b: TWinBanner;
  a: TSessionInfos;
  i: Integer;
  started: Boolean;
  tRetry: QWord;
begin
  Result := 0;
  SvcAgentPrepare;
  SvcLog('agent start');   {noi18n}
  o := LoadHostOpts;
  o.AutoAccept := False;
  o.Unattended := True;
  o.Listen := True;
  srv := THostServer.Create;
  b := TWinBanner.Create(_('Ngắt'));
  try
    started := False;
    tRetry := 0;
    while True do
    begin
      // cổng đang bận (bản giao diện của người dùng đang nhận kết nối) → thử lại sau
      if not started and (GetTickCount64 - tRetry >= 5000) then
      begin
        tRetry := GetTickCount64;
        started := srv.Start(o, err);
        if started then
        begin
          srv.SetSessionPassword('');
          SvcLog('agent listening, ID ' + FormatId(DeviceId(srv.Identity.Pk)));   {noi18n}
        end
        else
          SvcLog('agent: ' + err);   {noi18n}
      end;
      while srv.PopLog(s) do
        SvcLog(s);
      names := '';
      a := srv.Sessions;
      for i := 0 to High(a) do
        if a[i].State = ssActive then
          names := names + IfThen(names <> '', ', ', '') + a[i].Name + ' (' + a[i].Addr + ')';
      if names <> '' then
        b.SetText(Format(_('%s đang điều khiển máy này – tDesKit (dịch vụ)'), [names]))
      else
        b.SetText('');
      if b.TakeKick then
        srv.KickAll;
      Sleep(300);
    end;
  finally
    b.Free;
    srv.Free;
  end;
end;

function CmdHost: Integer;
var
  srv: THostServer;
  tv: TTvLink;
  o: THostOpts;
  err, pass, s, why: string;
  genPass: Boolean;
  t0: QWord;
  secs: Integer;
  a: TStringArray;
  i, rs, nChat: Integer;
  cm: TChatMsg;
begin
  if not CaptureSupported(why) then
  begin
    WriteLn(StdErr, why);
    Exit(1);
  end;
  if not NeedFFmpeg then
    Exit(1);
  if not InputSupported(why) then
    WriteLn(StdErr, _('Chỉ xem được, chưa điều khiển được: '), why);
  o := LoadHostOpts;
  o.Port := StrToIntDef(Opt('--port', IntToStr(o.Port)), TDK_PORT);
  o.Name := Opt('--name', o.Name);
  if Opt('--alias', '') <> '' then
  begin
    o.Alias := NormAlias(Opt('--alias', ''));
    if o.Alias = '' then
    begin
      WriteLn(StdErr, _('Alias chỉ gồm a-z, 0-9, dấu gạch ngang, 3–32 ký tự, có ít nhất một chữ cái.'));
      Exit(2);
    end;
    SaveHostOpts(o);
  end;
  if IdentityMoved then
    WriteLn(StdErr, _('Thư mục dữ liệu này được chép từ máy khác – hai máy đang trùng ID. Chạy --new-id để tạo ID mới cho máy này.'));
  o.AllowControl := not Flag('--view-only');
  o.AutoAccept := True;   // chủ máy tự chạy --host với mật khẩu – không có ai để bấm Chấp nhận
  o.HwEnc := Flag('--hwenc');   // thử mã hóa bằng card đồ hoạ (không có thì x264)
  o.TalkAuto := Flag('--talk-accept');   // chủ máy chạy CLI và chủ động cho đàm thoại (không có ai bấm Nghe máy)
  if Flag('--relay') then
    o.Relay := True;   // cho phép kết nối qua Internet bằng ID (máy chủ chuyển tiếp)
  // --fixed-password: đặt mật khẩu cố định (truy cập không người trực, lưu khoá PBKDF2 mã hóa) – như tích trong tRemote
  if Opt('--fixed-password', '') <> '' then
  begin
    if Length(Opt('--fixed-password', '')) < FIXED_PASS_MIN then
    begin
      WriteLn(StdErr, _('Mật khẩu cố định cần ít nhất 10 ký tự.'));
      Exit(2);
    end;
    SaveFixedPassword(Opt('--fixed-password', ''));
    o.Unattended := True;
    SaveHostOpts(o);
  end;
  pass := Opt('--password', GetEnvironmentVariable('TDK_PASSWORD'));
  genPass := pass = '';
  if genPass then
    pass := NewSessionPassword;
  srv := THostServer.Create;
  try
    if not srv.Start(o, err) then
    begin
      WriteLn(StdErr, err);
      Exit(1);
    end;
    srv.SetSessionPassword(pass);
    // --present <mã tham gia>: trình chiếu cho nhiều người xem (chỉ xem, một bộ mã hoá dùng chung)
    if Opt('--present', '') <> '' then
      if not srv.StartPresent(Opt('--present', ''), StrToIntDef(Opt('--present-screen', '0'), 0), StrToIntDef(Opt('--quality', '1'), 1), err, Opt('--tv', '') <> '') then
      begin
        WriteLn(StdErr, err);
        Exit(1);
      end
      else
      begin
        WriteLn(_('Đang trình chiếu – người xem vào bằng ID / địa chỉ + mã tham gia.'));
        // --tv <IP>: bảo TV (app tDesKit trên Android TV) vào xem luôn
        if Opt('--tv', '') <> '' then
        begin
          tv := TTvLink.Create;
          try
            if tv.SetTarget(Opt('--tv', ''), Opt('--pin', ''), err) and
              tv.CastShare(Opt('--tv-back', ''), o.Port, Opt('--present', ''), Fingerprint(srv.Identity.Pk), err) then
              WriteLn(_('TV đang chiếu màn hình này.'))
            else
              WriteLn(StdErr, err);
          finally
            tv.Free;
          end;
          Flush(Output);
        end;
      end;
    WriteLn(_('Máy này đang nhận kết nối tDesKit.'));
    WriteLn('  ', _('ID máy'), ':         ', FormatId(DeviceId(srv.Identity.Pk)));
    WriteLn('  ', _('Tên máy'), ':        ', o.Name);
    if o.Alias <> '' then
      WriteLn('  ', _('Alias'), ':          ', o.Alias);
    a := LocalAddresses;
    s := '';
    for i := 0 to High(a) do
      s := s + IfThen(s <> '', ', ', '') + a[i];
    WriteLn('  ', _('Địa chỉ'), ':        ', IfThen(s <> '', s, '?'), '  (', _('cổng'), ' ', o.Port, ')');
    WriteLn('  ', _('Mã xác minh'), ':    ', Fingerprint(srv.Identity.Pk));
    // chỉ in mật khẩu một lần vừa tạo – mật khẩu chủ máy tự đặt (--password / TDK_PASSWORD) không in ra nhật ký
    if genPass then
      WriteLn('  ', _('Mật khẩu'), ':       ', pass);
    WriteLn(_('Ctrl+C để dừng.'));
    Flush(Output);   // chạy nền / ghi ra tệp: in ngay, không đợi đầy bộ đệm
    CatchStop;
    secs := StrToIntDef(Opt('--seconds', '0'), 0);
    t0 := GetTickCount64;
    rs := -1;
    nChat := 0;
    while not StopFlag do
    begin
      while srv.PopLog(s) do
      begin
        WriteLn(s);
        Flush(Output);
      end;
      // chat: in tin máy điều khiển gửi; --chat-reply <chữ> trả lời tự động (kiểm thử)
      while nChat < srv.ChatCount do
      begin
        cm := srv.ChatGet(nChat);
        Inc(nChat);
        if cm.Mine or (cm.SessId = 0) then
          Continue;
        WriteLn('chat ', cm.Who, ': ', cm.Text);   {noi18n}
        Flush(Output);
        if Opt('--chat-reply', '') <> '' then
          srv.SendChat(cm.SessId, Opt('--chat-reply', ''));
      end;
      // trạng thái kết nối qua Internet (in khi đổi – CI chờ "relay online")
      i := srv.RelayState(s);
      if i <> rs then
      begin
        rs := i;
        if i > 0 then
        begin
          WriteLn('relay ', IfThen(i = 2, 'online', IfThen(i = 1, 'connecting', 'error ' + s)));   {noi18n}
          Flush(Output);
        end;
      end;
      if (secs > 0) and (GetTickCount64 - t0 >= QWord(secs) * 1000) then
        Break;
      Sleep(200);
    end;
    srv.Stop;
    while srv.PopLog(s) do
      WriteLn(s);
  finally
    srv.Free;
  end;
  Result := 0;
end;

function StateName(S: TClientState): string;
begin
  case S of
    csConnecting: Result := 'connecting';   {noi18n}
    csVerify: Result := 'verify';   {noi18n}
    csAuth: Result := 'auth';   {noi18n}
    csWaiting: Result := 'waiting';   {noi18n}
    csActive: Result := 'active';   {noi18n}
  else
    Result := 'closed';   {noi18n}
  end;
end;

function CmdConnect: Integer;
var
  c: TRemoteClient;
  host, he, savedFp: string;
  port, secs, cx, cy: Integer;
  last: TClientState;
  t0, tAct: QWord;
  gotVideo, acted: Boolean;
  buf: TBytes;
  seq, w, h: Integer;
  frames: Integer;
  p: TStringArray;
  files: TStringList;
  xferWait, xferDone, pending: Boolean;
  xferWant: Integer;
  quiet: QWord;
  i: Integer;
  xs: TXferItems;
  js: string;
begin
  xferWait := False;
  xferDone := False;
  xferWant := 0;
  quiet := 0;
  if Pos1(1) = '' then
  begin
    WriteLn(StdErr, _('Thiếu địa chỉ máy sau --connect.'));
    Exit(2);
  end;
  SplitHostPort(Pos1(1), host, port);
  if Opt('--port', '') <> '' then
    port := StrToIntDef(Opt('--port', ''), port);
  c := TRemoteClient.Create;
  try
    c.Host := host;
    c.Port := port;
    c.Password := Opt('--password', GetEnvironmentVariable('TDK_PASSWORD'));
    // không nhập mật khẩu: dùng mật khẩu cố định đã lưu (mã hóa) của máy đã tin khớp địa chỉ / ID / tên
    savedFp := '';
    if c.Password = '' then
    begin
      c.Password := SavedPasswordFor(Pos1(1), savedFp);
      if c.Password <> '' then
        WriteLn(_('Dùng mật khẩu đã lưu cho máy này.'));
    end;
    c.RememberPass := not Flag('--no-save-pass');
    c.ViewOnly := Flag('--view-only');
    c.TrustNew := Flag('--trust');
    c.NoRelay := Flag('--no-relay');
    c.RelayOnly := Flag('--relay-only');
    c.NoP2P := Flag('--no-p2p');
    c.ExpectFp := Opt('--fp', savedFp);   // mật khẩu đã lưu chỉ gửi cho đúng máy đã lưu
    c.SaveFile := Opt('--save', '');
    c.MaxW := StrToIntDef(Opt('--maxw', '1920'), 1920);
    c.Quality := StrToIntDef(Opt('--quality', '1'), 1);
    // tiếng máy kia: dòng lệnh không phát; --save-audio <tệp.ogg> ghi luồng Opus nhận được; --no-audio tắt hẳn
    c.NoAudioPlay := True;
    c.AudioSaveFile := Opt('--save-audio', '');
    c.SetAudioOn((c.AudioSaveFile <> '') and not Flag('--no-audio'));
    // --talk: xin đàm thoại (micro máy này ↔ máy kia); --save-voice <tệp.ogg> ghi giọng máy kia
    c.VoiceSaveFile := Opt('--save-voice', '');
    c.NoDecode := FFmpegExe = '';
    c.Go;
    secs := StrToIntDef(Opt('--seconds', '10'), 10);
    CatchStop;
    last := csClosed;
    t0 := GetTickCount64;
    tAct := 0;
    gotVideo := False;
    acted := False;
    seq := 0;
    frames := 0;
    while not StopFlag do
    begin
      if c.State <> last then
      begin
        last := c.State;
        WriteLn('state ', StateName(last), IfThen(c.HostFp <> '', '  id=' + c.HostId + '  fp=' + c.HostFp, ''), IfThen(c.ViaP2P, '  via=p2p', IfThen(c.ViaRelay, '  via=relay', '')));   {noi18n}
        if last = csVerify then
        begin
          WriteLn(StdErr, _('Máy mới – ID '), FormatId(c.HostId), ' · ', _('mã xác minh: '), c.HostFp);
          WriteLn(StdErr, _('So với mã hiện trên máy kia rồi chạy lại với --fp <mã> (hoặc --trust).'));
          c.AnswerTrust(False);
        end;
        if last = csActive then
        begin
          tAct := GetTickCount64;
          WriteLn('caps audio=', BoolToStr(c.CanAudio, 'yes', 'no'), ' chat=', BoolToStr(c.HasCap('chat'), 'yes', 'no'));   {noi18n}
        end;
      end;
      if last = csClosed then
        Break;
      if last = csActive then
      begin
        if c.Grab(buf, seq, w, h) then
        begin
          Inc(frames);
          if not gotVideo then
            WriteLn('video ', w, 'x', h);   {noi18n}
          gotVideo := True;
        end;
        if (c.NoDecode or (c.SaveFile <> '')) and (c.Kbps > 0) then
          gotVideo := True;
        he := c.HostErr;
        if he <> '' then
          WriteLn(StdErr, he);
        // thao tác thử sau 1,5 giây
        if not acted and (GetTickCount64 - tAct > 1500) then
        begin
          acted := True;
          // --screen <số | all>: xem màn hình khác / tất cả màn hình
          if Opt('--screen', '') = 'all' then   {noi18n}
          begin
            if c.CanAllScreens then
              c.SetScreen(Length(c.Screens))
            else
              WriteLn(StdErr, _('Máy kia chỉ có một màn hình hoặc chưa hỗ trợ xem tất cả.'));
          end
          else if Opt('--screen', '') <> '' then
            c.SetScreen(StrToIntDef(Opt('--screen', ''), 0));
          if Opt('--screen', '') <> '' then
            Sleep(300);   // máy kia đổi màn hình trước khi nhận thao tác
          if Opt('--click', '') <> '' then
          begin
            p := Opt('--click', '').Split([',']);
            if Length(p) = 2 then
            begin
              cx := Round(EnsureRange(StrToFloatDef(p[0], 0.5, DotFmt), 0, 1) * 65535);
              cy := Round(EnsureRange(StrToFloatDef(p[1], 0.5, DotFmt), 0, 1) * 65535);
              c.SendMove(cx, cy);
              Sleep(50);
              c.SendButton(1, True, cx, cy);
              c.SendButton(1, False, cx, cy);
            end;
          end;
          if Opt('--type', '') <> '' then
            c.SendText(Opt('--type', ''));
          if Opt('--key', '') <> '' then
          begin
            c.SendKey(StrToIntDef(Opt('--key', ''), 0), True);
            c.SendKey(StrToIntDef(Opt('--key', ''), 0), False);
          end;
          // truyền tệp: --send <tệp> (nhiều lần được) · --get <đường dẫn trên máy kia> · --ls <thư mục trên máy kia>
          files := TStringList.Create;
          try
            for i := 1 to ArgCount - 1 do
              if Arg(i) = '--send' then
                files.Add(Arg(i + 1));
            if files.Count > 0 then
            begin
              if not c.HasCap('file') then
                WriteLn(StdErr, _('Máy kia chưa hỗ trợ truyền tệp (bản tDesKit cũ).'));
              c.SendItems(files, Opt('--to', ''));   // tệp hoặc thư mục; --to = thư mục đích bên máy kia
              xferWant := xferWant + files.Count;
              xferWait := True;
            end;
          finally
            files.Free;
          end;
          if Opt('--get', '') <> '' then
          begin
            files := TStringList.Create;
            try
              files.Add(Opt('--get', ''));
              c.RequestItems(files, Opt('--into', ''));   // --into = thư mục máy này (mặc định Tải về\tDesKit)
            finally
              files.Free;
            end;
            Inc(xferWant);
            xferWait := True;
          end;
          // thao tác trên máy kia (khả năng "fops"): --mkdir <thư mục cha> --name <tên> · --rename <đường dẫn> --name <tên> (không có xoá từ xa)
          if Opt('--mkdir', '') <> '' then
            c.FileOp('mkdir', Opt('--mkdir', ''), Opt('--name', ''));   {noi18n}
          if Opt('--rename', '') <> '' then
            c.FileOp('ren', Opt('--rename', ''), Opt('--name', ''));   {noi18n}
          if Opt('--ls', '') <> '' then
            c.RequestList(Opt('--ls', ''));
          if Flag('--talk') then
            c.SetTalk(True);
          // --chat <tin nhắn>: gửi một tin cho người dùng máy kia
          if Opt('--chat', '') <> '' then
            if not c.SendChat(Opt('--chat', '')) then
              WriteLn(StdErr, _('Máy kia chưa hỗ trợ chat (bản tDesKit cũ).'));
        end;
        while c.PopChat(js) do
          WriteLn('chat ', js);   {noi18n}
        if c.PopTalkMsg(js) then
          WriteLn('talk ', js);   {noi18n}
        while c.PopOp(js) do
          WriteLn('op ', js);   {noi18n}
        if c.PopList(js) then
          WriteLn('ls ', js);   {noi18n}
        // chờ truyền tệp xong (tối đa thời gian --seconds tính từ lúc vào phiên + 120 giây)
        if xferWait then
        begin
          xs := c.Transfers;
          pending := Length(xs) < xferWant;   // lượt lấy về chỉ có khi máy kia bắt đầu gửi
          for i := 0 to High(xs) do
            if xs[i].State = 0 then
              pending := True;
          // lấy cả thư mục: các tệp tới lần lượt – coi là xong khi không còn lượt nào chạy trong 1,5 giây
          if pending then
            quiet := 0
          else if quiet = 0 then
          begin
            quiet := GetTickCount64;
            pending := True;
          end
          else if GetTickCount64 - quiet < 1500 then
            pending := True;
          if not pending then
          begin
            for i := 0 to High(xs) do
              WriteLn(IfThen(xs[i].Upload, 'sent ', 'received '), IfThen(xs[i].State = 1, 'ok ', 'fail '), xs[i].Name, ' ',   {noi18n}
                xs[i].Size, ' ', xs[i].Path, ' ', xs[i].Err);
            xferWait := False;
            xferDone := True;
          end;
        end;
        if (GetTickCount64 - tAct >= QWord(secs) * 1000) and (not xferWait or (GetTickCount64 - tAct >= QWord(secs + 120) * 1000)) then
          Break;
      end;
      if (last <> csActive) and (GetTickCount64 - t0 > 90000) then
        Break;
      Sleep(20);
    end;
    if last = csActive then
      WriteLn(Format('stats rtt=%dms kbps=%d fps=%d frames=%d control=%s capture=%s',
        [c.RttMs, c.Kbps, c.FpsNow, frames, BoolToStr(c.CanControl, 'yes', 'no'), c.Encoder]));   {noi18n}
    c.Disconnect;
    c.WaitFor;
    if (last <> csActive) and (c.ErrText <> '') then
      WriteLn(StdErr, c.ErrText);
    if (tAct > 0) and gotVideo then
      Result := 0
    else
      Result := 1;
  finally
    c.Free;
  end;
end;

function CmdDiscover: Integer;
var
  a: TFoundHosts;
  i: Integer;
begin
  a := DiscoverHosts(StrToIntDef(Opt('--ms', '1500'), 1500));
  if Flag('--json') then
  begin
    Write('[');
    for i := 0 to High(a) do
    begin
      if i > 0 then
        Write(',');
      Write(Format('{"addr":"%s","port":%d,"id":"%s","alias":"%s","name":"%s","fp":"%s","os":"%s","ver":"%s"}',
        [a[i].Addr, a[i].Port, a[i].Id, a[i].Alias, StringReplace(a[i].Name, '"', '''', [rfReplaceAll]), a[i].Fp, a[i].OS, a[i].Ver]));   {noi18n}
    end;
    WriteLn(']');
  end
  else
  begin
    for i := 0 to High(a) do
      WriteLn(FormatId(a[i].Id), #9, a[i].Addr, ':', a[i].Port, #9, IfThen(a[i].Alias <> '', a[i].Alias, '-'), #9, a[i].Name, #9,
        a[i].Fp, #9, a[i].OS, ' ', a[i].Ver);
    if Length(a) = 0 then
      WriteLn(StdErr, _('Không thấy máy tDesKit nào đang nhận kết nối.'));
  end;
  Result := IfThen(Length(a) > 0, 0, 1);
end;

function CmdId: Integer;
var
  id: THostIdentity;
  e: string;
begin
  if not LoadOrCreateIdentity(id, e) then
  begin
    WriteLn(StdErr, e);
    Exit(1);
  end;
  WriteLn(FormatId(DeviceId(id.Pk)), #9, Fingerprint(id.Pk));
  if IdentityMoved then
    WriteLn(StdErr, _('Thư mục dữ liệu này được chép từ máy khác – chạy --new-id để tạo ID mới cho máy này.'));
  Result := 0;
end;

function CmdNewId: Integer;
var
  e: string;
begin
  if not RegenerateIdentity(e) then
  begin
    WriteLn(StdErr, e);
    Exit(1);
  end;
  ClearFixedPassword;   // khoá lưu mật khẩu cố định gắn với khoá máy cũ
  Result := CmdId;
end;

function CmdRecordScreen: Integer;
var
  o: TRecordOpts;
  m: TMonitorList;
  idx, secs, w, h: Integer;
  r: TStringArray;
  rec: TScreenRecorder;
  why, f: string;
begin
  o := Default(TRecordOpts);
  o.OutFile := Pos1(1);
  if o.OutFile = '' then
    o.OutFile := DefaultRecordFile(DefaultOutputDir, '.mp4');
  o.OutFile := ExpandFileName(o.OutFile);
  if not CaptureSupported(why) then
  begin
    WriteLn(StdErr, why);
    Exit(1);
  end;
  if not NeedFFmpeg then
    Exit(1);
  if Opt('--region', '') <> '' then
  begin
    r := Opt('--region', '').Split([',']);
    if Length(r) <> 4 then
    begin
      WriteLn(StdErr, _('--region cần dạng X,Y,W,H'));
      Exit(2);
    end;
    o.Region := CapRect(StrToIntDef(r[0], 0), StrToIntDef(r[1], 0), StrToIntDef(r[2], 0), StrToIntDef(r[3], 0));
  end
  else
  begin
    m := ListMonitors;
    idx := StrToIntDef(Opt('--monitor', '0'), 0);
    if (idx < 0) or (idx > High(m)) then
    begin
      WriteLn(StdErr, _('Không có màn hình này – xem --screens.'));
      Exit(2);
    end;
    o.Region := MonitorRect(m[idx]);
  end;
  if (o.Region.W < 16) or (o.Region.H < 16) then
  begin
    WriteLn(StdErr, _('Vùng quay quá nhỏ.'));
    Exit(2);
  end;
  if (Opt('--canvas', '') <> '') and ParseSize(Opt('--canvas', ''), w, h) then
  begin
    o.CanvasW := w;
    o.CanvasH := h;
  end;
  f := LowerCase(Opt('--fit', 'fit'));
  if f = 'fill' then
    o.Fit := rfFill
  else if f = 'stretch' then
    o.Fit := rfStretch
  else
    o.Fit := rfFit;
  o.Fps := StrToIntDef(Opt('--fps', '30'), 30);
  o.Quality := StrToIntDef(Opt('--quality', '1'), 1);
  o.Cursor := not Flag('--no-cursor');
  o.Mic := Flag('--mic');
  secs := StrToIntDef(Opt('--seconds', '0'), 0);
  WriteLn(_('Đang quay'), ' ', o.Region.W, 'x', o.Region.H, ' @ ', o.Region.X, ',', o.Region.Y, ' → ', o.OutFile);
  if secs = 0 then
    WriteLn(_('Ctrl+C để dừng.'));
  CatchStop;
  rec := TScreenRecorder.Create(o);
  try
    while rec.IsRecording and not StopFlag do
    begin
      if (secs > 0) and (rec.ElapsedSec >= secs) then
        Break;
      Sleep(100);
    end;
    rec.StopRec;
    rec.WaitFor;
    if rec.Ok and rec.Early then
    begin
      // ffmpeg dừng giữa chừng (hết chỗ đĩa, đổi màn hình…) – tệp có phần đầu nhưng không đủ
      WriteLn(_('Đã lưu'), ': ', o.OutFile, ' (', HumanBytes(FileSizeOf(o.OutFile)), ')');
      WriteLn(StdErr, rec.Err);
      Result := 3;
    end
    else if rec.Ok then
    begin
      WriteLn(_('Đã lưu'), ': ', o.OutFile, ' (', HumanBytes(FileSizeOf(o.OutFile)), ')');
      Result := 0;
    end
    else
    begin
      WriteLn(StdErr, rec.Err);
      Result := 1;
    end;
  finally
    rec.Free;
  end;
end;

{ --tv-update [tệp.apk] --tv <IP> [--pin]: cập nhật app tDesKit trên TV; không có tệp thì tải bản phát hành mới nhất }
function CmdTvUpdate: Integer;
var
  L: TTvLink;
  apk, cur, ver, d, err: string;
  ask, ok: Boolean;
begin
  Result := 1;
  apk := Pos1(1);
  d := TempName('');
  ForceDirectories(d);
  L := TTvLink.Create;
  try
    ok := L.SetTarget(Opt('--tv', ''), Opt('--pin', ''), err) and L.AppVersionOnTv(cur, err);
    if ok and (apk = '') then
    begin
      ok := FetchTvApp(cur, d, ver, apk, err);
      if ok and (apk = '') then
      begin
        WriteLn(Format(_('App trên TV đã là bản mới nhất (%s).'), [cur]));
        Exit(0);
      end;
    end;
    if ok then
      ok := L.PushApp(apk, ver, ask, err);
    if not ok then
    begin
      WriteLn(StdErr, err);
      Exit;
    end;
    WriteLn(TvUpdateResult(cur, ver, ask));
    Result := 0;
  finally
    L.Free;
    TvRemoveDir(d);
  end;
end;

{ dò TV trong mạng }
function CmdTvScan: Integer;
var
  f: TTvFound;
  t: TTvInstall;
begin
  t := TTvInstall.Create;
  try
    for f in t.Find(False) do
      WriteLn(Format('%s'#9'%s'#9'adb=%d'#9'app=%s'#9'id=%s', [f.Ip, f.Name, f.AdbPort, f.AppVer, f.Id]));   {noi18n}
    t.Close;
  finally
    t.Free;
  end;
  Result := 0;
end;

type
  TInstThread = class(TThread)
  protected
    procedure Execute; override;
  public
    T: TTvInstall;
  end;

procedure TInstThread.Execute;
begin
  T.Run;
end;

function CmdTvInstall: Integer;
const
  N: array[TTvStep] of string = ('tool', 'apk', 'connect', 'install', 'grant', 'pair', 'done');
var
  t: TTvInstall;
  h: TInstThread;
  a: string;
  p: Integer;
  st: TTvStep;
  wt: TTvWait;
begin
  a := Pos1(1);
  p := Pos(':', a + ':');
  t := TTvInstall.Create;
  h := TInstThread.Create(True);
  try
    t.Ip := Copy(a, 1, p - 1);
    t.Port := StrToIntDef(Copy(a, p + 1, 9), 5555);
    t.ApkFile := Opt('--apk', '');
    t.PairPort := StrToIntDef(Opt('--pair-port', ''), 0);
    t.PairCode := Opt('--code', '');
    h.T := t;
    WriteLn(N[tsTool]);
    Flush(Output);
    st := tsTool;
    wt := twNone;
    h.Start;
    while not h.Finished do
    begin
      if t.Step <> st then
      begin
        st := t.Step;
        WriteLn(N[st]);
        Flush(Output);
      end;
      if t.Wait <> wt then
      begin
        wt := t.Wait;
        if wt = twAllow then
        begin
          WriteLn(_('Trên TV: tích "Luôn cho phép" rồi chọn Cho phép.'));
          Flush(Output);
        end;
      end;
      Sleep(100);
    end;
    h.WaitFor;
    t.Close;
    if t.Err <> '' then
    begin
      WriteLn(StdErr, t.Err);
      Exit(1);
    end;
    WriteLn(Format('model=%s app=%s paired=%s skipped=%s', [t.Model, t.AppVer, BoolToStr(t.Paired, 'yes', 'no'), t.Skipped]));   {noi18n}
    Result := 0;
  finally
    h.Free;
    t.Free;
  end;
end;

{ app trên TV: liệt kê, tắt, bật lại }
function CmdTvApps(const Cmd: string): Integer;
var
  t: TTvApps;
  a: TTvApp;
  ip: string;
  p: Integer;
begin
  Result := 1;
  ip := Pos1(1);
  p := Pos(':', ip + ':');
  t := TTvApps.Create;
  try
    t.Ip := Copy(ip, 1, p - 1);
    t.Port := StrToIntDef(Copy(ip, p + 1, 9), 0);
    t.Load;
    if (t.Err = '') and (Cmd <> '--tv-apps') then
    begin
      t.Pick := Pos1(2);
      t.PickOff := Cmd = '--tv-app-off';
      for a in t.List do
        if (a.Id = t.Pick) and a.Lock then
          t.Err := _('TV cần app này nên không cho tắt.');
      if t.Err = '' then
        t.Change;
    end;
    t.Close;
    if t.Err <> '' then
    begin
      WriteLn(StdErr, t.Err);
      Exit;
    end;
    for a in t.List do
      WriteLn(IfThen(a.Lock, 'lock', IfThen(a.Off, 'off', 'on')), #9, IfThen(a.Sys, 'sys', 'own'), #9, a.Id, #9, a.Name);
    Result := 0;
  finally
    t.Free;
  end;
end;

{ hồ sơ tTVKit: --tv-check | --tv-send | --tv-get }
function CmdTv(const Cmd: string): Integer;
var
  p: TTvProfile;
  L: TTvLink;
  fn, d, err: string;
  ok: Boolean;
begin
  Result := 1;
  fn := Pos1(1);
  if (fn = '') or ((Cmd <> '--tv-get') and not FileExists(fn)) then
  begin
    WriteLn(StdErr, _('Không thấy file hồ sơ.'));
    Exit(2);
  end;
  d := TempName('');
  p := TTvProfile.Create(d);
  L := TTvLink.Create;
  try
    ok := True;
    err := '';
    if Cmd <> '--tv-get' then
      ok := p.LoadZip(fn, err);
    if ok and (Cmd <> '--tv-check') then
      ok := L.SetTarget(Opt('--tv', ''), Opt('--pin', ''), err);
    // gửi bản đã chuẩn hoá, không gửi nguyên file của người dùng
    if ok and (Cmd = '--tv-send') then
      ok := p.SaveZip(IncludeTrailingPathDelimiter(d) + 'gui.zip', err) and
        L.Send(IncludeTrailingPathDelimiter(d) + 'gui.zip', err) and (not Flag('--preview') or L.ShowPreview(err));
    if ok and (Cmd = '--tv-get') then
    begin
      ok := L.Fetch(IncludeTrailingPathDelimiter(d) + 'nhan.zip', err) and
        p.LoadZip(IncludeTrailingPathDelimiter(d) + 'nhan.zip', err) and p.SaveZip(fn, err);
    end;
    if ok then
    begin
      WriteLn(Format('company=%s layout=%s bg=%s logo=%s media=%d notices=%d qr=%s songs=%d occasion=%s', [p.Str('company'), p.Str('layout'),   {noi18n}
        p.Str('bgMode'), BoolToStr(p.HasLogo, 'yes', 'no'), Length(p.MediaFiles), p.NoticeCount, p.Str('qr'), Length(p.Songs), p.Str('occasion')]));   {noi18n}
      Result := 0;
    end
    else
      WriteLn(StdErr, err);
  finally
    L.Free;
    p.Free;
    TvRemoveDir(d);
  end;
end;

function RunCli: Integer;
var
  a, e1, e2: string;
  err: string;
begin
  I18nInit('auto');
  KitLinkInit;   // ghi danh tDesKit (bản dòng lệnh cũng ghi – skill tkit-link mục 3)
  EnableDpiAwareness;
  Result := 0;
  a := '';
  if ArgCount >= 1 then
    a := Arg(1);
  if a = '--version' then
    WriteLn(AppName, ' ', AppVersion)
  else if a = '--capabilities' then
    WriteLn(KitCapabilitiesJson('tdk', AppVersion, TDK_CAPS))   {noi18n}
  else if a = '--find-app' then
  begin
    if ArgCount < 2 then
    begin
      WriteLn(StdErr, _('Thiếu khoá app sau --find-app.'));
      Exit(2);
    end;
    WriteLn(KitFindAppText(Arg(2), Result));
  end
  else if (a = '--help') or (a = '-h') or (a = '') then
    Usage
  else if a = '--host' then Result := CmdHost
  else if a = '--service' then Result := SvcRunDispatcher
  else if a = '--service-agent' then Result := CmdServiceAgent
  else if a = '--service-install' then Result := CmdServiceInstall
  else if a = '--service-uninstall' then Result := CmdServiceUninstall
  else if a = '--service-status' then Result := CmdServiceStatus
  else if a = '--connect' then Result := CmdConnect
  else if a = '--discover' then Result := CmdDiscover
  else if a = '--id' then Result := CmdId
  else if a = '--new-id' then Result := CmdNewId
  else if a = '--screens' then Result := CmdScreens
  else if a = '--history' then Result := CmdHistory
  else if (a = '--browser-status') or (a = '--browser-install') or (a = '--browser-uninstall') then Result := CmdBrowser(a)
  else if a = '--wake' then Result := CmdWake
  else if a = '--send-many' then Result := CmdSendMany
  else if a = '--sync' then Result := CmdSync
  else if a = '--audio-check' then
  begin
    if AudioCaptureCheck(e1) then WriteLn('audio OK ', e1) else WriteLn('audio unavailable: ', e1);   {noi18n}
    Result := 0;
  end
  else if a = '--tv-scan' then Result := CmdTvScan
  else if a = '--tv-install' then Result := CmdTvInstall
  else if (a = '--tv-apps') or (a = '--tv-app-off') or (a = '--tv-app-on') then Result := CmdTvApps(a)
  else if a = '--tv-update' then Result := CmdTvUpdate
  else if (a = '--tv-check') or (a = '--tv-send') or (a = '--tv-get') then Result := CmdTv(a)
  else if a = '--tv-selftest' then
  begin
    e1 := TvSelfTest(Pos1(1), Pos1(2), Pos1(3));
    // app TV cần thì phải khóa, app xem phim thì không; tên gói lạ không được lọt vào lệnh chạy trên TV
    if not (TvAppLocked('com.android.tv.settings') and TvAppLocked('com.google.android.apps.tv.launcherx') and TvAppLocked('com.google.android.gms') and
      TvAppLocked('com.android.vending') and TvAppLocked('com.google.android.inputmethod.latin') and not TvAppLocked('com.netflix.ninja') and
      not TvAppLocked('com.google.android.youtube.tv') and TvAppIdOk('com.netflix.ninja') and not TvAppIdOk('a.b;reboot') and not TvAppIdOk('a.b c')) then
      e1 := e1 + ' tvapps';   {noi18n}
    if e1 = '' then
      WriteLn('tv OK')   {noi18n}
    else
    begin
      WriteLn(StdErr, 'tv FAIL: ', e1);   {noi18n}
      Result := 1;
    end;
  end
  else if a = '--record-screen' then Result := CmdRecordScreen
  else if a = '--install-ffmpeg' then
  begin
    if FFmpegExe <> '' then
      WriteLn(FFmpegExe)
    else if InstallFFmpeg(nil, err) then
      WriteLn(FFmpegExe)
    else
    begin
      WriteLn(StdErr, err);
      Result := 1;
    end;
  end
  else if a = '--selftest-crypto' then
  begin
    e1 := SelfTest;
    e2 := X25519SelfTest;
    if (e1 = '') and (e2 = '') then
      WriteLn('crypto OK (ChaCha20-Poly1305, PBKDF2-SHA256, X25519)')   {noi18n}
    else
    begin
      WriteLn(StdErr, 'crypto FAIL: ', e1, ' ', e2);   {noi18n}
      Result := 1;
    end;
  end
  else
  begin
    WriteLn(StdErr, _('Tham số không hợp lệ – xem --help.'));
    Result := 2;
  end;
end;

end.

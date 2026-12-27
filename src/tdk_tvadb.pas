{ tDesKit – cài app lên Android TV / Google TV từ máy tính bằng ADB: tải ADB chính thức của Google (chỉ khi dùng tới), nối TV, chờ người
  dùng bấm Cho phép trên TV, cài bản mới nhất, cấp quyền, mở app và ghép với máy này (không cần PIN). Chạy trong luồng nền; giao diện
  đọc Step / Wait / Note theo bộ đếm giờ. Dùng cổng máy chủ ADB riêng để không đụng ADB khác đang chạy trên máy. Không phụ thuộc LCL. }
unit tdk_tvadb;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tdk_tvfind;

type
  { tải công cụ · tải app · nối TV · cài · cấp quyền · mở app + ghép }
  TTvStep = (tsTool, tsApk, tsConnect, tsInstall, tsGrant, tsPair, tsDone);
  TTvWait = (twNone, twAllow);

  TTvInstall = class
  private
    FStop: Boolean;
    FSerial: string;
    function Stopped: Boolean;
    function Adb(const Args: array of string; out Output: string; Ms: Integer = 30000): Boolean;
    function Shell(const Cmd: string; out Output: string; Ms: Integer = 30000): Boolean;
    function State: string;
    function Connect: Boolean;
    function PutApp(const Apk: string): Boolean;
    procedure Grant;
    procedure OpenAndPair;
  public
    Ip: string;                // địa chỉ TV
    Port: Integer;             // cổng gỡ lỗi (mặc định 5555)
    PairPort: Integer;         // cổng ghép + mã 6 số: chỉ TV có "Gỡ lỗi không dây"
    PairCode: string;
    ApkFile: string;           // '' = tải bản phát hành mới nhất
    Step: TTvStep;
    Wait: TTvWait;
    Err: string;               // '' khi xong
    AppVer, Model: string;
    Paired: Boolean;           // đã ghép – không cần PIN
    Skipped: string;           // quyền TV không cho cấp
    OldApp: Boolean;           // còn bản thử cũ tên tTVKit
    { tìm TV: tải ADB nếu chưa có (Tool = True), rồi dò mạng, thêm TV báo qua mDNS (gỡ lỗi không dây) }
    function Find(Tool: Boolean): TTvFounds;
    procedure Run;
    procedure Cancel;
    { nhả máy chủ ADB riêng khi đóng cửa sổ }
    procedure Close;
  end;

  TTvApp = record
    Id, Name: string;          // Name '' = chưa biết tên, chỉ có tên gói
    Off: Boolean;              // đang tắt
    Lock: Boolean;             // TV cần app này – không cho tắt
    Sys: Boolean;              // app đi kèm TV
  end;
  TTvAppList = array of TTvApp;

  { tắt / bật lại app trên TV (không xóa). Dùng chung cách nối và chờ Cho phép của phần cài }
  TTvApps = class(TTvInstall)
  private
    function OpenTv: Boolean;
  public
    List: TTvAppList;
    Pick: string;              // app cần đổi
    PickOff: Boolean;
    procedure Load;
    procedure Change;
  end;

  { quyền cho phần Gia đình (hiện đè, biết app đang mở, tắt màn hình), và xóa mã của bố mẹ khi quên }
  TTvFamilyAdb = class(TTvApps)
  public
    procedure Allow;
    procedure Forget;
  end;

function AdbReady: Boolean;
{ app hệ thống mà tắt đi thì TV có thể không dùng được, hoặc mất đường bật lại }
function TvAppLocked(const Id: string): Boolean;
{ tên của các app hay gặp; '' = không biết }
function TvAppName(const Id: string): string;
{ tên gói hợp lệ – không cho ký tự lạ lọt vào lệnh chạy trên TV }
function TvAppIdOk(const Id: string): Boolean;

implementation

uses
  StrUtils, Math, fpjson, tdk_sys, tdk_i18n, tdk_media, tdk_tools, tdk_tvcore, tdk_update;

const
  PKG = 'net.tinsoftware.tdeskit';
  SRV = '5077';

function AdbReady: Boolean;
begin
  Result := AdbExe <> '';
end;

procedure TTvInstall.Cancel;
begin
  FStop := True;
end;

function TTvInstall.Stopped: Boolean;
begin
  Result := FStop;
end;

procedure TTvInstall.Close;
var
  o: string;
begin
  if AdbReady then
    RunCapture(AdbExe, ['-P', SRV, 'kill-server'], o, 5000);
end;

function TTvInstall.Adb(const Args: array of string; out Output: string; Ms: Integer): Boolean;
var
  a: array of string;
  i: Integer;
begin
  a := nil;
  SetLength(a, Length(Args) + 2);
  a[0] := '-P';
  a[1] := SRV;
  for i := 0 to High(Args) do
    a[i + 2] := Args[i];
  Result := RunCapture(AdbExe, a, Output, Ms) = 0;
end;

function TTvInstall.Shell(const Cmd: string; out Output: string; Ms: Integer): Boolean;
begin
  Result := Adb(['-s', FSerial, 'shell', Cmd], Output, Ms);
end;

{ device · unauthorized · offline · '' }
function TTvInstall.State: string;
var
  o, l: string;
begin
  Result := '';
  if not Adb(['devices'], o, 8000) then
    Exit;
  for l in o.Split([#10]) do
    if StartsStr(FSerial + #9, l) then
      Exit(Trim(Copy(l, Length(FSerial) + 2, 40)));
end;

function TTvInstall.Find(Tool: Boolean): TTvFounds;
var
  o, l, h: string;
  p: TStringArray;
  i, k, n: Integer;
begin
  FStop := False;
  Err := '';
  if Tool and not AdbReady then
    InstallAdb(Err);
  Result := TvScan(False, @Stopped, SavedTvIps);
  if FStop or not AdbReady then
    Exit;
  Adb(['start-server'], o, 15000);
  Sleep(1200);                 // chờ TV trả lời mDNS
  if not Adb(['mdns', 'services'], o, 8000) then
    Exit;
  for l in o.Split([#10]) do
    if Pos('_adb-tls-connect._tcp', l) > 0 then
    begin
      p := Trim(StringReplace(l, #9, ' ', [rfReplaceAll])).Split([' '], TStringSplitOptions.ExcludeEmpty);
      if Length(p) < 3 then
        Continue;
      h := p[High(p)];
      k := Pos(':', h);
      if (k = 0) or not LanIp(Copy(h, 1, k - 1)) then
        Continue;
      n := StrToIntDef(Copy(h, k + 1, 9), 0);
      for i := 0 to High(Result) do
        if (Result[i].Ip = Copy(h, 1, k - 1)) and (Result[i].AdbPort = 0) then
        begin
          Result[i].AdbPort := n;
          Result[i].NeedPair := True;
        end;
    end;
end;

{ nối rồi chờ tới khi TV cho phép (tối đa 3 phút) }
function TTvInstall.Connect: Boolean;
var
  o, st: string;
  t0, t1: QWord;
begin
  Result := False;
  if PairCode <> '' then
  begin
    if not Adb(['pair', Ip + ':' + IntToStr(PairPort), PairCode], o, 30000) or (Pos('Successfully', o) = 0) then
    begin
      Err := _('Chưa ghép được: mã ghép hoặc cổng chưa đúng, hoặc hộp mã trên TV đã đóng. Mở lại "Ghép nối thiết bị bằng mã ghép nối" trên TV rồi nhập lại.') +
        LineEnding + Trim(o);
      Exit;
    end;
    // ghép xong thì cổng nối lấy từ mDNS nếu TV báo
    if Port = 5555 then
    begin
      Sleep(1500);
      if Adb(['mdns', 'services'], o, 8000) then
        for st in o.Split([#10]) do
          if (Pos('_adb-tls-connect._tcp', st) > 0) and (Pos(Ip + ':', st) > 0) then
            Port := StrToIntDef(Trim(Copy(st, Pos(Ip + ':', st) + Length(Ip) + 1, 6)), Port);
    end;
  end;
  FSerial := Ip + ':' + IntToStr(Port);
  Adb(['disconnect', FSerial], o, 5000);
  t0 := GetTickCount64;
  t1 := 0;
  while not FStop and (GetTickCount64 - t0 < 180000) do
  begin
    st := State;
    if st = 'device' then
    begin
      Wait := twNone;
      Exit(True);
    end;
    if st = 'unauthorized' then
      Wait := twAllow
    else if (t1 = 0) or (GetTickCount64 - t1 > 4000) then
    begin
      Adb(['connect', FSerial], o, 15000);
      if t1 = 0 then
        t1 := GetTickCount64;
      if (Pos('authenticate', o) > 0) or (Pos('unauthorized', o) > 0) then
        Wait := twAllow
      else if (Wait = twNone) and (Pos('connected to', o) = 0) and (GetTickCount64 - t0 > 12000) then
      begin
        Err := Format(_('Không nối được TV tại %s. Kiểm tra: đã bật Gỡ lỗi trên TV, địa chỉ IP đúng, máy tính và TV cùng mạng.'), [FSerial]) + LineEnding + Trim(o);
        Exit;
      end;
      t1 := GetTickCount64;
    end;
    Sleep(1000);
  end;
  if not FStop then
    Err := _('Hết giờ chờ: TV chưa cho phép máy tính này. Khi TV hiện hộp hỏi gỡ lỗi, tích "Luôn cho phép" rồi chọn Cho phép.');
end;

function TTvInstall.PutApp(const Apk: string): Boolean;
var
  o: string;
begin
  Result := (Adb(['-s', FSerial, 'install', '-r', Apk], o, 300000) and (Pos('Success', o) > 0)) or (Pos('VERSION_DOWNGRADE', o) > 0);
  if Result then
    Exit;
  if Pos('UPDATE_INCOMPATIBLE', o) > 0 then
    Err := _('TV đang có bản tDesKit ký bằng khóa khác. Gỡ bản đó trên TV (Cài đặt › Ứng dụng › tDesKit › Gỡ cài đặt) rồi thử lại.')
  else if Pos('INSUFFICIENT_STORAGE', o) > 0 then
    Err := _('TV hết chỗ trống. Gỡ bớt app hoặc xóa dữ liệu rồi thử lại.')
  else if Pos('OLDER_SDK', o) > 0 then
    Err := _('TV dùng Android quá cũ. tDesKit cần Android 6 trở lên.')
  else if (Pos('USER_RESTRICTED', o) > 0) or (Pos('VERIFICATION_FAILURE', o) > 0) then
    Err := _('TV chặn cài app. Trong Tùy chọn cho nhà phát triển trên TV, tắt "Xác minh ứng dụng qua USB" rồi thử lại.')
  else
    Err := _('TV không cài được app.');
  Err := Err + LineEnding + Copy(Trim(o), 1, 400);
end;

procedure TTvInstall.Grant;
var
  o: string;

  { lệnh thành công thì không in gì; hãng nào khóa quyền thì in lỗi }
  procedure One(const Cmd, Name: string);
  begin
    if not Shell(Cmd, o) or (Pos('Exception', o) > 0) or (Pos('Error', o) > 0) or (Pos('Unknown', o) > 0) then
      Skipped := Skipped + IfThen(Skipped <> '', ', ') + Name;
  end;

begin
  Skipped := '';
  One('pm grant ' + PKG + ' android.permission.WRITE_SECURE_SETTINGS', _('đặt màn hình chờ'));   {noi18n}
  One('appops set ' + PKG + ' SYSTEM_ALERT_WINDOW allow', _('tự hiện khi mở TV'));   {noi18n}
  One('appops set ' + PKG + ' GET_USAGE_STATS allow', _('đếm giờ xem TV'));   {noi18n}
  One('appops set ' + PKG + ' REQUEST_INSTALL_PACKAGES allow', _('tự cập nhật'));   {noi18n}
  OldApp := Shell('pm list packages net.tinsoftware.ttvkit', o) and (Pos('ttvkit', o) > 0);
end;

procedure TTvInstall.OpenAndPair;
var
  o, k: string;
  t0: QWord;
  p, i: Integer;
  f: TTvFound;
begin
  Paired := False;
  Shell('am start -n ' + PKG + '/.MainActivity', o);
  t0 := GetTickCount64;
  k := '';
  while not FStop and (k = '') and (GetTickCount64 - t0 < 30000) do
  begin
    Shell('am broadcast -n ' + PKG + '/.PairReceiver', o, 20000);
    p := Pos('data="tdk:', o);
    if p > 0 then
    begin
      k := Copy(o, p + 10, 48);
      for i := 1 to 48 do
        if (i > Length(k)) or not (k[i] in ['0'..'9', 'a'..'f']) then
        begin
          k := '';
          Break;
        end;
    end;
    if k = '' then
    begin
      // app trên TV từ 0.6.0 trở về trước chưa có chỗ nhận – ghép bằng PIN như cũ
      if (Pos('Broadcast completed', o) > 0) and (CompareVersion(AppVer, '0.6.1') < 0) then
        Break;
      Sleep(1500);
    end;
  end;
  if k <> '' then
  begin
    SaveTvPair(Ip, k);
    Paired := True;
  end;
  // chờ app mở xong cổng để bấm Gửi là được ngay
  f := Default(TTvFound);
  while not FStop and Paired and (GetTickCount64 - t0 < 45000) and not TvWho(Ip, f) do
    Sleep(1500);
  SaveTvAddr(Ip, IfThen(f.Name <> '', f.Name, Model));
end;

{ ───────── tắt / bật app ───────── }

function TvAppIdOk(const Id: string): Boolean;
var
  c: Char;
begin
  Result := (Length(Id) in [3..200]) and (Pos('.', Id) > 1) and (Id[1] in ['a'..'z', 'A'..'Z']);
  for c in Id do
    Result := Result and (c in ['a'..'z', 'A'..'Z', '0'..'9', '_', '.']);
end;

function TvAppLocked(const Id: string): Boolean;
const
  // đứng đầu tên gói
  HEAD: array[0..9] of string = ('com.android.', 'android.', 'net.tinsoftware.', 'com.google.android.gms', 'com.google.android.gsf', 'com.google.android.tv.',
    'com.google.android.ext.', 'com.google.android.inputmethod', 'com.google.android.networkstack', 'com.google.android.modulemetadata');
  // nằm trong tên gói
  PART: array[0..21] of string = ('launcher', 'settings', 'systemui', 'inputmethod', 'keyboard', '.ime', 'provider', 'setupwizard', 'provision', 'packageinstaller',
    'permission', 'webview', 'bluetooth', 'remote', 'tvinput', '.input', 'livetv', '.hdmi', 'update', '.ota', 'factory', 'overlay');
var
  s, l: string;
begin
  l := LowerCase(Id);
  if (l = 'android') or (l = 'com.android.vending') then
    Exit(True);
  // trình duyệt, app mẫu đi kèm: tắt được
  if (l = 'com.android.chrome') or (l = 'com.android.browser') then
    Exit(False);
  for s in HEAD do
    if StartsStr(s, l) then
      Exit(True);
  for s in PART do
    if Pos(s, l) > 0 then
      Exit(True);
  Result := False;
end;

function TvAppName(const Id: string): string;
const
  N: array[0..19, 0..1] of string = (
    ('com.google.android.youtube.tv', 'YouTube'), ('com.google.android.youtube.tvmusic', 'YouTube Music'), ('com.google.android.youtube.tvkids', 'YouTube Kids'),
    ('com.netflix.ninja', 'Netflix'), ('com.amazon.amazonvideo.livingroom', 'Prime Video'), ('com.disney.disneyplus', 'Disney+'),
    ('com.apple.atve.androidtv.appletv', 'Apple TV'), ('com.spotify.tv.android', 'Spotify'), ('com.google.android.videos', 'Google TV'),
    ('com.google.android.play.games', 'Google Play Games'), ('com.android.vending', 'Google Play'), ('tv.twitch.android.app', 'Twitch'),
    ('com.plexapp.android', 'Plex'), ('org.videolan.vlc', 'VLC'), ('org.xbmc.kodi', 'Kodi'), ('com.android.chrome', 'Chrome'),
    ('com.fplay.activity', 'FPT Play'), ('net.tinsoftware.tdeskit', 'tDesKit'),
    ('com.google.android.apps.mediashell', 'Chromecast built-in'), ('com.google.android.katniss', 'Google Assistant'));   {noi18n}
var
  i: Integer;
begin
  for i := 0 to High(N) do
    if N[i, 0] = Id then
      Exit(N[i, 1]);
  if Id = 'com.google.android.tvrecommendations' then
    Exit(_('Hàng đề xuất trên màn hình chính'));
  Result := '';
end;

{ dòng "package:…" hoặc "gói/màn hình" → tên gói }
function IdsIn(const A: string): TStringArray;
var
  o, ln: string;
begin
  Result := nil;
  for ln in A.Split([#10]) do
  begin
    o := Trim(ln);
    if StartsStr('package:', o) then
      Delete(o, 1, 8);
    if Pos('/', o) > 0 then
      o := Copy(o, 1, Pos('/', o) - 1);
    if TvAppIdOk(o) and (IndexStr(o, Result) < 0) then
      Insert(o, Result, Length(Result));
  end;
end;

{ nối TV; cổng lạ (gỡ lỗi không dây, đã ghép lúc cài) thì hỏi mDNS }
function TTvApps.OpenTv: Boolean;
var
  o, l: string;
begin
  Result := False;
  FStop := False;
  Err := '';
  Wait := twNone;
  PairCode := '';
  if not AdbReady and not InstallAdb(Err) or FStop then
    Exit;
  Adb(['start-server'], o, 15000);
  if Port <= 0 then
  begin
    Port := 5555;
    if not OpenPort(Ip, 5555) then
    begin
      Sleep(1200);
      if Adb(['mdns', 'services'], o, 8000) then
        for l in o.Split([#10]) do
          if (Pos('_adb-tls-connect._tcp', l) > 0) and (Pos(Ip + ':', l) > 0) then
            Port := StrToIntDef(Trim(Copy(l, Pos(Ip + ':', l) + Length(Ip) + 1, 6)), Port);
    end;
  end;
  if State <> 'device' then
    Result := Connect
  else
    Result := True;
end;

procedure TTvApps.Load;
const
  Q = 'cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.';   {noi18n}
var
  own, off, must: TStringArray;
  o, id: string;
  a: TTvApp;
  j: Integer;
  r: TTvAppList;

  { phần giữa "@tên" và dấu @ kế tiếp }
  function Part(const N: string): string;
  var
    k: Integer;
  begin
    k := Pos('@' + N, o) + Length(N) + 1;
    Result := Copy(o, k, PosEx('@', o, k) - k);
  end;

  procedure Put(const AId: string; ASys: Boolean);
  var
    k: Integer;
  begin
    for k := 0 to High(r) do
      if r[k].Id = AId then
        Exit;
    a := Default(TTvApp);
    a.Id := AId;
    a.Name := TvAppName(AId);
    a.Sys := ASys;
    a.Off := IndexStr(AId, off) >= 0;
    // app tự cài không nằm trong nhóm hệ thống: chỉ khóa khi đang giữ vai trò (màn hình chính, bàn phím) hoặc là app này
    a.Lock := (IndexStr(AId, must) >= 0) or StartsStr('net.tinsoftware.', AId) or ASys and TvAppLocked(AId);
    if a.Lock and a.Off then
      a.Lock := False;         // đang tắt thì luôn cho bật lại
    Insert(a, r, Length(r));
  end;

begin
  r := nil;
  if not OpenTv then
    Exit;
  FSerial := Ip + ':' + IntToStr(Port);
  // hỏi một lượt: TV yếu mất vài giây cho mỗi lệnh
  if not Shell('echo @own; pm list packages -3; echo @off; pm list packages -d; echo @ui; ' + Q + 'LEANBACK_LAUNCHER; ' + Q + 'LAUNCHER; ' +   {noi18n}
    'echo @must; cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME; ' +   {noi18n}
    'settings get secure default_input_method; settings get secure enabled_accessibility_services | tr : "\n"; ' +   {noi18n}
    'echo @more; pm list packages com.google.android.tvrecommendations; echo @end', o, 90000) or (Pos('@end', o) = 0) then   {noi18n}
  begin
    if not FStop then
      Err := _('Chưa đọc được danh sách app từ TV. Bấm Lấy lại danh sách để thử lần nữa.');
    Exit;
  end;
  own := IdsIn(Part('own'));
  off := IdsIn(Part('off'));
  must := IdsIn(Part('must'));
  for id in own do
    Put(id, False);
  for id in IdsIn(Part('ui')) do
    Put(id, True);
  for id in off do
    Put(id, True);
  for id in IdsIn(Part('more')) do
    Put(id, True);
  if FStop then
    Exit;
  // app tự cài trước, rồi app kèm TV, app bị khóa cuối
  List := nil;
  for j := 0 to 2 do
    for a in r do
      if IfThen(a.Lock, 2, Ord(a.Sys)) = j then
        Insert(a, List, Length(List));
end;

procedure TTvApps.Change;
var
  o: string;
  off: TStringArray;
  i: Integer;
  ok: Boolean;
begin
  Err := '';
  for i := 0 to High(List) do
    if (List[i].Id = Pick) and List[i].Lock then
      Exit;
  if not TvAppIdOk(Pick) or not OpenTv then
    Exit;
  FSerial := Ip + ':' + IntToStr(Port);
  // tin vào trạng thái thật trên TV, không tin câu trả lời của lệnh
  ok := Shell(IfThen(PickOff, 'pm disable-user --user 0 ', 'pm enable --user 0 ') + Pick + ' 2>&1; echo @off; pm list packages -d; echo @end', o, 90000) and   {noi18n}
    (Pos('@end', o) > 0);
  off := IdsIn(Copy(o, Pos('@off', o) + 4, MaxInt));
  if not ok or ((IndexStr(Pick, off) >= 0) <> PickOff) then
  begin
    if FStop then
      Exit;
    Err := IfThen(PickOff, _('TV không cho tắt app này (hãng TV đã khóa).'), _('TV không bật lại được app này. Thử trong Cài đặt › Ứng dụng trên TV.')) +
      LineEnding + Copy(Trim(Copy(o, 1, Pos('@off', o + '@off') - 1)), 1, 300);
    Exit;
  end;
  for i := 0 to High(List) do
    if List[i].Id = Pick then
      List[i].Off := PickOff;
end;

procedure TTvFamilyAdb.Allow;
var
  o: string;
begin
  if not OpenTv then
    Exit;
  FSerial := Ip + ':' + IntToStr(Port);
  Grant;
  // đang là quản trị thiết bị rồi thì lệnh báo lỗi: xem danh sách mới biết chắc
  Shell('dpm set-active-admin --user 0 ' + PKG + '/.FamilyAdmin', o);   {noi18n}
  if not Shell('dumpsys device_policy', o) or (Pos(PKG + '/.FamilyAdmin', o) = 0) and (Pos(PKG + '/' + PKG + '.FamilyAdmin', o) = 0) then
    Skipped := Skipped + IfThen(Skipped <> '', ', ') + _('tắt màn hình, chặn gỡ app');
end;

procedure TTvFamilyAdb.Forget;
var
  o: string;
begin
  if not OpenTv then
    Exit;
  FSerial := Ip + ':' + IntToStr(Port);
  if not Shell('am broadcast -n ' + PKG + '/.PairReceiver --ez forgetFamily true', o) or (Pos('tdk:', o) = 0) then   {noi18n}
    Err := _('TV chưa xóa được mã của bố mẹ. Kiểm tra app tDesKit trên TV là bản mới.');
end;

procedure TTvInstall.Run;
var
  d, apk, o, l: string;
begin
  FStop := False;
  Err := '';
  Wait := twNone;
  Paired := False;
  AppVer := '';
  Model := '';
  if Port <= 0 then
    Port := 5555;
  d := TempName('');
  ForceDirectories(d);
  try
    Step := tsTool;
    if not AdbReady and not InstallAdb(Err) then
      Exit;
    if FStop then
      Exit;
    Step := tsApk;
    apk := ApkFile;
    if apk = '' then
      apk := GetEnvironmentVariable('TDK_TV_APK');   // khi thử
    if (apk = '') and not FetchTvApp('0', d, AppVer, apk, Err) then
      Exit;
    if FStop then
      Exit;
    Step := tsConnect;
    Adb(['start-server'], o, 15000);
    if not Connect then
      Exit;
    if Shell('getprop ro.product.model', o) then
      Model := Copy(Trim(o), 1, 60);
    Step := tsInstall;
    if not PutApp(apk) or FStop then
      Exit;
    // số bản thật đang có trên TV (có thể mới hơn bản vừa gửi)
    if Shell('dumpsys package ' + PKG, o) then
      for l in o.Split([#10]) do
        if StartsStr('versionName=', Trim(l)) then
        begin
          AppVer := Copy(Trim(l), 13, 20);
          Break;
        end;
    Step := tsGrant;
    Grant;
    if FStop then
      Exit;
    Step := tsPair;
    OpenAndPair;
    Step := tsDone;            // bấm Dừng ở bước ghép: app đã cài xong, chỉ là chưa ghép
  finally
    if FSerial <> '' then
      Adb(['disconnect', FSerial], o, 5000);
    if FStop and (Err = '') and (Step <> tsDone) then
      Err := _('Đã dừng.');
    TvRemoveDir(d);
  end;
end;

end.

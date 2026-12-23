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

function AdbReady: Boolean;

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

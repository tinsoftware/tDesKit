{ tDesKit – chương trình nhận của extension trình duyệt "tKit tinsoftware" (Native Messaging, tkit_browser).
  Trình duyệt chạy tDesKit-cli với tham số chrome-extension://… (Firefox: <tệp khai báo> tkit@tinsoftware.net) → NativeHostRun.
  BẢO MẬT trên hết: lệnh tdk.* CHỈ mở bản giao diện (skill tkit-link mục 5) – KHÔNG tự kết nối, không bật nhận điều khiển,
  không trình chiếu thay người dùng; không bao giờ trả mật khẩu, mã tham gia, mã xác minh hay khoá. `tdk.connect` chỉ điền sẵn
  địa chỉ vào tRemote – người dùng tự bấm Kết nối, máy kia vẫn hỏi mật khẩu / Chấp nhận như thường.
  Hợp đồng: PROTOCOL.md (repo tinsoftware/tKit-extension) · quy tắc chung: skill tkit-link mục 7d. Không LCL. }
unit tdk_nativehost;

{$mode objfpc}{$H+}

interface

const
  { chế độ tkit.open / tdk.<chế độ> mở được (`tDesKit --mode …` – khớp MODE_KEYS của tdk_modes) }
  TDK_BROWSER_PAGES: array[0..3] of string = ('tremote', 'trecord', 'tshare', 'ttvkit');
  { chế độ có nút trong popup của extension (action contexts popup) }
  TDK_POPUP_MODES: array[0..2] of string = ('tremote', 'trecord', 'tshare');
  { thời gian chờ trả lời khi tìm máy (DiscoverHosts) }
  TDK_BROWSER_DISCOVER_MS = 1500;

{ chạy vòng phục vụ tới khi trình duyệt đóng cổng nối }
procedure NativeHostRun;
{ đường dẫn bản dòng lệnh để đăng ký với trình duyệt (tDesKit-cli cạnh exe đang chạy; không có thì chính exe này) }
function BrowserCliExe: string;
{ chữ extension gửi → đích kết nối hợp lệ: IPv4[:cổng] · ID 9 số (bỏ khoảng trắng / gạch → 9 chữ số) · tên máy / alias.
  '' = không hợp lệ. Kind: 'ip' · 'id' · 'host' }
function NormConnectTarget(const V: string; out Kind: string): string;

implementation

uses
  Classes, SysUtils, StrUtils, IniFiles, fpjson, tkit_link, tkit_browser, tdk_brand, tdk_sys, tdk_i18n, tdk_kitlink,
  tdk_license, tdk_update, tdk_modes, tdk_proto, tdk_host, tdk_client, tdk_netif;

{ ---------------------------------------------------------------- tiện ích }

function BrowserCliExe: string;
begin
  Result := ExeDir + ExeName('tDesKit-cli');   {noi18n}
  if not FileExists(Result) then
    Result := ExpandFileName(ParamStr(0));
end;

{ ngôn ngữ chữ trả về: theo extension (vi / en), không thì Cài đặt › Chung › Ngôn ngữ (settings.ini – đọc thẳng, tdk_settings cần LCL) }
procedure UseLang;
var
  l: string;
  ini: TIniFile;
begin
  l := KitNativeLang;
  if (l <> 'vi') and (l <> 'en') then
  begin
    l := 'auto';
    try
      ini := TIniFile.Create(IncludeTrailingPathDelimiter(DataDir) + 'settings.ini');
      try
        l := ini.ReadString('app', 'lang', 'auto');   {noi18n}
      finally
        ini.Free;
      end;
    except
      l := 'auto';
    end;
  end;
  I18nInit(l);
end;

function ModeLabel(const Key: string): string;
var
  m: TMode;
begin
  if ModeOfKey(Key, m) then
    Result := MODE_NAMES[m] + ' · ' + ModeTitle(m)
  else
    Result := Key;
end;

function IsIPv4(const S: string; out Port: Integer): Boolean;
var
  host: string;
  parts: TStringArray;
  i, n, p: Integer;
begin
  Result := False;
  Port := 0;
  host := S;
  p := Pos(':', S);
  if p > 0 then
  begin
    host := Copy(S, 1, p - 1);
    Port := StrToIntDef(Copy(S, p + 1, 6), -1);
    if (Port < 1) or (Port > 65535) or (Length(S) - p > 5) then
      Exit;
  end;
  parts := host.Split(['.']);
  if Length(parts) <> 4 then
    Exit;
  for i := 0 to 3 do
  begin
    if (parts[i] = '') or (Length(parts[i]) > 3) then
      Exit;
    for n := 1 to Length(parts[i]) do
      if not (parts[i][n] in ['0'..'9']) then
        Exit;
    if StrToInt(parts[i]) > 255 then
      Exit;
  end;
  Result := True;
end;

{ tên máy theo RFC 1123: nhãn a-z 0-9 '-' (1–63, không đầu / cuối bằng '-'), cách bằng '.', ≤ 253, có ít nhất một chữ cái }
function IsHostName(const S: string): Boolean;
var
  labels: TStringArray;
  i, k: Integer;
  letter: Boolean;
  lb: string;
begin
  Result := False;
  if (S = '') or (Length(S) > 253) then
    Exit;
  labels := S.Split(['.']);
  letter := False;
  for i := 0 to High(labels) do
  begin
    lb := labels[i];
    if (lb = '') or (Length(lb) > 63) or (lb[1] = '-') or (lb[Length(lb)] = '-') then
      Exit;
    for k := 1 to Length(lb) do
    begin
      if not (lb[k] in ['a'..'z', 'A'..'Z', '0'..'9', '-']) then
        Exit;
      if lb[k] in ['a'..'z', 'A'..'Z'] then
        letter := True;
    end;
  end;
  Result := letter;
end;

function NormConnectTarget(const V: string; out Kind: string): string;
var
  s, id: string;
  port: Integer;
begin
  Result := '';
  Kind := '';
  s := Trim(V);
  // chữ chọn trên trang hay có ngoặc / dấu câu bao quanh, hoặc nhãn "ID:" trước số
  while (Length(s) >= 2) and (((s[1] = '"') and (s[Length(s)] = '"')) or ((s[1] = '''') and (s[Length(s)] = '''')) or
    ((s[1] = '(') and (s[Length(s)] = ')')) or ((s[1] = '<') and (s[Length(s)] = '>'))) do
    s := Trim(Copy(s, 2, Length(s) - 2));
  if AnsiStartsText('ID:', s) then
    s := Trim(Copy(s, 4, MaxInt));
  while (s <> '') and (s[Length(s)] in ['.', ',', ';']) do
    Delete(s, Length(s), 1);
  if (s = '') or (Length(s) > 253) then
    Exit;
  if ParseDeviceId(s, id) then
  begin
    Kind := 'id';
    Exit(id);
  end;
  if IsIPv4(s, port) then
  begin
    Kind := 'ip';
    Exit(s);
  end;
  if IsHostName(s) then
  begin
    Kind := 'host';
    Exit(s);
  end;
end;

{ mở bản giao diện tDesKit với tham số (không cần ngoặc – giá trị đã kiểm chỉ còn a-z 0-9 . - :).
  Kiểm thử: bản giao diện giả qua ManualPath của tKit Link (TKIT_APPS_INI) – scripts/test_nativehost.py. }
function LaunchGui(const Args: array of string; out ErrCode, ErrMsg: string): Boolean;
var
  f: TKitFound;
begin
  Result := False;
  f := KitFind('tdk');   {noi18n}
  // bản dòng lệnh không mở được giao diện – thiếu tDesKit(.exe) bên cạnh thì báo
  if f.Ok and SameText(ExpandFileName(f.Path), ExpandFileName(ParamStr(0))) and
    SameText(ChangeFileExt(ExtractFileName(f.Path), ''), 'tDesKit-cli') then   {noi18n}
    f.Ok := False;
  if not f.Ok then
  begin
    ErrCode := 'not_found';
    ErrMsg := _('Không thấy bản giao diện tDesKit trên máy này (tDesKit.exe cạnh tDesKit-cli.exe).');
    Exit;
  end;
  Result := KitNativeLaunch(f, Args);   // tkit_browser: tách khỏi Job của trình duyệt (Windows)
  if not Result then
  begin
    ErrCode := 'internal';
    ErrMsg := _('Không mở được tDesKit.');
  end;
end;

{ ---------------------------------------------------------------- lệnh }

{ tdk.connect: chỉ mở tRemote và điền sẵn địa chỉ – KHÔNG tự kết nối }
function DoConnect(P: TJSONObject; out ErrCode, ErrMsg: string): TJSONData;
var
  v, target, kind, shown: string;
  r: TJSONObject;
begin
  Result := nil;
  v := P.Get('value', '');
  target := NormConnectTarget(v, kind);
  if target = '' then
  begin
    ErrCode := 'bad_params';
    if Trim(v) = '' then
      ErrMsg := _('Chưa có địa chỉ máy cần kết nối.')
    else
      ErrMsg := Format(_('"%s" không phải địa chỉ IP, tên máy hay ID tDesKit (9 số).'), [Copy(Trim(v), 1, 80)]);
    Exit;
  end;
  // "--mode tremote" đứng đầu: tham số 1 là --connect thì tDesKit chạy CHẾ ĐỘ DÒNG LỆNH (kết nối ngầm) – không bao giờ làm vậy
  if not LaunchGui(['--mode', 'tremote', '--connect', target], ErrCode, ErrMsg) then
    Exit;
  if kind = 'id' then
    shown := FormatId(target)
  else
    shown := target;
  r := KitResult(_('tDesKit – kết nối'), Format(_('Đã mở tDesKit để kết nối tới %s'), [shown]), 'ok');
  KitResultRow(r, _('Máy cần kết nối'), shown);
  KitResultText(r, _('Địa chỉ đã điền sẵn trong tRemote – kiểm tra rồi bấm Kết nối. Máy kia vẫn hỏi mật khẩu và người bên đó bấm Chấp nhận như bình thường; extension không kết nối thay bạn.'));
  Result := r;
end;

{ tdk.tremote / tdk.trecord / tdk.tshare: mở thẳng chế độ – không bật nhận kết nối, không quay, không trình chiếu }
function DoMode(const Key: string; out ErrCode, ErrMsg: string): TJSONData;
var
  r: TJSONObject;
begin
  Result := nil;
  if not LaunchGui(['--mode', Key], ErrCode, ErrMsg) then
    Exit;
  r := KitResult('tDesKit – ' + ModeLabel(Key), _('Đã mở trong tDesKit'), 'ok');
  Result := r;
end;

{ tên máy kia tự khai: bỏ ký tự điều khiển, cắt ≤ 64 byte không cắt giữa ký tự UTF-8 }
function CleanName(const S: string): string;
var
  i: Integer;
begin
  Result := Trim(S);
  for i := 1 to Length(Result) do
    if Ord(Result[i]) < 32 then
      Result[i] := ' ';
  if Length(Result) > 64 then
  begin
    i := 65;
    while (i > 1) and ((Ord(Result[i]) and $C0) = $80) do
      Dec(i);
    Result := Copy(Result, 1, i - 1);
  end;
end;

function IsLocalAddr(const A: string; const Nets: TNetIfs): Boolean;
var
  i: Integer;
begin
  Result := AnsiStartsStr('127.', A);
  for i := 0 to High(Nets) do
    if Nets[i].Addr = A then
      Result := True;
end;

{ tdk.discover: máy tDesKit đang bật nhận kết nối trong mạng nội bộ (quảng bá UDP ~1,5 giây) – tên · IP · ID, không mã nào khác }
function DoDiscover: TJSONData;
var
  hosts: TFoundHosts;
  nets: TNetIfs;
  r: TJSONObject;
  rows, row, cols, devs: TJSONArray;
  i, n, nb: Integer;
  name, target: string;
begin
  hosts := DiscoverHosts(TDK_BROWSER_DISCOVER_MS);
  nets := LocalNets;
  rows := TJSONArray.Create;
  devs := TJSONArray.Create;
  n := 0;
  nb := 0;
  r := KitResult(_('Máy tDesKit trong mạng'), '', 'info');
  for i := 0 to High(hosts) do
  begin
    if IsLocalAddr(hosts[i].Addr, nets) then
      Continue;   // chính máy này
    // tên máy kia tự khai → bỏ ký tự điều khiển, cắt ngắn
    name := CleanName(hosts[i].Name);
    row := TJSONArray.Create;
    row.Add(name);
    row.Add(hosts[i].Addr);
    row.Add(FormatId(hosts[i].Id));
    rows.Add(row);
    devs.Add(TJSONObject.Create(['name', name, 'ip', hosts[i].Addr, 'id', hosts[i].Id, 'present', hosts[i].Present]));
    Inc(n);
    // ID ưu tiên: tDesKit kiểm khoá máy kia đúng ID, không cần hỏi xác minh
    if hosts[i].Id <> '' then
      target := hosts[i].Id
    else
      target := hosts[i].Addr;
    if nb < 8 then
    begin
      KitResultButton(r, Format(_('Kết nối %s'), [IfThen(name <> '', name, hosts[i].Addr)]), 'tdk.connect',
        TJSONObject.Create(['value', target]));
      Inc(nb);
    end;
  end;
  if n = 0 then
  begin
    rows.Free;
    devs.Free;
    r.Strings['summary'] := _('Không thấy máy tDesKit nào đang bật nhận kết nối trong mạng này.');
    KitResultText(r, _('Máy kia cần mở tDesKit › tRemote › bật Cho phép điều khiển máy này, cùng mạng LAN / VPN, tường lửa cho UDP 47591.'));
  end
  else
  begin
    r.Strings['level'] := 'ok';
    r.Strings['summary'] := Format(_('%d máy đang bật nhận kết nối'), [n]);
    cols := TJSONArray.Create;
    cols.Add(_('Tên'));
    cols.Add('IP');
    cols.Add('ID');
    r.Add('table', TJSONObject.Create(['cols', cols, 'rows', rows]));
    r.Add('devices', devs);
  end;
  KitResultButton(r, _('Mở tRemote'), 'tkit.open', TJSONObject.Create(['page', 'tremote']));
  Result := r;
end;

{ popup: máy này có nhận kết nối không (chỉ đọc remote.json – không mở host.key, không trả mật khẩu / ID) }
function DoStatus: TJSONData;
var
  lines: TJSONArray;
  o: THostOpts;
begin
  lines := TJSONArray.Create;
  o := LoadHostOpts;
  if o.Listen then
    lines.Add(TJSONObject.Create(['icon', 'screen-share', 'level', 'ok',
      'text', _('Máy này bật nhận kết nối khi mở tDesKit')]))
  else
    lines.Add(TJSONObject.Create(['icon', 'screen-share', 'level', 'info',
      'text', _('Máy này không nhận kết nối (mặc định)')]));
  if o.Listen and o.Relay then
    lines.Add(TJSONObject.Create(['icon', 'globe', 'level', 'info', 'text', _('Cho kết nối qua Internet bằng ID')]));
  if o.Listen and o.Unattended and HasFixedPassword then
    lines.Add(TJSONObject.Create(['icon', 'key-round', 'level', 'warn',
      'text', _('Truy cập không người trực đang bật (mật khẩu cố định)')]));
  Result := TJSONObject.Create(['lines', lines, 'badge', '']);
end;

procedure Hello(H: TJSONObject);
var
  pg, ac: TJSONArray;
  i: Integer;
  latest: string;
  m: TMode;
begin
  UseLang;
  pg := TJSONArray.Create;
  for i := 0 to High(TDK_BROWSER_PAGES) do
    pg.Add(TJSONObject.Create(['id', TDK_BROWSER_PAGES[i], 'label', ModeLabel(TDK_BROWSER_PAGES[i])]));
  H.Add('pages', pg);
  ac := TJSONArray.Create;
  ac.Add(KitAction('tdk.connect', _('Kết nối bằng tDesKit'), 'screen-share', 'selection', 'any', 'action'));
  for i := 0 to High(TDK_POPUP_MODES) do
    if ModeOfKey(TDK_POPUP_MODES[i], m) then
      ac.Add(KitAction('tdk.' + TDK_POPUP_MODES[i], ModeLabel(TDK_POPUP_MODES[i]), MODE_ICONS[m], 'popup', 'any', 'action'));
  ac.Add(KitAction('tdk.discover', _('Tìm máy tDesKit trong mạng'), 'radar', 'popup', 'any', 'read'));
  H.Add('actions', ac);
  H.Add('pro', ProState in [psTrial, psLicensed]);
  latest := UpdLatestKnown;
  H.Add('update', IfThen(CompareVersion(latest, AppVersion) > 0, latest, ''));
  H.Add('page', AppPageUrl);
end;

function Handler(const Method: string; Params: TJSONObject; out ErrCode, ErrMsg: string): TJSONData;
var
  k: string;
begin
  UseLang;
  ErrCode := '';
  ErrMsg := '';
  Result := nil;
  if Method = 'tdk.connect' then
    Result := DoConnect(Params, ErrCode, ErrMsg)
  else if Method = 'tdk.discover' then
    Result := DoDiscover
  else if Method = 'tkit.status' then
    Result := DoStatus
  else if AnsiStartsStr('tdk.', Method) then
  begin
    k := Copy(Method, 5, MaxInt);
    if AnsiMatchStr(k, TDK_POPUP_MODES) then
      Result := DoMode(k, ErrCode, ErrMsg)
    else
      ErrCode := 'unknown_method';
  end
  else
    ErrCode := 'unknown_method';
end;

procedure NativeHostRun;
begin
  UseLang;
  KitLinkInit;   // nối dịch / ghi danh – tkit.open & tdk.* cần KitFind('tdk')
  KitNativeHostRun('tdk', AppVersion, TDK_CAPS, TDK_BROWSER_PAGES, @Hello, @Handler);   {noi18n}
end;

end.

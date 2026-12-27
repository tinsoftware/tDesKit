{ tDesKit – thư mục cài & Di chuyển… (Chuẩn tKit 12/2026, skill tkit-link mục 6c).
  Bản portable: chép cả thư mục cài (kèm data\ cấu hình, tools\ ffmpeg) sang chỗ mới → mở bản ở chỗ mới với
  --relaunch --moved-from "<thư mục cũ>" → thoát; bản mới xoá thư mục cũ, sửa lối tắt Desktop / Start menu, báo việc cần làm lại.
  Dùng KitCopyTree / KitDeleteTree / KitFixShortcuts / KitDirKind của tkit_link (không cần 'tdk' trong KIT_APPS). }
unit tdk_move;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

{ thư mục đang cài (chứa exe) }
function InstallDirNow: string;
{ di chuyển được không: bản tự cập nhật được (Windows / macOS, thư mục ghi được) }
function CanMoveInstall: Boolean;
{ hộp chọn thư mục + xác nhận + chép + mở bản mới; True = đã mở bản ở chỗ mới, nơi gọi đóng app }
function MoveInstallDialog: Boolean;
{ gọi lúc mở app: có --moved-from → dọn chỗ cũ, sửa lối tắt, báo (trả thư mục cũ, '' = không có việc gì) }
function HandleMovedFrom: string;
{ chỉ số tham số ParamStr là giá trị của --moved-from (để bỏ qua khi mở tệp từ tham số) }
function IsMovedFromValue(Idx: Integer): Boolean;

implementation

uses
  Forms, Dialogs, Controls, Process, tdk_sys, tkit_link, tkit_browser, tdk_nativehost, tdk_brand, tdk_i18n, tdk_update;

function InstallDirNow: string;
begin
  Result := ExcludeTrailingPathDelimiter(ExtractFilePath(SelfExe));
end;

function CanMoveInstall: Boolean;
begin
  Result := CanSelfUpdate;
end;

function IsMovedFromValue(Idx: Integer): Boolean;
begin
  Result := (Idx > 1) and (Arg(Idx - 1) = '--moved-from');
end;

function MoveInstallDialog: Boolean;
var
  dlg: TSelectDirectoryDialog;
  old, dst, exe, err: string;
  nf: Integer;
  nb: Int64;
  p: TProcess;
begin
  Result := False;
  old := InstallDirNow;
  dlg := TSelectDirectoryDialog.Create(nil);
  try
    dlg.Title := Format(_('Di chuyển %s'), [AppName]);
    dlg.InitialDir := ExtractFileDir(old);
    if not dlg.Execute then
      Exit;
    dst := ExcludeTrailingPathDelimiter(dlg.FileName);
  finally
    dlg.Free;
  end;
  // thư mục đã có tệp khác → cài vào thư mục con <Tên app> (không trộn với tệp khác)
  if KitDirKind('tdk', dst) <> kdEmpty then
    dst := IncludeTrailingPathDelimiter(dst) + AppName;
  if SameText(IncludeTrailingPathDelimiter(old), IncludeTrailingPathDelimiter(dst)) or
    (Pos(LowerCase(IncludeTrailingPathDelimiter(old)), LowerCase(IncludeTrailingPathDelimiter(dst))) = 1) then
  begin
    MessageDlg(AppName, _('Thư mục mới trùng hoặc nằm trong thư mục đang cài.'), mtWarning, [mbOK], 0);
    Exit;
  end;
  if KitDirKind('tdk', dst) <> kdEmpty then
  begin
    MessageDlg(AppName, Format(_('Thư mục %s không trống – chọn thư mục trống hoặc chưa có.'), [dst]), mtWarning, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(Format(_('Di chuyển %s'), [AppName]),
    Format(_('Từ: %s'), [old]) + LineEnding + Format(_('Tới: %s'), [dst]) + LineEnding + LineEnding +
    _('App sẽ chép cả thư mục cài (cấu hình, ffmpeg) sang chỗ mới, mở lại ở đó rồi xoá chỗ cũ. Lối tắt được sửa theo; phiên điều khiển đang mở sẽ ngắt.'),
    mtConfirmation, [mbOK, mbCancel], 0) <> mrOK then
    Exit;
  // dấu của lần chuyển này (bản mới chỉ xoá đúng thư mục ghi ở đây – không xoá thư mục bất kỳ ai đó truyền --moved-from).
  // Ghi trước khi chép: bản mang theo USB thì dấu đi cùng thư mục data\ sang chỗ mới
  try
    with TStringList.Create do
    try
      Text := old;
      SaveToFile(DataDir + 'moved-from.txt');   {noi18n}
    finally
      Free;
    end;
  except
  end;
  // bản mang theo USB: tệp khoá một phiên (data\running.lock) đang mở độc quyền – nhả ra để chép được (app sắp thoát)
  ReleaseInstanceLock;
  Screen.Cursor := crHourGlass;
  try
    if not KitCopyTree(old, dst, nf, nb, err) then
    begin
      KitDeleteTree(dst);
      AcquireInstanceLock;   // ở lại chỗ cũ – giữ lại khoá một phiên
      Screen.Cursor := crDefault;
      MessageDlg(AppName, Format(_('Không chuyển được %s: %s'), [AppName, err]), mtError, [mbOK], 0);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  exe := IncludeTrailingPathDelimiter(dst) + ExtractFileName(SelfExe);
  if not FileExists(exe) then
  begin
    KitDeleteTree(dst);
    AcquireInstanceLock;
    MessageDlg(AppName, _('Bản chép không đủ tệp – giữ nguyên chỗ cũ.'), mtError, [mbOK], 0);
    Exit;
  end;
  p := TProcess.Create(nil);
  try
    p.Executable := exe;
    p.Parameters.Add('--relaunch');   // chờ bản này thoát rồi mới lấy khoá một phiên
    p.Parameters.Add('--moved-from');
    p.Parameters.Add(old);
    p.Options := [];
    try
      p.Execute;
      Result := True;
    except
      on E: Exception do
      begin
        AcquireInstanceLock;
        MessageDlg(AppName, Format(_('Đã chép sang %s nhưng không mở được app ở đó: %s'), [dst, E.Message]), mtWarning, [mbOK], 0);
      end;
    end;
  finally
    p.Free;
  end;
end;

function HandleMovedFrom: string;
var
  i, n: Integer;
  me, mark: string;
  rel: Boolean;
begin
  Result := '';
  rel := False;
  for i := 1 to ArgCount do
    if Arg(i) = '--relaunch' then
      rel := True;
  for i := 1 to ArgCount - 1 do
    if Arg(i) = '--moved-from' then
      Result := ExcludeTrailingPathDelimiter(Arg(i + 1));
  me := InstallDirNow;
  if (Result = '') or SameText(Result, me) or not rel then
    Exit('');
  // chỉ xoá đúng thư mục bản cũ đã ghi dấu, có exe tDesKit, không phải thư mục cha của chỗ cài mới / gốc ổ đĩa
  mark := '';
  try
    with TStringList.Create do
    try
      if FileExists(DataDir + 'moved-from.txt') then   {noi18n}
      begin
        LoadFromFile(DataDir + 'moved-from.txt');   {noi18n}
        mark := ExcludeTrailingPathDelimiter(Trim(Text));
      end;
    finally
      Free;
    end;
  except
  end;
  SysUtils.DeleteFile(DataDir + 'moved-from.txt');   {noi18n}
  if not SameText(mark, Result) or not FileExists(IncludeTrailingPathDelimiter(Result) + ExtractFileName(SelfExe)) or
    (Pos(LowerCase(IncludeTrailingPathDelimiter(Result)), LowerCase(IncludeTrailingPathDelimiter(me))) = 1) or
    (Length(ExcludeTrailingPathDelimiter(Result)) <= 3) then
    Exit('');
  // bản cũ đang thoát: thử xoá trong ≤ 10 giây
  if DirectoryExists(Result) then
    for n := 1 to 20 do
    begin
      if KitDeleteTree(Result) then
        Break;
      Sleep(500);
    end;
  KitFixShortcuts(Result, me);   // ghi danh tKit Link đã tự cập nhật đường dẫn exe mới lúc khởi động (KitLinkInit)
  KitBrowserRefresh('tdk', BrowserCliExe);   // extension trình duyệt: ghi lại đường dẫn bản dòng lệnh mới   {noi18n}
end;

end.

{ tDesKit – cửa sổ **Tệp** của một phiên (SHARE › truyền tệp), hai cột như trình FTP: trái **Máy này**, phải **Máy kia**
  (duyệt thư mục, lên cấp, làm mới, gõ đường dẫn). Chọn tệp **hoặc thư mục** rồi bấm Gửi sang máy kia → / ← Lấy về máy này: đích là
  thư mục đang mở ở cột bên kia (cả thư mục đi kèm cấp con). Bấm đúp tệp = chuyển sang cột kia; kéo thả từ Explorer = gửi vào thư mục
  đang mở bên máy kia. Dưới là danh sách lượt truyền. Máy kia bản cũ (không báo "fdir") → tệp gửi đi vào Tải về\tDesKit bên đó, chỉ lấy
  được tệp lẻ. Giao diện hỏi trạng thái theo bộ đếm giờ. }
unit tdk_filesform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, ComCtrls, Dialogs, LCLType, Menus,
  tdk_ui, tdk_client;

type
  TPaneNav = procedure(const Path: string) of object;

  { một cột: tiêu đề, lên cấp, ô đường dẫn, làm mới, danh sách (ổ / thư mục / tệp) }
  TFilePane = class
  private
    FOwner: TForm;
    FNav: TPaneNav;
    procedure UpClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure PathKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Dbl(Sender: TObject);
    procedure LvKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure OpClick(Sender: TObject);
  public
    Title: TLabel;
    BtnUp, BtnRefresh, BtnNew, BtnRen, BtnDel: TTdkButton;
    Menu: TPopupMenu;
    MiXfer: TMenuItem;
    { Op = 'mkdir' / 'ren' / 'del' – cửa sổ Tệp làm (cột này là máy này hay máy kia) }
    OnOp: procedure(Pane: TFilePane; const Op: string) of object;
    EPath: TEdit;
    Lv: TListView;
    Path, Parent: string;
    OnFileDbl: TNotifyEvent;
    constructor Create(AOwner: TForm; const ACaption: string; ANav: TPaneNav);
    procedure Place(X, Y, W, H: Integer);
    { nạp kết quả DirListJson; trả lỗi ('' = được) }
    function ShowJson(const Json: string): string;
    function Join(const Name: string): string;
    { đường dẫn đầy đủ các mục đang chọn (tệp và thư mục) }
    function Selected: TStringList;
  end;

  TFilesForm = class(TForm)
  private
    FClient: TRemoteClient;
    PL, PR: TFilePane;
    LvXfer: TListView;
    LHint: TLabel;
    BtnSend, BtnGet, BtnOpen: TTdkButton;
    FTimer: TTimer;
    FCapsShown: Boolean;
    FListed: Boolean;   // đã nhận danh sách thư mục máy kia ít nhất một lần
    procedure Tick(Sender: TObject);
    procedure NavLocal(const P: string);
    procedure NavRemote(const P: string);
    procedure GetClick(Sender: TObject);
    procedure SendClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure DoOp(Pane: TFilePane; const Op: string);
    procedure DropFiles(Sender: TObject; const FileNames: array of string);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    function Bt(const Cap, Ic: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
  public
    constructor CreateFor(AOwner: TComponent; AClient: TRemoteClient; const Title: string);
    procedure Detach;
  end;

implementation

uses
  StrUtils, fpjson, jsonparser, tdk_brand, tdk_i18n, tdk_sys, tdk_xfer, tdk_proto, tdk_view;

var
  LastLocalDir: string = '';   // cột Máy này nhớ thư mục giữa các phiên (trong lần chạy app)

function MkBtn(AOwner: TForm; const Cap, Ic: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(AOwner);
  Result.Parent := AOwner;
  Result.Kind := K;
  Result.Icon := Ic;
  Result.Caption := Cap;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

{ ---------------- TFilePane ---------------- }

constructor TFilePane.Create(AOwner: TForm; const ACaption: string; ANav: TPaneNav);
var
  c: TListColumn;
begin
  FOwner := AOwner;
  FNav := ANav;
  Title := TLabel.Create(AOwner);
  Title.Parent := AOwner;
  Title.ShowAccelChar := False;
  Title.Font.Style := [fsBold];
  Title.Caption := ACaption;
  BtnUp := MkBtn(AOwner, '', 'arrow-up', bkLight, @UpClick);
  BtnUp.Hint := _('Lên thư mục cha');
  BtnUp.ShowHint := True;
  BtnUp.IconOnly := True;
  EPath := TEdit.Create(AOwner);
  EPath.Parent := AOwner;
  EPath.OnKeyDown := @PathKey;
  BtnRefresh := MkBtn(AOwner, '', 'refresh-cw', bkLight, @RefreshClick);
  BtnRefresh.Hint := _('Làm mới');
  BtnRefresh.ShowHint := True;
  BtnRefresh.IconOnly := True;
  // thao tác: thư mục mới · đổi tên · xoá (Tag = loại) – cũng có trong menu chuột phải và phím tắt
  BtnNew := MkBtn(AOwner, '', 'folder-plus', bkLight, @OpClick);
  BtnNew.Hint := _('Thư mục mới (Ctrl+Shift+N)');
  BtnNew.Tag := 1;
  BtnRen := MkBtn(AOwner, '', 'pencil', bkLight, @OpClick);
  BtnRen.Hint := _('Đổi tên (F2)');
  BtnRen.Tag := 2;
  BtnDel := MkBtn(AOwner, '', 'trash-2', bkLight, @OpClick);
  BtnDel.Hint := _('Xoá (Delete)');
  BtnDel.Tag := 3;
  BtnNew.ShowHint := True; BtnRen.ShowHint := True; BtnDel.ShowHint := True;
  BtnNew.IconOnly := True; BtnRen.IconOnly := True; BtnDel.IconOnly := True;
  Menu := TPopupMenu.Create(AOwner);
  MiXfer := TMenuItem.Create(Menu);
  Menu.Items.Add(MiXfer);
  Menu.Items.Add(NewLine);
  Menu.Items.Add(NewItem(_('Thư mục mới'), 0, False, True, @OpClick, 0, ''));
  Menu.Items[Menu.Items.Count - 1].Tag := 1;
  Menu.Items.Add(NewItem(_('Đổi tên'), 0, False, True, @OpClick, 0, ''));
  Menu.Items[Menu.Items.Count - 1].Tag := 2;
  Menu.Items.Add(NewItem(_('Xoá'), 0, False, True, @OpClick, 0, ''));
  Menu.Items[Menu.Items.Count - 1].Tag := 3;
  Menu.Items.Add(NewLine);
  Menu.Items.Add(NewItem(_('Làm mới'), 0, False, True, @RefreshClick, 0, ''));
  Lv := TListView.Create(AOwner);
  Lv.Parent := AOwner;
  Lv.ViewStyle := vsReport;
  // biểu tượng ổ đĩa / thư mục / tệp (không ghép ký tự Unicode vào tên – xem scripts/check-literals.py)
  Lv.SmallImages := MakeImageList(AOwner, S(16));
  AddIconToList(Lv.SmallImages, 'folder-open', 'D');   // 0
  AddIconToList(Lv.SmallImages, 'file-text', 'D');     // 1
  AddIconToList(Lv.SmallImages, 'hard-drive', 'D');    // 2
  Lv.ReadOnly := True;
  Lv.RowSelect := True;
  Lv.MultiSelect := True;
  Lv.OnDblClick := @Dbl;
  Lv.OnKeyDown := @LvKey;
  Lv.PopupMenu := Menu;
  c := Lv.Columns.Add; c.Caption := _('Tên'); c.Width := S(220);
  c := Lv.Columns.Add; c.Caption := _('Dung lượng'); c.Width := S(90); c.Alignment := taRightJustify;
  c := Lv.Columns.Add; c.Caption := _('Ngày sửa'); c.Width := S(130);
end;

procedure TFilePane.Place(X, Y, W, H: Integer);
begin
  Title.SetBounds(X, Y, W, S(20));
  Y := Y + S(24);
  BtnUp.SetBounds(X, Y, S(36), BtnUp.Height);
  BtnRefresh.SetBounds(X + W - S(36), Y, S(36), BtnRefresh.Height);
  BtnDel.SetBounds(BtnRefresh.Left - S(40), Y, S(36), BtnDel.Height);
  BtnRen.SetBounds(BtnDel.Left - S(40), Y, S(36), BtnRen.Height);
  BtnNew.SetBounds(BtnRen.Left - S(40), Y, S(36), BtnNew.Height);
  EPath.SetBounds(X + S(42), Y + (BtnUp.Height - S(26)) div 2, Max(S(60), BtnNew.Left - S(6) - X - S(42)), S(26));
  Y := Y + BtnUp.Height + S(6);
  Lv.SetBounds(X, Y, W, Max(S(80), H - (Y - Title.Top)));
end;

procedure TFilePane.UpClick(Sender: TObject);
begin
  FNav(Parent);
end;

procedure TFilePane.RefreshClick(Sender: TObject);
begin
  FNav(Path);
end;

procedure TFilePane.PathKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    FNav(Trim(EPath.Text));
  end;
end;

procedure TFilePane.OpClick(Sender: TObject);
begin
  if not Assigned(OnOp) then
    Exit;
  case (Sender as TComponent).Tag of
    1: OnOp(Self, 'mkdir');   {noi18n}
    2: OnOp(Self, 'ren');   {noi18n}
    3: OnOp(Self, 'del');   {noi18n}
  end;
end;

procedure TFilePane.LvKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if not Assigned(OnOp) then
    Exit;
  if Key = VK_DELETE then
    OnOp(Self, 'del')   {noi18n}
  else if Key = VK_F2 then
    OnOp(Self, 'ren')   {noi18n}
  else if (Key = VK_N) and (ssCtrl in Shift) and (ssShift in Shift) then
    OnOp(Self, 'mkdir')   {noi18n}
  else if Key = VK_F5 then
    RefreshClick(nil)
  else if Key = VK_BACK then
    UpClick(nil)
  else
    Exit;
  Key := 0;
end;

function TFilePane.Join(const Name: string): string;
begin
  if Path = '' then
    Exit(Name);   // gốc Windows: tên ổ "C:\"
  if (Path[Length(Path)] = '/') or (Path[Length(Path)] = '\') then
    Result := Path + Name
  else if Pos('\', Path) > 0 then
    Result := Path + '\' + Name
  else
    Result := Path + '/' + Name;
end;

procedure TFilePane.Dbl(Sender: TObject);
var
  it: TListItem;
begin
  it := Lv.Selected;
  if it = nil then
    Exit;
  if it.Data <> nil then
    FNav(Join(it.Caption))
  else if Assigned(OnFileDbl) then
    OnFileDbl(Self);
end;

function TFilePane.Selected: TStringList;
var
  i: Integer;
begin
  Result := TStringList.Create;
  for i := 0 to Lv.Items.Count - 1 do
    if Lv.Items[i].Selected and (Lv.Items[i].ImageIndex <> 2) then   // không gửi cả ổ đĩa
      Result.Add(Join(Lv.Items[i].Caption));
end;

function TFilePane.ShowJson(const Json: string): string;
var
  d: TJSONData;
  o, e: TJSONObject;
  a: TJSONArray;
  i: Integer;
  it: TListItem;
  dirs, files: TList;
  nm: string;
begin
  Result := '';
  try
    d := GetJSON(AsUtf8(Json));
  except
    Exit;
  end;
  try
    if not (d is TJSONObject) then
      Exit;
    o := TJSONObject(d);
    if o.Get('err', '') = 'perm' then   {noi18n}
      Exit(_('Máy kia chưa cho quyền điều khiển – không xem / lấy tệp được.'));
    Result := o.Get('err', '');
    Path := o.Get('path', '');
    Parent := o.Get('parent', '');
    EPath.Text := Path;
    BtnUp.Enabled := (Path <> '') and (Parent <> Path);
    Lv.Items.BeginUpdate;
    try
      Lv.Items.Clear;
      a := o.Get('items', TJSONArray(nil));
      if a = nil then
        Exit;
      dirs := TList.Create;
      files := TList.Create;
      try
        for i := 0 to a.Count - 1 do
          if a.Items[i] is TJSONObject then
            if TJSONObject(a.Items[i]).Get('d', False) then
              dirs.Add(a.Items[i])
            else
              files.Add(a.Items[i]);
        for i := 0 to dirs.Count + files.Count - 1 do
        begin
          if i < dirs.Count then e := TJSONObject(dirs[i]) else e := TJSONObject(files[i - dirs.Count]);
          nm := e.Get('n', '');
          it := Lv.Items.Add;
          it.Caption := nm;
          if e.Get('d', False) then
          begin
            if (Length(nm) <= 3) and (Pos(':', nm) = 2) then
              it.ImageIndex := 2
            else
              it.ImageIndex := 0;
            it.SubItems.Add('');
            it.Data := Pointer(1);
          end
          else
          begin
            it.ImageIndex := 1;
            it.SubItems.Add(HumanBytes(e.Get('s', Int64(0))));
            it.Data := nil;
          end;
          it.SubItems.Add(e.Get('t', ''));
        end;
      finally
        dirs.Free;
        files.Free;
      end;
    finally
      Lv.Items.EndUpdate;
    end;
  finally
    d.Free;
  end;
end;

{ ---------------- TFilesForm ---------------- }

function TFilesForm.Bt(const Cap, Ic: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := MkBtn(Self, Cap, Ic, K, Ev);
end;

constructor TFilesForm.CreateFor(AOwner: TComponent; AClient: TRemoteClient; const Title: string);
var
  c: TListColumn;
begin
  inherited CreateNew(AOwner);
  FClient := AClient;
  Caption := Format(_('Tệp – %s'), [Title]);
  Width := Min(S(1100), Screen.WorkAreaWidth - S(40));
  Height := Min(S(720), Screen.WorkAreaHeight - S(40));
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  AllowDropFiles := True;
  OnDropFiles := @DropFiles;
  OnClose := @FormClose;
  PL := TFilePane.Create(Self, _('Máy này'), @NavLocal);
  PR := TFilePane.Create(Self, Format(_('Máy kia – %s'), [Title]), @NavRemote);
  PL.OnFileDbl := @SendClick;
  PR.OnFileDbl := @GetClick;
  PL.OnOp := @DoOp;
  PR.OnOp := @DoOp;
  PL.MiXfer.Caption := _('Gửi sang máy kia');
  PL.MiXfer.OnClick := @SendClick;
  PR.MiXfer.Caption := _('Lấy về máy này');
  PR.MiXfer.OnClick := @GetClick;
  BtnSend := Bt(_('Gửi sang máy kia'), 'arrow-right', bkPrimary, @SendClick);
  BtnSend.Hint := _('Gửi tệp / thư mục đang chọn ở cột Máy này vào thư mục đang mở ở cột Máy kia');
  BtnSend.ShowHint := True;
  BtnGet := Bt(_('Lấy về máy này'), 'arrow-left', bkPrimary, @GetClick);
  BtnGet.Hint := _('Lấy tệp / thư mục đang chọn ở cột Máy kia về thư mục đang mở ở cột Máy này');
  BtnGet.ShowHint := True;
  BtnOpen := Bt(_('Mở thư mục'), 'folder-open', bkLight, @OpenClick);
  LHint := TLabel.Create(Self);
  LHint.Parent := Self;
  LHint.ShowAccelChar := False;
  LHint.Font.Color := ClrMuted;
  LHint.Caption := _('Bấm đúp tệp để chuyển ngay · kéo thả từ Explorer để gửi');
  LvXfer := TListView.Create(Self);
  LvXfer.Parent := Self;
  LvXfer.ViewStyle := vsReport;
  LvXfer.ReadOnly := True;
  LvXfer.RowSelect := True;
  c := LvXfer.Columns.Add; c.Caption := _('Tệp'); c.Width := S(300);
  c := LvXfer.Columns.Add; c.Caption := _('Chiều'); c.Width := S(80);
  c := LvXfer.Columns.Add; c.Caption := _('Tiến độ'); c.Width := S(180);
  c := LvXfer.Columns.Add; c.Caption := _('Lưu ở'); c.Width := S(420);
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 300;
  FTimer.OnTimer := @Tick;
  FTimer.Enabled := True;
  if LastLocalDir = '' then
    LastLocalDir := DefaultRecvDir(False);
  if not DirectoryExists(LastLocalDir) then
    LastLocalDir := ExtractFileDir(ExcludeTrailingPathDelimiter(LastLocalDir));
  NavLocal(LastLocalDir);
  FClient.RequestList('');
end;

procedure TFilesForm.Detach;
begin
  FClient := nil;
  FTimer.Enabled := False;
  LHint.Caption := _('Phiên đã đóng.');
end;

procedure TFilesForm.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caHide;
end;

procedure TFilesForm.NavLocal(const P: string);
var
  e: string;
begin
  e := PL.ShowJson(DirListJson(P, ''));
  if PL.Path <> '' then
    LastLocalDir := PL.Path;
  if e <> '' then
    LHint.Caption := e;
end;

procedure TFilesForm.NavRemote(const P: string);
begin
  if FClient <> nil then
    FClient.RequestList(P);
end;

procedure TFilesForm.Tick(Sender: TObject);
var
  js, dir, prog, e: string;
  xs: TXferItems;
  i, w, h, half, y0, ph: Integer;
  it: TListItem;
begin
  // bố cục theo kích thước cửa sổ: hai cột trên (≈ 60%), hàng nút, danh sách lượt truyền
  w := ClientWidth;
  h := ClientHeight;
  half := (w - S(36)) div 2;
  ph := Max(S(160), (h - S(24)) * 58 div 100);
  PL.Place(S(12), S(10), half, ph);
  PR.Place(S(24) + half, S(10), w - S(36) - half, ph);
  y0 := S(10) + ph + S(8);
  BtnSend.SetBounds(S(12) + half - BtnSend.Width, y0, BtnSend.Width, BtnSend.Height);
  BtnGet.SetBounds(S(24) + half, y0, BtnGet.Width, BtnGet.Height);
  BtnOpen.SetBounds(S(12), y0, BtnOpen.Width, BtnOpen.Height);
  if BtnOpen.Left + BtnOpen.Width + S(6) > BtnSend.Left then
    BtnOpen.Visible := False
  else
    BtnOpen.Visible := True;
  LHint.SetBounds(BtnGet.Left + BtnGet.Width + S(12), y0 + S(8), Max(S(60), w - BtnGet.Left - BtnGet.Width - S(24)), S(20));
  LvXfer.SetBounds(S(12), y0 + BtnSend.Height + S(8), w - S(24), Max(S(60), h - y0 - BtnSend.Height - S(20)));
  if FClient = nil then
    Exit;
  if not FCapsShown and (FClient.State = csActive) then
  begin
    FCapsShown := True;
    if not FListed then
      FClient.RequestList(PR.Path);   // mở cửa sổ khi phiên chưa vào hẳn → hỏi lại
    if not FClient.HasCap('fops') then
    begin
      PR.BtnNew.Visible := False;
      PR.BtnRen.Visible := False;
      PR.BtnDel.Visible := False;
    end;
    if not FClient.HasCap('fdir') then
      LHint.Caption := _('Máy kia dùng tDesKit bản cũ: tệp gửi đi lưu ở Tải về\tDesKit bên đó, chỉ lấy về được tệp lẻ.');
  end;
  // kết quả thao tác trên máy kia → báo lỗi nếu có, rồi nạp lại thư mục
  while FClient.PopOp(js) do
    try
      with TJSONObject(GetJSON(AsUtf8(js))) do
      try
        if not Get('ok', False) then
        begin
          if Get('err', '') = 'perm' then   {noi18n}
            LHint.Caption := _('Máy kia chưa cho quyền điều khiển – không xem / lấy tệp được.')
          else
            LHint.Caption := _('Máy kia:') + ' ' + Get('err', '');
        end
        else if Get('trash', False) then
          LHint.Caption := _('Đã chuyển vào Thùng rác của máy kia.');
      finally
        Free;
      end;
    except
    end;
  if FClient.PopList(js) then
  begin
    FListed := True;
    e := PR.ShowJson(js);
    if e <> '' then
      LHint.Caption := e;
  end;
  xs := FClient.Transfers;
  LvXfer.Items.BeginUpdate;
  try
    while LvXfer.Items.Count > Length(xs) do
      LvXfer.Items.Delete(LvXfer.Items.Count - 1);
    for i := 0 to High(xs) do
    begin
      if i < LvXfer.Items.Count then
        it := LvXfer.Items[i]
      else
      begin
        it := LvXfer.Items.Add;
        it.SubItems.Add('');
        it.SubItems.Add('');
        it.SubItems.Add('');
      end;
      if xs[i].Upload then dir := _('gửi đi') else dir := _('nhận về');
      case xs[i].State of
        1: prog := _('xong') + ' · ' + HumanBytes(xs[i].Size);
        2: prog := _('lỗi') + IfThen(xs[i].Err <> '', ': ' + xs[i].Err, '');
      else
        if xs[i].Size > 0 then
          prog := IntToStr(Round(xs[i].Done * 100 / xs[i].Size)) + '% · ' + HumanBytes(xs[i].Done) + ' / ' + HumanBytes(xs[i].Size)
        else
          prog := _('đang chờ');
      end;
      if it.Caption <> xs[i].Name then it.Caption := xs[i].Name;
      if it.SubItems[0] <> dir then it.SubItems[0] := dir;
      if it.SubItems[1] <> prog then it.SubItems[1] := prog;
      if it.SubItems[2] <> xs[i].Path then it.SubItems[2] := xs[i].Path;
    end;
  finally
    LvXfer.Items.EndUpdate;
  end;
end;

procedure TFilesForm.GetClick(Sender: TObject);
var
  L: TStringList;
begin
  if FClient = nil then
    Exit;
  L := PR.Selected;
  try
    if L.Count = 0 then
    begin
      LHint.Caption := _('Chọn tệp hoặc thư mục ở cột Máy kia.');
      Exit;
    end;
    FClient.RequestItems(L, PL.Path);
    LHint.Caption := Format(_('Đang lấy %d mục về %s'), [L.Count, IfThen(FClient.HasCap('fdir'), PL.Path, FClient.RecvDir)]);
  finally
    L.Free;
  end;
end;

procedure TFilesForm.SendClick(Sender: TObject);
var
  L: TStringList;
begin
  if FClient = nil then
    Exit;
  L := PL.Selected;
  try
    if L.Count = 0 then
    begin
      LHint.Caption := _('Chọn tệp hoặc thư mục ở cột Máy này.');
      Exit;
    end;
    FClient.SendItems(L, PR.Path);
    LHint.Caption := Format(_('Đang gửi %d mục sang %s'), [L.Count, IfThen(FClient.HasCap('fdir') and (PR.Path <> ''), PR.Path, _('Tải về\tDesKit của máy kia'))]);
  finally
    L.Free;
  end;
end;

{ thư mục mới · đổi tên · xoá – cột Máy này làm ngay trên máy này, cột Máy kia gửi M_FILE_OP (máy kia tự kiểm quyền / phạm vi) }
procedure TFilesForm.DoOp(Pane: TFilePane; const Op: string);
var
  L: TStringList;
  nm, e, base: string;
  i, bad, trashed: Integer;
  tr: Boolean;
begin
  if (Pane = PR) and ((FClient = nil) or not FClient.HasCap('fops')) then
    Exit;
  if (Pane.Path = '') and (Op = 'mkdir') then   {noi18n}
  begin
    LHint.Caption := _('Mở một thư mục trước.');
    Exit;
  end;
  L := Pane.Selected;
  try
    if Op = 'mkdir' then   {noi18n}
    begin
      nm := _('Thư mục mới');
      if not AskText(_('Thư mục mới'), _('Tên thư mục:'), nm) or (Trim(nm) = '') then
        Exit;
      if Pane = PL then
      begin
        if not XferFileOp('mkdir', Pane.Path, nm, '', False, e, tr) then   {noi18n}
          LHint.Caption := e;
        NavLocal(Pane.Path);
      end
      else
      begin
        FClient.FileOp('mkdir', Pane.Path, nm);   {noi18n}
        FClient.RequestList(Pane.Path);
      end;
    end
    else if Op = 'ren' then   {noi18n}
    begin
      if L.Count <> 1 then
      begin
        LHint.Caption := _('Chọn đúng một mục để đổi tên.');
        Exit;
      end;
      base := ExtractFileName(ExcludeTrailingPathDelimiter(L[0]));
      nm := base;
      if not AskText(_('Đổi tên'), _('Tên mới:'), nm) or (Trim(nm) = '') or (nm = base) then
        Exit;
      if Pane = PL then
      begin
        if not XferFileOp('ren', L[0], nm, '', False, e, tr) then   {noi18n}
          LHint.Caption := e;
        NavLocal(Pane.Path);
      end
      else
      begin
        FClient.FileOp('ren', L[0], nm);   {noi18n}
        FClient.RequestList(Pane.Path);
      end;
    end
    else if Op = 'del' then   {noi18n}
    begin
      if L.Count = 0 then
      begin
        LHint.Caption := _('Chọn tệp hoặc thư mục cần xoá.');
        Exit;
      end;
      if L.Count = 1 then
        e := ExtractFileName(ExcludeTrailingPathDelimiter(L[0]))
      else
        e := Format(_('%d mục'), [L.Count]);
      if Pane = PL then
        nm := Format(_('Xoá %s trên máy này?'), [e])
      else
        nm := Format(_('Xoá %s trên máy kia?'), [e]);
      nm := nm + LineEnding + _('Thư mục bị xoá cả nội dung bên trong. Windows: vào Thùng rác (khôi phục được); Linux / chế độ dịch vụ: xoá hẳn.');
      if MessageDlg(_('Xoá'), nm, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;
      bad := 0;
      trashed := 0;
      for i := 0 to L.Count - 1 do
        if Pane = PL then
        begin
          if not XferFileOp('del', L[i], '', '', True, e, tr) then   {noi18n}
          begin
            Inc(bad);
            LHint.Caption := e;
          end
          else if tr then
            Inc(trashed);
        end
        else
          FClient.FileOp('del', L[i], '');   {noi18n}
      if Pane = PL then
      begin
        if (bad = 0) and (trashed > 0) then
          LHint.Caption := _('Đã chuyển vào Thùng rác.');
        NavLocal(Pane.Path);
      end
      else
        FClient.RequestList(Pane.Path);
    end;
  finally
    L.Free;
  end;
end;

procedure TFilesForm.DropFiles(Sender: TObject; const FileNames: array of string);
var
  L: TStringList;
  i: Integer;
begin
  if FClient = nil then
    Exit;
  L := TStringList.Create;
  try
    for i := 0 to High(FileNames) do
      if FileExists(FileNames[i]) or DirectoryExists(FileNames[i]) then
        L.Add(FileNames[i]);
    FClient.SendItems(L, PR.Path);
  finally
    L.Free;
  end;
end;

procedure TFilesForm.OpenClick(Sender: TObject);
begin
  if PL.Path <> '' then
    OpenInShell(PL.Path);
end;

end.

{ tDesKit – cửa sổ **Tệp** của một phiên (SHARE › truyền tệp): trên là thư mục máy kia (duyệt, lên cấp, làm mới, Lấy về),
  dưới là danh sách lượt truyền (tên, chiều, tiến độ, nơi lưu). Gửi tệp: nút Gửi tệp… hoặc kéo thả tệp vào cửa sổ này / cửa sổ phiên.
  Tệp lấy về lưu ở Tải về\tDesKit của máy này; tệp gửi đi lưu ở Tải về\tDesKit của máy kia. Giao diện hỏi trạng thái theo bộ đếm giờ. }
unit tdk_filesform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, ComCtrls, Dialogs, LCLType,
  tdk_ui, tdk_client;

type
  TFilesForm = class(TForm)
  private
    FClient: TRemoteClient;
    FPath, FParent: string;
    EPath: TEdit;
    LvRemote: TListView;
    LvXfer: TListView;
    LHint: TLabel;
    BtnUp, BtnRefresh, BtnGet, BtnSend, BtnOpen: TTdkButton;
    FTimer: TTimer;
    procedure Tick(Sender: TObject);
    procedure UpClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure GetClick(Sender: TObject);
    procedure SendClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure RemoteDbl(Sender: TObject);
    procedure PathKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DropFiles(Sender: TObject; const FileNames: array of string);
    procedure ShowList(const Json: string);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    function Bt(const Cap, Ic: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
  public
    constructor CreateFor(AOwner: TComponent; AClient: TRemoteClient; const Title: string);
    procedure Detach;
  end;

implementation

uses
  StrUtils, fpjson, jsonparser, tdk_brand, tdk_i18n, tdk_sys, tdk_xfer, tdk_proto;

function TFilesForm.Bt(const Cap, Ic: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := Self;
  Result.Kind := K;
  Result.Icon := Ic;
  Result.Caption := Cap;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

constructor TFilesForm.CreateFor(AOwner: TComponent; AClient: TRemoteClient; const Title: string);
var
  c: TListColumn;
  y: Integer;
begin
  inherited CreateNew(AOwner);
  FClient := AClient;
  Caption := Format(_('Tệp – %s'), [Title]);
  Width := Min(S(820), Screen.WorkAreaWidth - S(40));
  Height := Min(S(620), Screen.WorkAreaHeight - S(40));
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  AllowDropFiles := True;
  OnDropFiles := @DropFiles;
  OnClose := @FormClose;
  y := S(12);
  BtnUp := Bt('', 'arrow-up', bkLight, @UpClick);
  BtnUp.Hint := _('Lên thư mục cha');
  BtnUp.ShowHint := True;
  BtnUp.IconOnly := True;
  BtnUp.SetBounds(S(12), y, S(40), BtnUp.Height);
  EPath := TEdit.Create(Self);
  EPath.Parent := Self;
  EPath.OnKeyDown := @PathKey;
  EPath.SetBounds(S(58), y + S(4), S(400), S(26));
  BtnRefresh := Bt(_('Làm mới'), 'refresh-cw', bkLight, @RefreshClick);
  BtnGet := Bt(_('Lấy về máy này'), 'download', bkPrimary, @GetClick);
  LvRemote := TListView.Create(Self);
  LvRemote.Parent := Self;
  LvRemote.ViewStyle := vsReport;
  // biểu tượng ổ đĩa / thư mục / tệp (không dùng ký tự Unicode trong tên – dễ vỡ mã trang trên Windows)
  LvRemote.SmallImages := MakeImageList(Self, S(16));
  AddIconToList(LvRemote.SmallImages, 'folder-open', 'D');   // 0
  AddIconToList(LvRemote.SmallImages, 'file-text', 'D');     // 1
  AddIconToList(LvRemote.SmallImages, 'hard-drive', 'D');    // 2
  LvRemote.ReadOnly := True;
  LvRemote.RowSelect := True;
  LvRemote.MultiSelect := True;
  LvRemote.OnDblClick := @RemoteDbl;
  c := LvRemote.Columns.Add; c.Caption := _('Tên'); c.Width := S(380);
  c := LvRemote.Columns.Add; c.Caption := _('Dung lượng'); c.Width := S(110); c.Alignment := taRightJustify;
  c := LvRemote.Columns.Add; c.Caption := _('Ngày sửa'); c.Width := S(150);
  BtnSend := Bt(_('Gửi tệp sang máy kia…'), 'send', bkLight, @SendClick);
  BtnOpen := Bt(_('Mở thư mục nhận'), 'folder-open', bkLight, @OpenClick);
  LHint := TLabel.Create(Self);
  LHint.Parent := Self;
  LHint.ShowAccelChar := False;
  LHint.Font.Color := ClrMuted;
  LHint.Caption := _('Kéo thả tệp vào đây để gửi · tệp gửi đi lưu ở Tải về\tDesKit của máy kia');
  LvXfer := TListView.Create(Self);
  LvXfer.Parent := Self;
  LvXfer.ViewStyle := vsReport;
  LvXfer.ReadOnly := True;
  LvXfer.RowSelect := True;
  c := LvXfer.Columns.Add; c.Caption := _('Tệp'); c.Width := S(240);
  c := LvXfer.Columns.Add; c.Caption := _('Chiều'); c.Width := S(80);
  c := LvXfer.Columns.Add; c.Caption := _('Tiến độ'); c.Width := S(150);
  c := LvXfer.Columns.Add; c.Caption := _('Lưu ở'); c.Width := S(300);
  OnResize := nil;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 300;
  FTimer.OnTimer := @Tick;
  FTimer.Enabled := True;
  FPath := '';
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

procedure TFilesForm.Tick(Sender: TObject);
var
  js, dir, prog: string;
  xs: TXferItems;
  i, w, h: Integer;
  it: TListItem;
begin
  // bố cục theo kích thước cửa sổ
  w := ClientWidth;
  h := ClientHeight;
  BtnGet.SetBounds(w - S(12) - BtnGet.Width, S(12), BtnGet.Width, BtnGet.Height);
  BtnRefresh.SetBounds(BtnGet.Left - S(6) - BtnRefresh.Width, S(12), BtnRefresh.Width, BtnRefresh.Height);
  EPath.Width := Max(S(120), BtnRefresh.Left - S(6) - EPath.Left);
  LvRemote.SetBounds(S(12), S(56), w - S(24), Max(S(120), (h - S(56)) * 55 div 100));
  BtnSend.SetBounds(S(12), LvRemote.Top + LvRemote.Height + S(8), BtnSend.Width, BtnSend.Height);
  BtnOpen.SetBounds(BtnSend.Left + BtnSend.Width + S(6), BtnSend.Top, BtnOpen.Width, BtnOpen.Height);
  LHint.SetBounds(BtnOpen.Left + BtnOpen.Width + S(12), BtnSend.Top + S(8), Max(S(60), w - BtnOpen.Left - BtnOpen.Width - S(24)), S(20));
  LvXfer.SetBounds(S(12), BtnSend.Top + BtnSend.Height + S(8), w - S(24), Max(S(60), h - BtnSend.Top - BtnSend.Height - S(20)));
  if FClient = nil then
    Exit;
  if FClient.PopList(js) then
    ShowList(js);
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
          prog := '…';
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

procedure TFilesForm.ShowList(const Json: string);
var
  d: TJSONData;
  o, e: TJSONObject;
  a: TJSONArray;
  i: Integer;
  it: TListItem;
  dirs, files: TList;
begin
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
    begin
      LHint.Caption := _('Máy kia chưa cho quyền điều khiển – không xem / lấy tệp được.');
      Exit;
    end;
    if o.Get('err', '') <> '' then
      LHint.Caption := o.Get('err', '');
    FPath := o.Get('path', '');
    FParent := o.Get('parent', '');
    EPath.Text := FPath;
    BtnUp.Enabled := (FPath <> '') and (FParent <> FPath);
    LvRemote.Items.BeginUpdate;
    try
      LvRemote.Items.Clear;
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
          it := LvRemote.Items.Add;
          if e.Get('d', False) then
          begin
            it.Caption := e.Get('n', '');
            if (Length(it.Caption) <= 3) and (Pos(':', it.Caption) = 2) then
              it.ImageIndex := 2
            else
              it.ImageIndex := 0;
            it.SubItems.Add('');
            it.Data := Pointer(1);
          end
          else
          begin
            it.Caption := e.Get('n', '');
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
      LvRemote.Items.EndUpdate;
    end;
  finally
    d.Free;
  end;
end;

function JoinRemote(const Dir, Name: string): string;
begin
  if Dir = '' then
    Exit(Name);   // gốc Windows: tên ổ "C:\"
  if (Dir[Length(Dir)] = '/') or (Dir[Length(Dir)] = '\') then
    Result := Dir + Name
  else if Pos('\', Dir) > 0 then
    Result := Dir + '\' + Name
  else
    Result := Dir + '/' + Name;
end;

function ItemName(it: TListItem): string;
begin
  Result := it.Caption;
end;

procedure TFilesForm.RemoteDbl(Sender: TObject);
var
  it: TListItem;
begin
  it := LvRemote.Selected;
  if (it = nil) or (FClient = nil) then
    Exit;
  if it.Data <> nil then
    FClient.RequestList(JoinRemote(FPath, ItemName(it)))
  else
    GetClick(nil);
end;

procedure TFilesForm.UpClick(Sender: TObject);
begin
  if FClient <> nil then
    FClient.RequestList(FParent);
end;

procedure TFilesForm.RefreshClick(Sender: TObject);
begin
  if FClient <> nil then
    FClient.RequestList(FPath);
end;

procedure TFilesForm.PathKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (FClient <> nil) then
  begin
    Key := 0;
    FClient.RequestList(EPath.Text);
  end;
end;

procedure TFilesForm.GetClick(Sender: TObject);
var
  i, n: Integer;
begin
  if FClient = nil then
    Exit;
  n := 0;
  for i := 0 to LvRemote.Items.Count - 1 do
    if LvRemote.Items[i].Selected and (LvRemote.Items[i].Data = nil) then
    begin
      FClient.RequestFile(JoinRemote(FPath, ItemName(LvRemote.Items[i])));
      Inc(n);
    end;
  if n = 0 then
    LHint.Caption := _('Chọn tệp (không phải thư mục) để lấy về.')
  else
    LHint.Caption := Format(_('Đang lấy %d tệp về %s'), [n, FClient.RecvDir]);
end;

procedure TFilesForm.SendClick(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  if FClient = nil then
    Exit;
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Title := _('Gửi tệp sang máy kia');
    dlg.Options := dlg.Options + [ofAllowMultiSelect, ofFileMustExist];
    if dlg.Execute then
      FClient.SendFiles(dlg.Files);
  finally
    dlg.Free;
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
      if FileExists(FileNames[i]) then
        L.Add(FileNames[i]);
    FClient.SendFiles(L);
  finally
    L.Free;
  end;
end;

procedure TFilesForm.OpenClick(Sender: TObject);
begin
  if FClient <> nil then
  begin
    ForceDirectories(FClient.RecvDir);
    OpenInShell(FClient.RecvDir);
  end;
end;

end.

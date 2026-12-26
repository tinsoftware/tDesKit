unit tdk_batchform;

{ Cửa sổ "Gửi tệp tới nhiều máy": chọn máy (máy đã tin có mật khẩu cố định đã lưu), chọn tệp / thư mục (nút hoặc kéo thả),
  thư mục đích bên máy kia (để trống = Tải về\tDesKit), bấm Gửi → mỗi máy một dòng tiến độ (tdk_batch). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, StdCtrls, ExtCtrls, ComCtrls, CheckLst, Dialogs, tdk_ui, tdk_batch;

type
  TBatchForm = class(TForm)
  private
    FTargets: TBatchTargets;
    FJobs: array of TBatchJob;
    LstMachines: TCheckListBox;
    LstItems: TListBox;
    EDir: TEdit;
    LvProg: TListView;
    BtnAll, BtnFile, BtnFolder, BtnDrop, BtnSend: TTdkButton;
    LInfo, LblM, LblI, LblD, LblP: TLabel;
    FTimer: TTimer;
    procedure Fill;
    procedure AllClick(Sender: TObject);
    procedure FileClick(Sender: TObject);
    procedure FolderClick(Sender: TObject);
    procedure DropClick(Sender: TObject);
    procedure SendClick(Sender: TObject);
    procedure DoTick(Sender: TObject);
    procedure DoDrop(Sender: TObject; const FileNames: array of string);
    procedure DoResize(Sender: TObject);
    procedure FreeJobs;
    procedure AddItem(const P: string);
  public
    constructor CreateBatch(AOwner: TComponent);
    destructor Destroy; override;
  end;

procedure ShowBatchSend;

implementation

uses
  tdk_i18n;

var
  GBatch: TBatchForm = nil;

procedure ShowBatchSend;
begin
  if GBatch = nil then
    GBatch := TBatchForm.CreateBatch(Application)
  else if Length(GBatch.FJobs) = 0 then
    GBatch.Fill;
  GBatch.Show;
  GBatch.BringToFront;
end;

function Lbl(AOwner: TWinControl; const T: string; Bold: Boolean): TLabel;
begin
  Result := TLabel.Create(AOwner);
  Result.Parent := AOwner;
  Result.Caption := T;
  if Bold then
    Result.Font.Style := [fsBold];
end;

function Btn(AOwner: TWinControl; const Cap, Ico: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(AOwner);
  Result.Parent := AOwner;
  Result.Kind := K;
  Result.Icon := Ico;
  Result.Caption := Cap;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

constructor TBatchForm.CreateBatch(AOwner: TComponent);
var
  c: TListColumn;
begin
  inherited CreateNew(AOwner);
  Caption := _('Gửi tệp tới nhiều máy');
  Width := Min(S(980), Screen.WorkAreaWidth - S(40));
  Height := Min(S(660), Screen.WorkAreaHeight - S(40));
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  AllowDropFiles := True;
  OnDropFiles := @DoDrop;
  OnResize := @DoResize;
  LInfo := Lbl(Self, _('Gửi cùng tệp / thư mục tới nhiều máy một lúc. Chỉ hiện máy đã tin có lưu mật khẩu cố định; máy kia vẫn hiện dải báo trong lúc nhận.'), False);
  LInfo.Font.Color := ClrMuted;
  LInfo.WordWrap := True;
  LInfo.AutoSize := False;
  LblM := Lbl(Self, _('Gửi tới máy'), True);
  LblI := Lbl(Self, _('Tệp và thư mục cần gửi (kéo thả vào đây được)'), True);
  LblD := Lbl(Self, _('Thư mục đích trên máy kia'), True);
  LblP := Lbl(Self, _('Tiến độ'), True);
  LstMachines := TCheckListBox.Create(Self);
  LstMachines.Parent := Self;
  BtnAll := Btn(Self, _('Chọn tất cả'), 'list-checks', bkLight, @AllClick);
  LstItems := TListBox.Create(Self);
  LstItems.Parent := Self;
  LstItems.MultiSelect := True;
  BtnFile := Btn(Self, _('Thêm tệp…'), 'file-plus', bkLight, @FileClick);
  BtnFolder := Btn(Self, _('Thêm thư mục…'), 'folder-plus', bkLight, @FolderClick);
  BtnDrop := Btn(Self, _('Bỏ khỏi danh sách'), 'x', bkLight, @DropClick);
  EDir := TEdit.Create(Self);
  EDir.Parent := Self;
  EDir.TextHint := _('để trống = Tải về\tDesKit trên từng máy');
  LvProg := TListView.Create(Self);
  LvProg.Parent := Self;
  LvProg.ViewStyle := vsReport;
  LvProg.ReadOnly := True;
  LvProg.RowSelect := True;
  c := LvProg.Columns.Add;
  c.Caption := _('Máy');
  c.Width := S(220);
  c := LvProg.Columns.Add;
  c.Caption := _('Trạng thái');
  c.Width := S(600);
  BtnSend := Btn(Self, _('Gửi'), 'send', bkPrimary, @SendClick);
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 250;
  FTimer.Enabled := False;
  FTimer.OnTimer := @DoTick;
  Fill;
  DoResize(nil);
end;

destructor TBatchForm.Destroy;
begin
  FTimer.Enabled := False;
  FreeJobs;
  if GBatch = Self then
    GBatch := nil;
  inherited Destroy;
end;

procedure TBatchForm.FreeJobs;
var
  i: Integer;
begin
  for i := 0 to High(FJobs) do
    FJobs[i].Free;
  FJobs := nil;
end;

procedure TBatchForm.DoResize(Sender: TObject);
var
  m, lw, x, y, bh, h, top2: Integer;
begin
  m := S(16);
  lw := S(300);
  bh := BtnFile.Height;
  LInfo.SetBounds(m, m, ClientWidth - 2 * m, S(36));
  y := m + S(44);
  x := m + lw + S(20);
  h := Max(S(120), ClientHeight * 45 div 100 - y);
  // trái: máy + Chọn tất cả
  LblM.SetBounds(m, y, lw, S(20));
  LstMachines.SetBounds(m, y + S(24), lw, h);
  BtnAll.SetBounds(m, LstMachines.Top + h + S(6), BtnAll.Width, bh);
  // phải: tệp + nút + thư mục đích
  LblI.SetBounds(x, y, ClientWidth - x - m, S(20));
  LstItems.SetBounds(x, y + S(24), ClientWidth - x - m, h);
  BtnFile.SetBounds(x, LstItems.Top + h + S(6), BtnFile.Width, bh);
  BtnFolder.SetBounds(BtnFile.Left + BtnFile.Width + S(6), BtnFile.Top, BtnFolder.Width, bh);
  BtnDrop.SetBounds(BtnFolder.Left + BtnFolder.Width + S(6), BtnFile.Top, BtnDrop.Width, bh);
  top2 := BtnFile.Top + bh + S(14);
  LblD.SetBounds(x, top2 + S(4), S(220), S(20));
  EDir.SetBounds(x + S(220), top2, ClientWidth - x - S(220) - m, S(28));
  // dưới: tiến độ + Gửi
  y := top2 + S(44);
  LblP.SetBounds(m, y, S(200), S(20));
  LvProg.SetBounds(m, y + S(24), ClientWidth - 2 * m, Max(S(60), ClientHeight - y - S(24) - BtnSend.Height - S(28)));
  BtnSend.SetBounds(ClientWidth - m - BtnSend.Width, ClientHeight - m - BtnSend.Height, BtnSend.Width, BtnSend.Height);
end;

procedure TBatchForm.Fill;
var
  i: Integer;
begin
  FTargets := BatchTargets;
  LstMachines.Items.BeginUpdate;
  try
    LstMachines.Items.Clear;
    for i := 0 to High(FTargets) do
      LstMachines.Items.Add(FTargets[i].Name);
  finally
    LstMachines.Items.EndUpdate;
  end;
  if Length(FTargets) = 0 then
    LInfo.Caption := _('Chưa có máy nào: chỉ gửi được tới máy đã tin có lưu mật khẩu cố định (kết nối một lần bằng mật khẩu cố định, tích Nhớ mật khẩu).');
end;

procedure TBatchForm.AddItem(const P: string);
begin
  if (P <> '') and (LstItems.Items.IndexOf(P) < 0) then
    LstItems.Items.Add(P);
end;

procedure TBatchForm.AllClick(Sender: TObject);
var
  i: Integer;
  allOn: Boolean;
begin
  allOn := True;
  for i := 0 to LstMachines.Count - 1 do
    if not LstMachines.Checked[i] then
      allOn := False;
  for i := 0 to LstMachines.Count - 1 do
    LstMachines.Checked[i] := not allOn;
end;

procedure TBatchForm.FileClick(Sender: TObject);
var
  d: TOpenDialog;
  i: Integer;
begin
  d := TOpenDialog.Create(Self);
  try
    d.Options := d.Options + [ofAllowMultiSelect, ofFileMustExist];
    if d.Execute then
      for i := 0 to d.Files.Count - 1 do
        AddItem(d.Files[i]);
  finally
    d.Free;
  end;
end;

procedure TBatchForm.FolderClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    if d.Execute then
      AddItem(ExcludeTrailingPathDelimiter(d.FileName));
  finally
    d.Free;
  end;
end;

procedure TBatchForm.DropClick(Sender: TObject);
var
  i: Integer;
begin
  for i := LstItems.Count - 1 downto 0 do
    if LstItems.Selected[i] then
      LstItems.Items.Delete(i);
end;

procedure TBatchForm.DoDrop(Sender: TObject; const FileNames: array of string);
var
  i: Integer;
begin
  for i := 0 to High(FileNames) do
    AddItem(ExcludeTrailingPathDelimiter(FileNames[i]));
end;

procedure TBatchForm.SendClick(Sender: TObject);
var
  i, n: Integer;
  it: TListItem;
begin
  n := 0;
  for i := 0 to LstMachines.Count - 1 do
    if LstMachines.Checked[i] then
      Inc(n);
  if n = 0 then
  begin
    ShowMessage(_('Chọn ít nhất một máy để gửi.'));
    Exit;
  end;
  if LstItems.Count = 0 then
  begin
    ShowMessage(_('Thêm ít nhất một tệp hoặc thư mục (nút Thêm tệp… / Thêm thư mục… hoặc kéo thả vào cửa sổ này).'));
    Exit;
  end;
  FreeJobs;
  LvProg.Items.Clear;
  for i := 0 to LstMachines.Count - 1 do
    if LstMachines.Checked[i] and (i <= High(FTargets)) then
    begin
      SetLength(FJobs, Length(FJobs) + 1);
      FJobs[High(FJobs)] := TBatchJob.Create(FTargets[i], LstItems.Items, Trim(EDir.Text));
      it := LvProg.Items.Add;
      it.Caption := FTargets[i].Name;
      it.SubItems.Add(_('Đang kết nối…'));
    end;
  BtnSend.Enabled := False;
  FTimer.Enabled := True;
end;

procedure TBatchForm.DoTick(Sender: TObject);
var
  i, ok, bad: Integer;
  busy: Boolean;
begin
  busy := False;
  ok := 0;
  bad := 0;
  for i := 0 to High(FJobs) do
  begin
    FJobs[i].Tick;
    if FJobs[i].State in [bsConnecting, bsSending] then
      busy := True
    else if FJobs[i].State = bsDone then
      Inc(ok)
    else
      Inc(bad);
    if i < LvProg.Items.Count then
      LvProg.Items[i].SubItems[0] := BatchStateText(FJobs[i]);
  end;
  if not busy then
  begin
    FTimer.Enabled := False;
    BtnSend.Enabled := True;
    LInfo.Caption := Format(_('Xong: %d máy nhận đủ, %d máy lỗi.'), [ok, bad]);
  end;
end;

end.

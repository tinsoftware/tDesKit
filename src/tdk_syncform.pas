unit tdk_syncform;

{ Cửa sổ "Đồng bộ thư mục" (một chiều): thư mục máy này → cùng thư mục trên các máy đã tin có mật khẩu cố định đã lưu.
  Xem trước (chỉ so sánh) · Đồng bộ (gửi tệp mới / đã đổi). Không xoá gì bên máy kia; bản cũ bị thay vào Thùng rác bên đó;
  bên kia sửa sau = xung đột, bỏ qua. Nhớ lần chọn trước ở DataDir/sync.ini. Lõi: tdk_sync. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, IniFiles, Forms, Controls, Graphics, StdCtrls, ExtCtrls, ComCtrls, CheckLst, Dialogs, tdk_ui,
  tdk_batch, tdk_sync;

type
  TSyncForm = class(TForm)
  private
    FTargets: TBatchTargets;
    FJobs: array of TSyncJob;
    LInfo, LblL, LblM, LblR, LblP: TLabel;
    ELocal, ERemote: TEdit;
    BtnPick, BtnAll, BtnDry, BtnGo: TTdkButton;
    LstMachines: TCheckListBox;
    LvProg: TListView;
    FTimer: TTimer;
    procedure Fill;
    procedure SaveState;
    procedure PickClick(Sender: TObject);
    procedure AllClick(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure DoTick(Sender: TObject);
    procedure DoResize(Sender: TObject);
    procedure FreeJobs;
  public
    constructor CreateSync(AOwner: TComponent);
    destructor Destroy; override;
  end;

procedure ShowSync;

implementation

uses
  tdk_i18n, tdk_sys;

var
  GSync: TSyncForm = nil;

procedure ShowSync;
begin
  if GSync = nil then
    GSync := TSyncForm.CreateSync(Application)
  else if Length(GSync.FJobs) = 0 then
    GSync.Fill;
  GSync.Show;
  GSync.BringToFront;
end;

function IniName: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'sync.ini';   {noi18n}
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

constructor TSyncForm.CreateSync(AOwner: TComponent);
var
  c: TListColumn;
begin
  inherited CreateNew(AOwner);
  Caption := _('Đồng bộ thư mục');
  Width := Min(S(980), Screen.WorkAreaWidth - S(40));
  Height := Min(S(660), Screen.WorkAreaHeight - S(40));
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  OnResize := @DoResize;
  LInfo := Lbl(Self, _('Một chiều: thư mục máy này → cùng thư mục trên các máy đã chọn. Chỉ gửi tệp mới / đã đổi; không xoá gì bên máy kia.') + ' ' +
    _('Bản cũ bị thay vào Thùng rác máy kia; tệp bên kia sửa sau thì bỏ qua (xung đột).'), False);
  LInfo.Font.Color := ClrMuted;
  LInfo.WordWrap := True;
  LInfo.AutoSize := False;
  LblL := Lbl(Self, _('Thư mục máy này'), True);
  ELocal := TEdit.Create(Self);
  ELocal.Parent := Self;
  BtnPick := Btn(Self, _('Chọn…'), 'folder-open', bkLight, @PickClick);
  LblR := Lbl(Self, _('Thư mục trên máy kia'), True);
  ERemote := TEdit.Create(Self);
  ERemote.Parent := Self;
  ERemote.TextHint := _('VD D:\Data\BaoGia hoặc /home/ten/Data – thư mục cha phải có sẵn');
  LblM := Lbl(Self, _('Máy nhận'), True);
  LstMachines := TCheckListBox.Create(Self);
  LstMachines.Parent := Self;
  BtnAll := Btn(Self, _('Chọn tất cả'), 'list-checks', bkLight, @AllClick);
  LblP := Lbl(Self, _('Kết quả'), True);
  LvProg := TListView.Create(Self);
  LvProg.Parent := Self;
  LvProg.ViewStyle := vsReport;
  LvProg.ReadOnly := True;
  LvProg.RowSelect := True;
  c := LvProg.Columns.Add;
  c.Caption := _('Máy');
  c.Width := S(200);
  c := LvProg.Columns.Add;
  c.Caption := _('Trạng thái');
  c.Width := S(680);
  BtnDry := Btn(Self, _('Xem trước'), 'eye', bkLight, @RunClick);
  BtnDry.Tag := 1;
  BtnGo := Btn(Self, _('Đồng bộ'), 'refresh-cw', bkPrimary, @RunClick);
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 250;
  FTimer.Enabled := False;
  FTimer.OnTimer := @DoTick;
  Fill;
  DoResize(nil);
end;

destructor TSyncForm.Destroy;
begin
  FTimer.Enabled := False;
  FreeJobs;
  if GSync = Self then
    GSync := nil;
  inherited Destroy;
end;

procedure TSyncForm.FreeJobs;
var
  i: Integer;
begin
  for i := 0 to High(FJobs) do
    FJobs[i].Free;
  FJobs := nil;
end;

procedure TSyncForm.DoResize(Sender: TObject);
var
  m, lw, y, x, h: Integer;
begin
  m := S(16);
  lw := S(200);
  LInfo.SetBounds(m, m, ClientWidth - 2 * m, S(40));
  y := m + S(48);
  LblL.SetBounds(m, y + S(4), lw, S(20));
  BtnPick.SetBounds(ClientWidth - m - BtnPick.Width, y - S(2), BtnPick.Width, BtnPick.Height);
  ELocal.SetBounds(m + lw, y, BtnPick.Left - S(8) - m - lw, S(28));
  y := y + S(40);
  LblR.SetBounds(m, y + S(4), lw, S(20));
  ERemote.SetBounds(m + lw, y, ClientWidth - 2 * m - lw, S(28));
  y := y + S(44);
  LblM.SetBounds(m, y, lw, S(20));
  x := m;
  h := Max(S(90), ClientHeight * 30 div 100);
  LstMachines.SetBounds(x, y + S(24), S(300), h);
  BtnAll.SetBounds(x, LstMachines.Top + h + S(6), BtnAll.Width, BtnAll.Height);
  LblP.SetBounds(x + S(320), y, S(200), S(20));
  LvProg.SetBounds(x + S(320), y + S(24), ClientWidth - x - S(320) - m, ClientHeight - y - S(24) - BtnGo.Height - S(30));
  BtnGo.SetBounds(ClientWidth - m - BtnGo.Width, ClientHeight - m - BtnGo.Height, BtnGo.Width, BtnGo.Height);
  BtnDry.SetBounds(BtnGo.Left - S(8) - BtnDry.Width, BtnGo.Top, BtnDry.Width, BtnDry.Height);
end;

procedure TSyncForm.Fill;
var
  i: Integer;
  ini: TIniFile;
  checked: TStringList;
begin
  FTargets := BatchTargets;
  checked := TStringList.Create;
  ini := TIniFile.Create(IniName);
  try
    ELocal.Text := ini.ReadString('sync', 'local', ELocal.Text);   {noi18n}
    ERemote.Text := ini.ReadString('sync', 'remote', ERemote.Text);   {noi18n}
    checked.CommaText := ini.ReadString('sync', 'machines', '');   {noi18n}
    LstMachines.Items.BeginUpdate;
    try
      LstMachines.Items.Clear;
      for i := 0 to High(FTargets) do
      begin
        LstMachines.Items.Add(FTargets[i].Name);
        LstMachines.Checked[i] := checked.IndexOf(FTargets[i].Fp) >= 0;
      end;
    finally
      LstMachines.Items.EndUpdate;
    end;
  finally
    ini.Free;
    checked.Free;
  end;
  if Length(FTargets) = 0 then
    LInfo.Caption := _('Chưa có máy nào: chỉ đồng bộ được tới máy đã tin có lưu mật khẩu cố định (kết nối một lần bằng mật khẩu cố định, tích Nhớ mật khẩu).');
end;

procedure TSyncForm.SaveState;
var
  ini: TIniFile;
  fps: TStringList;
  i: Integer;
begin
  fps := TStringList.Create;
  try
    for i := 0 to LstMachines.Count - 1 do
      if LstMachines.Checked[i] and (i <= High(FTargets)) then
        fps.Add(FTargets[i].Fp);
    try
      ForceDirectories(DataDir);
      ini := TIniFile.Create(IniName);
      try
        ini.WriteString('sync', 'local', ELocal.Text);   {noi18n}
        ini.WriteString('sync', 'remote', ERemote.Text);   {noi18n}
        ini.WriteString('sync', 'machines', fps.CommaText);   {noi18n}
      finally
        ini.Free;
      end;
    except
    end;
  finally
    fps.Free;
  end;
end;

procedure TSyncForm.PickClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    if DirectoryExists(ELocal.Text) then
      d.InitialDir := ELocal.Text;
    if d.Execute then
      ELocal.Text := ExcludeTrailingPathDelimiter(d.FileName);
  finally
    d.Free;
  end;
end;

procedure TSyncForm.AllClick(Sender: TObject);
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

procedure TSyncForm.RunClick(Sender: TObject);
var
  i, n: Integer;
  it: TListItem;
  dry: Boolean;
begin
  dry := TComponent(Sender).Tag = 1;
  if not DirectoryExists(Trim(ELocal.Text)) then
  begin
    ShowMessage(_('Chọn thư mục máy này (thư mục phải có sẵn).'));
    Exit;
  end;
  if Trim(ERemote.Text) = '' then
  begin
    ShowMessage(_('Nhập thư mục trên máy kia.'));
    Exit;
  end;
  n := 0;
  for i := 0 to LstMachines.Count - 1 do
    if LstMachines.Checked[i] then
      Inc(n);
  if n = 0 then
  begin
    ShowMessage(_('Chọn ít nhất một máy.'));
    Exit;
  end;
  SaveState;
  FreeJobs;
  LvProg.Items.Clear;
  for i := 0 to LstMachines.Count - 1 do
    if LstMachines.Checked[i] and (i <= High(FTargets)) then
    begin
      SetLength(FJobs, Length(FJobs) + 1);
      FJobs[High(FJobs)] := TSyncJob.Create(FTargets[i], Trim(ELocal.Text), Trim(ERemote.Text), dry);
      it := LvProg.Items.Add;
      it.Caption := FTargets[i].Name;
      it.SubItems.Add(_('Đang kết nối…'));
    end;
  BtnGo.Enabled := False;
  BtnDry.Enabled := False;
  FTimer.Tag := Ord(dry);
  FTimer.Enabled := True;
end;

procedure TSyncForm.DoTick(Sender: TObject);
var
  i, ok, bad: Integer;
  busy: Boolean;
  t: string;
begin
  busy := False;
  ok := 0;
  bad := 0;
  for i := 0 to High(FJobs) do
  begin
    FJobs[i].Tick;
    if not (FJobs[i].State in [syDone, syFailed]) then
      busy := True
    else if (FJobs[i].State = syDone) and (FJobs[i].Bad = 0) then
      Inc(ok)
    else
      Inc(bad);
    if i < LvProg.Items.Count then
    begin
      t := SyncStateText(FJobs[i]);
      if (FTimer.Tag = 1) and (FJobs[i].State = syDone) then
        t := _('Xem trước') + ' · ' + SyncSummary(FJobs[i]) + ' · ' + Format(_('sẽ gửi %s'), [FormatFloat('0.0', FJobs[i].SendBytes / 1048576) + ' MB']);   {noi18n}
      LvProg.Items[i].SubItems[0] := t;
    end;
  end;
  if not busy then
  begin
    FTimer.Enabled := False;
    BtnGo.Enabled := True;
    BtnDry.Enabled := True;
    if FTimer.Tag = 1 then
      LInfo.Caption := _('Xem trước xong – chưa gửi gì. Bấm Đồng bộ để gửi.')
    else
      LInfo.Caption := Format(_('Đồng bộ xong: %d máy ổn, %d máy lỗi.'), [ok, bad]);
  end;
end;

end.

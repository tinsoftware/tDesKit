{ tDesKit – tRecord: Quay màn hình (bản sơ bộ – spec mục 7, Phase 2).
  Trái – Nguồn: màn hình hoặc vùng chọn (X, Y, rộng, cao theo pixel vật lý; Chọn vùng trên màn hình – tdk_region).
          Khung xuất: giữ kích thước vùng hoặc 16:9 / 9:16 / 1:1 / 4:5 / 4:3 / 21:9 + cách lắp (Vừa khung · Lấp đầy · Kéo giãn) –
          vùng quay tách khỏi khung xuất, không kéo méo hình mặc định. FPS, chất lượng, MP4 / MKV, con trỏ, micro, thư mục lưu.
  Phải – đồng hồ ghi, dung lượng, thông tin vùng → khung, danh sách bản đã quay (bấm đúp để mở).
  Đang quay: ô nổi luôn trên cùng (● REC 00:12 · Dừng) đặt ngoài vùng quay khi có thể; F9 bắt đầu / dừng khi cửa sổ đang mở.
  Lõi ffmpeg ở tdk_recorder (dùng chung với tDesKit-cli --record-screen); cài đặt lưu DataDir/record.json. }
unit tdk_record;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType,
  tdk_ui, tdk_field, tdk_combo, tdk_modes, tdk_view, tdk_capture, tdk_recorder;

type
  TRecBadge = class(TForm)
  private
    Lbl: TLabel;
    Btn: TTdkButton;
    procedure BadgeKey(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor CreateBadge(AOwner: TComponent; Stop: TNotifyEvent);
    procedure SetText(const T: string);
    { gắn sang chế độ mới + chữ nút theo ngôn ngữ hiện tại (dựng lại giao diện khi đổi ngôn ngữ / cỡ chữ) }
    procedure Rebind(Stop: TNotifyEvent);
  end;

  TRecordView = class(TModeView)
  private
    PL, PR: TPanel;
    CSource, CPreset, CFit, CFps, CQuality, CFormat: TTdkCombo;
    SX, SY, SW, SH: TTdkSpin;
    XCursor, XMic, XLock: TCheckBox;
    EDir: TEdit;
    BtnPick, BtnDir, BtnStart: TTdkButton;
    LTimer, LInfo, LFile: TLabel;
    LstFiles: TListBox;
    FMons: TMonitorList;
    FRec: TScreenRecorder;
    FTimer: TTimer;
    FBadge: TRecBadge;
    FLastFile: string;
    FLoading: Boolean;
    function Lbl(P: TWinControl; const T: string; X, Y, W: Integer; Clr: TColor): TLabel;
    function Combo(P: TWinControl; const Cap: string; X, Y, W: Integer): TTdkCombo;
    function Spin(P: TWinControl; const Cap: string; X, Y, W, Mn, Mx: Integer): TTdkSpin;
    procedure WorkResize(Sender: TObject);
    procedure SourceChange(Sender: TObject);
    procedure SpinChange(Sender: TObject);
    procedure AnyChange(Sender: TObject);
    procedure PickClick(Sender: TObject);
    procedure PickGo(Sender: TObject);
    procedure DirClick(Sender: TObject);
    procedure OpenDirClick(Sender: TObject);
    procedure StartClick(Sender: TObject);
    procedure StartGo(Sender: TObject);
    procedure StopRec(Sender: TObject);
    procedure FileOpen(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure UpdateInfo;
    procedure FillFiles;
    function CurOpts: TRecordOpts;
    function OutDir: string;
    procedure LoadCfg;
    procedure SaveCfg;
    procedure PlaceBadge(const R: TCapRect);
  public
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    destructor Destroy; override;
    function HandleKey(Key: Word; Shift: TShiftState): Boolean; override;
    function CanLeave: Boolean; override;
    function Activity(out Live: Boolean): string; override;
    procedure OpenFile(const FN: string); override;
    function Accepts(const FN: string): Boolean; override;
  end;

implementation

uses
  StrUtils, fpjson, jsonparser, tdk_brand, tdk_i18n, tdk_sys, tdk_tools, tdk_region, tdk_recent, tdk_float, tdk_services;

const
  PARK_RECORD = 'trecord';  {noi18n}

type
  { bản quay đang ghi giữ qua lần dựng lại giao diện (đổi ngôn ngữ / cỡ chữ): ffmpeg chạy tiếp, dải ● REC vẫn nổi.
    Không được nhận lại → dừng và lưu bản quay như khi đóng app }
  TRecordPark = class
    Rec: TScreenRecorder;
    Badge: TRecBadge;
    LastFile: string;
    destructor Destroy; override;
  end;

destructor TRecordPark.Destroy;
begin
  if Rec <> nil then
  begin
    Rec.StopRec;
    Rec.WaitFor;
    FreeAndNil(Rec);
  end;
  FreeAndNil(Badge);
  inherited Destroy;
end;

const
  FPS_LIST: array[0..5] of Integer = (15, 24, 25, 30, 50, 60);

function Sec(AOwner: TComponent; P: TWinControl; const T: string; Y: Integer): TLabel;
begin
  Result := TLabel.Create(AOwner);
  Result.Parent := P;
  Result.ShowAccelChar := False;
  Result.Caption := T;
  Result.Font.Name := UIFontHead;
  Result.Font.Style := [fsBold];
  Result.Font.Size := FS(12);
  Result.Font.Color := ClrPrimary;
  Result.SetBounds(S(20), Y, S(460), S(26));
end;

{ ---------------- TRecBadge ---------------- }

constructor TRecBadge.CreateBadge(AOwner: TComponent; Stop: TNotifyEvent);
begin
  inherited CreateNew(AOwner);
  BorderStyle := bsNone;
  FormStyle := fsStayOnTop;
  ShowInTaskBar := stNever;
  Color := ClrNavy;
  Width := S(250);
  Height := S(40);
  Lbl := TLabel.Create(Self);
  Lbl.Parent := Self;
  Lbl.ShowAccelChar := False;
  Lbl.Font.Name := UIFontHead;
  Lbl.Font.Style := [fsBold];
  Lbl.Font.Size := FS(10);
  Lbl.Font.Color := $005E3FF4;
  Lbl.AutoSize := False;
  Lbl.Layout := tlCenter;
  Btn := TTdkButton.Create(Self);
  Btn.Parent := Self;
  Btn.Kind := bkWarn;
  Btn.Icon := 'square';
  Btn.Caption := _('Dừng');
  Btn.FitWidth;
  Btn.OnClick := Stop;
  Btn.SetBounds(Width - Btn.Width - S(6), (Height - Btn.Height) div 2, Btn.Width, Btn.Height);
  Lbl.SetBounds(S(12), 0, Btn.Left - S(16), Height);
  KeyPreview := True;
  OnKeyDown := @BadgeKey;
end;

procedure TRecBadge.BadgeKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_F9) or (Key = VK_ESCAPE) then
  begin
    Key := 0;
    if Assigned(Btn.OnClick) then
      Btn.OnClick(Btn);
  end;
end;

procedure TRecBadge.Rebind(Stop: TNotifyEvent);
begin
  Btn.OnClick := Stop;
  Btn.Caption := _('Dừng');
  Btn.FitWidth;
  Btn.SetBounds(Width - Btn.Width - S(6), (Height - Btn.Height) div 2, Btn.Width, Btn.Height);
  Lbl.SetBounds(S(12), 0, Btn.Left - S(16), Height);
end;

procedure TRecBadge.SetText(const T: string);
begin
  if Lbl.Caption <> T then
    Lbl.Caption := T;
end;

{ ---------------- TRecordView ---------------- }

function TRecordView.Lbl(P: TWinControl; const T: string; X, Y, W: Integer; Clr: TColor): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := P;
  Result.ShowAccelChar := False;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := T;
  Result.Font.Color := Clr;
  Result.SetBounds(X, Y, W, S(20));
end;

function TRecordView.Combo(P: TWinControl; const Cap: string; X, Y, W: Integer): TTdkCombo;
begin
  Lbl(P, Cap, X, Y, W, ClrText);
  Result := TTdkCombo.Create(Self);
  Result.Parent := P;
  Result.SetBounds(X, Y + S(22), W, S(34));
  Result.DropDownCount := 12;
end;

function TRecordView.Spin(P: TWinControl; const Cap: string; X, Y, W, Mn, Mx: Integer): TTdkSpin;
begin
  Lbl(P, Cap, X, Y, W, ClrText);
  Result := TTdkSpin.Create(Self);
  Result.Parent := P;
  Result.SetBounds(X, Y + S(22), W, S(34));
  Result.MinValue := Mn;
  Result.MaxValue := Mx;
end;

constructor TRecordView.Create(AOwner: TComponent; AMode: TMode);
var
  y, i, w4: Integer;
  pk: TRecordPark;
begin
  inherited Create(AOwner, AMode);
  BtnStart := AddBtn(_('Bắt đầu quay (F9)'), 'circle-dot', bkPrimary, @StartClick);
  AddBtn(_('Chọn vùng'), 'square-dashed', bkLight, @PickClick);
  AddBtn(_('Mở thư mục'), 'folder-open', bkLight, @OpenDirClick);

  PL := TPanel.Create(Self);
  PL.Parent := Work;
  PL.Align := alLeft;
  PL.BevelOuter := bvNone;
  PL.Color := clWhite;
  PL.BorderSpacing.Around := S(12);
  PL.Width := S(540);
  PR := TPanel.Create(Self);
  PR.Parent := Work;
  PR.Align := alClient;
  PR.BevelOuter := bvNone;
  PR.Color := clWhite;
  PR.BorderSpacing.Around := S(12);
  Work.OnResize := @WorkResize;

  FLoading := True;
  FMons := ListMonitors;
  // ── nguồn
  Sec(Self, PL, _('Vùng quay'), S(16));
  y := S(50);
  CSource := Combo(PL, _('Nguồn'), S(20), y, S(270));
  for i := 0 to High(FMons) do
    CSource.Items.Add(MonitorLabel(FMons[i], i));
  CSource.Items.Add(_('Vùng chọn (X, Y, rộng, cao)'));
  CSource.OnChange := @SourceChange;
  BtnPick := TTdkButton.Create(Self);
  BtnPick.Parent := PL;
  BtnPick.Kind := bkLight;
  BtnPick.Icon := 'square-dashed';
  BtnPick.Caption := _('Chọn trên màn hình');
  BtnPick.FitWidth;
  BtnPick.OnClick := @PickClick;
  BtnPick.SetBounds(S(300), y + S(22), BtnPick.Width, BtnPick.Height);
  y := y + S(66);
  w4 := (S(500) - 3 * S(10)) div 4;
  SX := Spin(PL, 'X', S(20), y, w4, -32768, 32767);
  SY := Spin(PL, 'Y', S(20) + (w4 + S(10)), y, w4, -32768, 32767);
  SW := Spin(PL, _('Rộng'), S(20) + 2 * (w4 + S(10)), y, w4, 16, 16384);
  SH := Spin(PL, _('Cao'), S(20) + 3 * (w4 + S(10)), y, w4, 16, 16384);
  SX.OnChange := @SpinChange;
  SY.OnChange := @SpinChange;
  SW.OnChange := @SpinChange;
  SH.OnChange := @SpinChange;
  y := y + S(70);
  // ── khung xuất
  Sec(Self, PL, _('Khung xuất'), y);
  y := y + S(34);
  CPreset := Combo(PL, _('Kích thước tệp xuất'), S(20), y, S(240));
  CPreset.Items.Add(_('Giữ kích thước vùng quay'));
  for i := 1 to High(RATIO_PRESETS) do
    CPreset.Items.Add(RATIO_PRESETS[i].Name);
  CPreset.OnChange := @AnyChange;
  CFit := Combo(PL, _('Khi khác tỉ lệ'), S(272), y, S(248));
  CFit.Items.Add(_('Vừa khung (thêm viền đen)'));
  CFit.Items.Add(_('Lấp đầy (cắt bớt mép)'));
  CFit.Items.Add(_('Kéo giãn (méo hình)'));
  CFit.OnChange := @AnyChange;
  y := y + S(64);
  XLock := TCheckBox.Create(Self);
  XLock.Parent := PL;
  XLock.Caption := _('Khoá tỉ lệ vùng chọn theo khung xuất khi kéo chọn');
  XLock.SetBounds(S(20), y, S(500), S(24));
  y := y + S(36);
  // ── chất lượng
  Sec(Self, PL, _('Chất lượng'), y);
  y := y + S(34);
  CFps := Combo(PL, _('Khung hình / giây'), S(20), y, S(150));
  for i := 0 to High(FPS_LIST) do
    CFps.Items.Add(IntToStr(FPS_LIST[i]) + ' fps');   {noi18n}
  CFps.OnChange := @AnyChange;
  CQuality := Combo(PL, _('Chất lượng'), S(182), y, S(170));
  CQuality.Items.Add(_('Nhẹ'));
  CQuality.Items.Add(_('Cân bằng'));
  CQuality.Items.Add(_('Nét (tệp lớn)'));
  CQuality.OnChange := @AnyChange;
  CFormat := Combo(PL, _('Định dạng'), S(364), y, S(156));
  CFormat.Items.Add('MP4');   {noi18n}
  CFormat.Items.Add('MKV');   {noi18n}
  CFormat.OnChange := @AnyChange;
  y := y + S(64);
  XCursor := TCheckBox.Create(Self);
  XCursor.Parent := PL;
  XCursor.Caption := _('Hiện con trỏ chuột');
  XCursor.SetBounds(S(20), y, S(240), S(24));
  XCursor.OnChange := @AnyChange;
  XMic := TCheckBox.Create(Self);
  XMic.Parent := PL;
  XMic.Caption := _('Ghi micro (thiết bị mặc định)');
  XMic.SetBounds(S(272), y, S(250), S(24));
  XMic.OnChange := @AnyChange;
  y := y + S(34);
  Lbl(PL, _('Thư mục lưu'), S(20), y, S(300), ClrText);
  EDir := TEdit.Create(Self);
  EDir.Parent := PL;
  EDir.SetBounds(S(28), y + S(28), S(380), S(22));
  EDir.OnChange := @AnyChange;
  BtnDir := TTdkButton.Create(Self);
  BtnDir.Parent := PL;
  BtnDir.Kind := bkLight;
  BtnDir.Icon := 'folder-open';
  BtnDir.Caption := _('Chọn…');
  BtnDir.FitWidth;
  BtnDir.OnClick := @DirClick;
  BtnDir.SetBounds(S(424), y + S(22), BtnDir.Width, BtnDir.Height);

  // ── phải: trạng thái + danh sách
  Sec(Self, PR, _('Bản quay'), S(16));
  LTimer := Lbl(PR, '00:00:00', S(20), S(50), S(400), ClrInk);
  LTimer.Font.Name := UIFontHead;
  LTimer.Font.Size := FS(26);
  LTimer.Font.Style := [fsBold];
  LTimer.Height := S(50);
  LInfo := Lbl(PR, '', S(20), S(106), S(460), ClrText);
  LInfo.Height := S(44);
  LFile := Lbl(PR, '', S(20), S(152), S(460), ClrMuted);
  LFile.Height := S(40);
  Lbl(PR, _('Đã quay (bấm đúp để mở)'), S(20), S(200), S(400), ClrText).Font.Style := [fsBold];
  LstFiles := TListBox.Create(Self);
  LstFiles.Parent := PR;
  LstFiles.SetBounds(S(20), S(226), S(460), S(200));
  LstFiles.OnDblClick := @FileOpen;

  LoadCfg;
  FLoading := False;
  UpdateInfo;
  FillFiles;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 250;
  FTimer.OnTimer := @Tick;
  FTimer.Enabled := True;
  SetStatus(_('Chọn nguồn, khung xuất rồi bấm Bắt đầu quay. Bản sơ bộ: chưa có tạm dừng, âm thanh hệ thống, webcam.'));
  pk := TRecordPark(SvcTake(PARK_RECORD));   // dựng lại giao diện: nhận lại bản quay đang ghi
  if pk <> nil then
  try
    FLastFile := pk.LastFile;
    FRec := pk.Rec;
    pk.Rec := nil;
    if pk.Badge <> nil then
    begin
      FBadge := pk.Badge;
      pk.Badge := nil;
      FBadge.Rebind(@StopRec);
    end;
    if FRec <> nil then
    begin
      BtnStart.Caption := _('Dừng (F9)');
      BtnStart.Icon := 'square';
      BtnStart.Kind := bkWarn;
      BtnStart.FitWidth;
      FitButtonBar(Bar, S(10));
      LFile.Caption := FLastFile;
      SetStatus(_('Đang quay…'));
      Tick(nil);
    end;
  finally
    pk.Free;
  end;
end;

destructor TRecordView.Destroy;
var
  pk: TRecordPark;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  if SvcRebuilding and ((FRec <> nil) or (FBadge <> nil)) then
  begin
    pk := TRecordPark.Create;
    pk.Rec := FRec;
    FRec := nil;
    pk.LastFile := FLastFile;
    if FBadge <> nil then
    begin
      FBadge.Rebind(nil);
      pk.Badge := FBadge;
      FBadge := nil;
    end;
    SvcPark(PARK_RECORD, pk);
  end;
  if FRec <> nil then
  begin
    FRec.StopRec;
    FRec.WaitFor;
    FreeAndNil(FRec);
  end;
  FreeAndNil(FBadge);   // Application sở hữu – chế độ tự giải phóng
  inherited Destroy;
end;

function TRecordView.CanLeave: Boolean;
begin
  Result := (FRec = nil) or not FRec.IsRecording or
    (MessageDlg(AppName, _('Đang quay màn hình – dừng và lưu bản quay?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes);
  if Result and (FRec <> nil) and FRec.IsRecording then
    StopRec(nil);
end;

function TRecordView.Activity(out Live: Boolean): string;
var
  t: Integer;
begin
  Live := (FRec <> nil) and FRec.IsRecording;
  Result := '';
  if Live then
  begin
    t := FRec.ElapsedSec;
    Result := Format(_('Đang quay %d:%.2d'), [t div 60, t mod 60]);
  end;
end;

procedure TRecordView.WorkResize(Sender: TObject);
begin
  LstFiles.Width := Max(S(300), PR.ClientWidth - S(40));
  LstFiles.Height := Max(S(80), PR.ClientHeight - LstFiles.Top - S(16));
  LInfo.Width := LstFiles.Width;
  LFile.Width := LstFiles.Width;
end;

function TRecordView.OutDir: string;
begin
  Result := Trim(EDir.Text);
  if Result = '' then
    Result := DefaultOutputDir;
end;

function CfgFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'record.json';
end;

procedure TRecordView.LoadCfg;
var
  L: TStringList;
  d: TJSONData;
  o: TJSONObject;
begin
  CSource.ItemIndex := 0;
  CPreset.ItemIndex := 0;
  CFit.ItemIndex := 0;
  CFps.ItemIndex := 3;
  CQuality.ItemIndex := 1;
  CFormat.ItemIndex := 0;
  XCursor.Checked := True;
  EDir.Text := DefaultOutputDir;
  if Length(FMons) > 0 then
  begin
    SX.Value := FMons[0].X;
    SY.Value := FMons[0].Y;
    SW.Value := FMons[0].W;
    SH.Value := FMons[0].H;
  end;
  if not FileExists(CfgFile) then
    Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(CfgFile);
      d := GetJSON(L.Text);
    except
      Exit;
    end;
    try
      if not (d is TJSONObject) then
        Exit;
      o := TJSONObject(d);
      CSource.ItemIndex := EnsureRange(o.Get('source', 0), 0, CSource.Items.Count - 1);
      SX.Value := o.Get('x', SX.Value);
      SY.Value := o.Get('y', SY.Value);
      SW.Value := o.Get('w', SW.Value);
      SH.Value := o.Get('h', SH.Value);
      CPreset.ItemIndex := EnsureRange(o.Get('preset', 0), 0, CPreset.Items.Count - 1);
      CFit.ItemIndex := EnsureRange(o.Get('fit', 0), 0, 2);
      CFps.ItemIndex := EnsureRange(o.Get('fps', 3), 0, High(FPS_LIST));
      CQuality.ItemIndex := EnsureRange(o.Get('quality', 1), 0, 2);
      CFormat.ItemIndex := EnsureRange(o.Get('format', 0), 0, 1);
      XCursor.Checked := o.Get('cursor', True);
      XMic.Checked := o.Get('mic', False);
      XLock.Checked := o.Get('lock', False);
      EDir.Text := o.Get('dir', EDir.Text);
    finally
      d.Free;
    end;
  finally
    L.Free;
  end;
  SourceChange(nil);
end;

procedure TRecordView.SaveCfg;
var
  o: TJSONObject;
  L: TStringList;
begin
  if FLoading then
    Exit;
  o := TJSONObject.Create;
  L := TStringList.Create;
  try
    o.Integers['source'] := CSource.ItemIndex;
    o.Integers['x'] := SX.Value;
    o.Integers['y'] := SY.Value;
    o.Integers['w'] := SW.Value;
    o.Integers['h'] := SH.Value;
    o.Integers['preset'] := CPreset.ItemIndex;
    o.Integers['fit'] := CFit.ItemIndex;
    o.Integers['fps'] := CFps.ItemIndex;
    o.Integers['quality'] := CQuality.ItemIndex;
    o.Integers['format'] := CFormat.ItemIndex;
    o.Booleans['cursor'] := XCursor.Checked;
    o.Booleans['mic'] := XMic.Checked;
    o.Booleans['lock'] := XLock.Checked;
    o.Strings['dir'] := EDir.Text;
    L.Text := o.FormatJSON;
    try
      ForceDirectories(DataDir);
      L.SaveToFile(CfgFile);
    except
    end;
  finally
    L.Free;
    o.Free;
  end;
end;

function TRecordView.CurOpts: TRecordOpts;
var
  p: Integer;
begin
  Result := Default(TRecordOpts);
  Result.Region := CapRect(SX.Value, SY.Value, SW.Value, SH.Value);
  p := CPreset.ItemIndex;
  if p > 0 then
  begin
    Result.CanvasW := RATIO_PRESETS[p].W;
    Result.CanvasH := RATIO_PRESETS[p].H;
  end;
  Result.Fit := TRecFit(EnsureRange(CFit.ItemIndex, 0, 2));
  Result.Fps := FPS_LIST[EnsureRange(CFps.ItemIndex, 0, High(FPS_LIST))];
  Result.Quality := CQuality.ItemIndex;
  Result.Cursor := XCursor.Checked;
  Result.Mic := XMic.Checked;
  if CFormat.ItemIndex = 1 then
    Result.OutFile := DefaultRecordFile(OutDir, '.mkv')
  else
    Result.OutFile := DefaultRecordFile(OutDir, '.mp4');
end;

procedure TRecordView.UpdateInfo;
var
  o: TRecordOpts;
  ow, oh: Integer;
  t: string;
begin
  o := CurOpts;
  if o.CanvasW > 0 then
  begin
    ow := o.CanvasW;
    oh := o.CanvasH;
  end
  else
  begin
    ow := EvenDown(o.Region.W);
    oh := EvenDown(o.Region.H);
  end;
  t := Format(_('Vùng quay %d × %d tại (%d, %d) → tệp %d × %d, %d fps.'),
    [o.Region.W, o.Region.H, o.Region.X, o.Region.Y, ow, oh, o.Fps]);
  if (o.CanvasW > 0) and (Abs(o.Region.W * oh - o.Region.H * ow) > Max(ow, oh)) then
    case o.Fit of
      rfFit: t := t + ' ' + _('Khác tỉ lệ: thêm viền đen, hình không méo.');
      rfFill: t := t + ' ' + _('Khác tỉ lệ: cắt bớt mép, hình không méo.');
      rfStretch: t := t + ' ' + _('Khác tỉ lệ: hình bị kéo méo.');
    end;
  LInfo.Caption := t;
end;

procedure TRecordView.SourceChange(Sender: TObject);
var
  i: Integer;
  region: Boolean;
begin
  i := CSource.ItemIndex;
  region := (i < 0) or (i > High(FMons));
  if not region then
  begin
    FLoading := True;
    SX.Value := FMons[i].X;
    SY.Value := FMons[i].Y;
    SW.Value := FMons[i].W;
    SH.Value := FMons[i].H;
    FLoading := False;
  end;
  SX.Enabled := region;
  SY.Enabled := region;
  SW.Enabled := region;
  SH.Enabled := region;
  UpdateInfo;
  SaveCfg;
end;

procedure TRecordView.SpinChange(Sender: TObject);
begin
  UpdateInfo;
  SaveCfg;
end;

procedure TRecordView.AnyChange(Sender: TObject);
begin
  UpdateInfo;
  SaveCfg;
end;

procedure TRecordView.PickClick(Sender: TObject);
begin
  if (FRec <> nil) and FRec.IsRecording then
    Exit;
  NeedFF(@PickGo);
end;

procedure TRecordView.PickGo(Sender: TObject);
var
  r: TCapRect;
  err: string;
  aw, ah, p: Integer;
  f: TCustomForm;
begin
  // vùng gợi ý chỉ khi đang chọn "Vùng chọn" – nguồn là cả màn hình thì kéo vẽ vùng mới từ đầu
  if (CSource.ItemIndex >= 0) and (CSource.ItemIndex <= High(FMons)) then
    r := CapRect(0, 0, 0, 0)
  else
    r := CapRect(SX.Value, SY.Value, SW.Value, SH.Value);
  aw := 0;
  ah := 0;
  p := CPreset.ItemIndex;
  if XLock.Checked and (p > 0) then
  begin
    aw := RATIO_PRESETS[p].W;
    ah := RATIO_PRESETS[p].H;
  end;
  f := GetParentForm(Self);
  if f <> nil then
    f.Hide;   // không để cửa sổ app nằm trong ảnh chọn vùng
  try
    Sleep(250);
    Application.ProcessMessages;
    if PickRegion(r, aw, ah, err) then
    begin
      FLoading := True;
      CSource.ItemIndex := CSource.Items.Count - 1;
      SX.Value := r.X;
      SY.Value := r.Y;
      SW.Value := r.W;
      SH.Value := r.H;
      FLoading := False;
      SourceChange(nil);
    end
    else if err <> '' then
      Fail(err);
  finally
    if f <> nil then
      f.Show;
  end;
end;

procedure TRecordView.DirClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.InitialDir := OutDir;
    if d.Execute then
    begin
      EDir.Text := d.FileName;
      FillFiles;
    end;
  finally
    d.Free;
  end;
end;

procedure TRecordView.OpenDirClick(Sender: TObject);
begin
  ForceDirectories(OutDir);
  OpenInShell(OutDir);
end;

procedure TRecordView.StartClick(Sender: TObject);
begin
  if (FRec <> nil) and FRec.IsRecording then
  begin
    StopRec(nil);
    Exit;
  end;
  NeedFF(@StartGo);
end;

procedure TRecordView.PlaceBadge(const R: TCapRect);
var
  vd: TCapRect;
  x, y: Integer;
begin
  vd := VirtualDesktop(FMons);
  // đặt ô nổi ngoài vùng quay: phía trên, không được thì phía dưới, không được nữa thì góc trên phải
  x := R.X + R.W - FBadge.Width;
  y := R.Y - FBadge.Height - S(6);
  if y < vd.Y then
    y := R.Y + R.H + S(6);
  if y + FBadge.Height > vd.Y + vd.H then
  begin
    x := vd.X + vd.W - FBadge.Width - S(10);
    y := vd.Y + S(10);
  end;
  FBadge.SetBounds(Max(vd.X, x), y, FBadge.Width, FBadge.Height);
end;

procedure TRecordView.StartGo(Sender: TObject);
var
  o: TRecordOpts;
  why: string;
begin
  if not CaptureSupported(why) then
  begin
    Fail(why);
    Exit;
  end;
  o := CurOpts;
  if (o.Region.W < 16) or (o.Region.H < 16) then
  begin
    Fail(_('Vùng quay quá nhỏ (tối thiểu 16 × 16).'));
    Exit;
  end;
  if not ForceDirectories(ExtractFileDir(o.OutFile)) then
  begin
    Fail(_('Không tạo được thư mục lưu: ') + ExtractFileDir(o.OutFile));
    Exit;
  end;
  FreeAndNil(FRec);
  FRec := TScreenRecorder.Create(o);
  FLastFile := o.OutFile;
  BtnStart.Caption := _('Dừng (F9)');
  BtnStart.Icon := 'square';
  BtnStart.Kind := bkWarn;
  BtnStart.FitWidth;
  LFile.Caption := o.OutFile;
  if FBadge = nil then
    FBadge := TRecBadge.CreateBadge(Application, @StopRec);   // không thuộc chế độ: dựng lại giao diện thì chuyển nguyên sang chế độ mới
  PlaceBadge(o.Region);
  FBadge.SetText('● REC 00:00');   {noi18n}
  FloatShow(FBadge);
  FitButtonBar(Bar, S(10));
  SetStatus(_('Đang quay…'));
end;

procedure TRecordView.StopRec(Sender: TObject);
begin
  if FRec = nil then
    Exit;
  FRec.StopRec;
  SetStatus(_('Đang lưu…'));
end;

procedure TRecordView.Tick(Sender: TObject);
var
  sec: Integer;
  t, err: string;
  ok, early: Boolean;
begin
  if FRec = nil then
    Exit;
  sec := FRec.ElapsedSec;
  t := Format('%.2d:%.2d:%.2d', [sec div 3600, (sec div 60) mod 60, sec mod 60]);
  LTimer.Caption := t;
  if FRec.IsRecording then
  begin
    if FBadge <> nil then
      FBadge.SetText('● REC ' + Copy(t, 4, 5));   {noi18n}
    if FileExists(FLastFile) then
      LFile.Caption := FLastFile + '  ·  ' + HumanBytes(FileSizeOf(FLastFile));
    Exit;
  end;
  // vừa xong
  if FBadge <> nil then
    FloatHide(FBadge);
  BtnStart.Caption := _('Bắt đầu quay (F9)');
  BtnStart.Icon := 'circle-dot';
  BtnStart.Kind := bkPrimary;
  BtnStart.FitWidth;
  FitButtonBar(Bar, S(10));
  // chép kết quả rồi bỏ FRec TRƯỚC khi hiện hộp thoại: bộ đếm giờ vẫn chạy trong lúc hộp thoại mở, còn FRec thì mỗi 250 ms lại hiện thêm một hộp
  ok := FRec.Ok;
  early := FRec.Early;
  err := FRec.Err;
  FreeAndNil(FRec);
  if ok then
  begin
    LFile.Caption := FLastFile + '  ·  ' + HumanBytes(FileSizeOf(FLastFile));
    SetStatus(_('Đã lưu: ') + FLastFile);
    RecentAdd(mdRecord, FLastFile);
  end
  else
    SetStatus(_('Không quay được.'));
  FillFiles;
  if ok and early then
    Fail(_('Đang quay thì bị dừng giữa chừng (hết chỗ trống, đổi màn hình…). Phần đã quay vẫn được giữ, nên mở xem lại.') + LineEnding + RightStr(err, 400))
  else if not ok then
    Fail(_('Không quay được màn hình:') + LineEnding + err);
end;

procedure TRecordView.FillFiles;
var
  sr: TSearchRec;
  L: TStringList;
  d: string;
  i: Integer;
  parts: TStringArray;
begin
  L := TStringList.Create;
  try
    d := IncludeTrailingPathDelimiter(OutDir);
    if FindFirst(d + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if ((sr.Attr and faDirectory) = 0) and (FileKindOf(sr.Name) = fkVideo) then
          L.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', FileDateToDateTime(sr.Time)) + #9 + sr.Name + #9 + IntToStr(sr.Size));
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
    L.Sort;
    LstFiles.Items.BeginUpdate;
    try
      LstFiles.Items.Clear;
      for i := L.Count - 1 downto 0 do
      begin
        parts := L[i].Split([#9]);
        LstFiles.Items.Add(parts[1] + '   ·   ' + parts[0] + '   ·   ' + HumanBytes(StrToInt64Def(parts[2], 0)));
      end;
    finally
      LstFiles.Items.EndUpdate;
    end;
  finally
    L.Free;
  end;
end;

procedure TRecordView.FileOpen(Sender: TObject);
var
  nm: string;
begin
  if LstFiles.ItemIndex < 0 then
    Exit;
  nm := LstFiles.Items[LstFiles.ItemIndex];
  nm := Copy(nm, 1, Pos('   ·   ', nm) - 1);
  OpenInShell(IncludeTrailingPathDelimiter(OutDir) + nm);
end;

function TRecordView.HandleKey(Key: Word; Shift: TShiftState): Boolean;
begin
  Result := False;
  if (Key = VK_F9) and (Shift = []) then
  begin
    StartClick(nil);
    Result := True;
  end;
end;

function TRecordView.Accepts(const FN: string): Boolean;
begin
  Result := FileKindOf(FN) = fkVideo;
end;

procedure TRecordView.OpenFile(const FN: string);
begin
  OpenInShell(FN);
end;

end.

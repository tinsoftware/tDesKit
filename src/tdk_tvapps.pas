{ tDesKit – cửa sổ "Tắt app không dùng trên TV": liệt kê app trên TV, gạt để tắt / bật lại (không xóa, không mất dữ liệu). Việc nặng ở
  TTvApps (tdk_tvadb), chạy trong luồng nền; cửa sổ hỏi trạng thái theo bộ đếm giờ. }
unit tdk_tvapps;

{$mode objfpc}{$H+}

interface

uses
  Classes;

{ Names: danh sách "tên gói⇥tên app" TV đã báo, để hiện tên thay cho tên gói }
procedure TvAppsDialog(const Ip: string; Names: TStrings);

implementation

uses
  SysUtils, Math, StrUtils, Types, LCLType, Controls, Forms, Graphics, ExtCtrls, StdCtrls, Dialogs,
  tdk_ui, tdk_view, tdk_i18n, tdk_brand, tdk_tvadb;

type
  { danh sách app, mỗi dòng một công tắc }
  TAppRows = class(TCustomControl)
  private
    FHot, FCur: Integer;
    function RowH: Integer;
    function RowAt(Y: Integer): Integer;
    procedure SetCur(V: Integer);
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    List: TTvAppList;
    Busy: string;              // app đang đổi
    OnToggle: TNotifyEvent;
    constructor Create(AOwner: TComponent); override;
    procedure Fit;
    property Cur: Integer read FCur write SetCur;
  end;

  TTvAppsForm = class(TForm)
  private
    T: TTvApps;
    W: TWorker;
    Reading, Closing: Boolean;
    FNames: TStrings;
    Box: TScrollBox;
    Rows: TAppRows;
    LState: TLabel;
    BtnScan, BtnClose: TTdkButton;
    Tm: TTimer;
    function Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Pt: Integer = 10): TLabel;
    function Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
    procedure Say(const A: string; Bad: Boolean = False);
    procedure Fill;
    procedure WorkLoad;
    procedure WorkChange;
    procedure Scan(Sender: TObject);
    procedure Toggle(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure QueryClose(Sender: TObject; var CanClose: Boolean);
  public
    constructor Make(const Ip: string; Names: TStrings);
    destructor Destroy; override;
  end;

{ ───────── TAppRows ───────── }

constructor TAppRows.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := True;
  FHot := -1;
end;

function TAppRows.RowH: Integer;
begin
  Result := S(46);
end;

function TAppRows.RowAt(Y: Integer): Integer;
begin
  Result := Y div RowH;
  if (Y < 0) or (Result > High(List)) then
    Result := -1;
end;

procedure TAppRows.Fit;
begin
  Height := Max(1, Length(List)) * RowH;
  FCur := EnsureRange(FCur, 0, Max(0, High(List)));
  Invalidate;
end;

procedure TAppRows.SetCur(V: Integer);
var
  b: TScrollBox;
begin
  FCur := EnsureRange(V, 0, Max(0, High(List)));
  b := Parent as TScrollBox;
  if FCur * RowH < b.VertScrollBar.Position then
    b.VertScrollBar.Position := FCur * RowH
  else if (FCur + 1) * RowH > b.VertScrollBar.Position + b.ClientHeight then
    b.VertScrollBar.Position := (FCur + 1) * RowH - b.ClientHeight;
  Invalidate;
end;

procedure TAppRows.Paint;
var
  c: TCanvas;
  i, y, x, tw: Integer;
  t, nm: string;
  dim: Boolean;
begin
  c := Canvas;
  c.Font := Font;
  c.Brush.Style := bsSolid;
  c.Brush.Color := clWhite;
  c.FillRect(ClientRect);
  for i := 0 to High(List) do
  begin
    y := i * RowH;
    dim := List[i].Lock or List[i].Off;
    if (i = FHot) and not List[i].Lock or (i = FCur) and Focused then
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := ClrSoft;
      c.FillRect(Rect(0, y, Width, y + RowH));
    end;
    c.Pen.Color := ClrLine;
    c.Line(0, y + RowH - 1, Width, y + RowH - 1);
    if (i = FCur) and Focused then
    begin
      c.Pen.Color := ClrPrimary;
      c.Brush.Style := bsClear;
      c.Rectangle(0, y, Width, y + RowH - 1);
    end;
    // công tắc hoặc lý do khóa, ở mép phải
    x := Width - S(12) - S(38);
    c.Font.Style := [];
    c.Font.Size := FS(9);
    c.Brush.Style := bsClear;
    if List[i].Lock then
      t := _('TV cần app này')
    else if List[i].Id = Busy then
      t := _('đang đổi…')
    else
      t := IfThen(List[i].Off, _('Đã tắt'), _('Đang bật'));
    if List[i].Lock then
      x := Width - S(12);
    tw := c.TextWidth(t);
    c.Font.Color := ClrMuted;
    x := x - tw - IfThen(List[i].Lock, 0, S(10));
    c.TextOut(x, y + (RowH - c.TextHeight('Ậg')) div 2, t);   {noi18n}
    tw := x - S(20);
    if not List[i].Lock then
    begin
      x := Width - S(12) - S(38);
      c.Brush.Style := bsSolid;
      c.Brush.Color := IfThen(List[i].Off, HexToColor('#CBD5E1'), ClrPrimary);
      c.Pen.Color := c.Brush.Color;
      c.RoundRect(x, y + (RowH - S(20)) div 2, x + S(38), y + (RowH - S(20)) div 2 + S(20), S(20), S(20));
      c.Brush.Color := clWhite;
      c.Pen.Color := clWhite;
      if not List[i].Off then
        x := x + S(18);
      c.Ellipse(x + S(3), y + (RowH - S(14)) div 2, x + S(17), y + (RowH - S(14)) div 2 + S(14));
    end;
    c.Brush.Style := bsClear;
    nm := IfThen(List[i].Name <> '', List[i].Name, List[i].Id);
    c.Font.Size := FS(10);
    c.Font.Style := [fsBold];
    c.Font.Color := IfThen(dim, ClrMuted, ClrInk);
    c.TextRect(Rect(0, y, tw, y + RowH), S(12), y + S(5), nm);
    c.Font.Size := FS(8);
    c.Font.Style := [];
    c.Font.Color := ClrMuted;
    t := IfThen(List[i].Sys, _('đi kèm TV'), _('tự cài thêm'));
    if nm <> List[i].Id then
      t := t + '   ·   ' + List[i].Id;
    c.TextRect(Rect(0, y, tw, y + RowH - 1), S(12), y + S(25), t);
  end;
end;

procedure TAppRows.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  k := RowAt(Y);
  if k <> FHot then
  begin
    FHot := k;
    if (k >= 0) and not List[k].Lock then
      Cursor := crHandPoint
    else
      Cursor := crDefault;
    Invalidate;
  end;
end;

procedure TAppRows.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TAppRows.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  k := RowAt(Y);
  if (Button <> mbLeft) or (k < 0) then
    Exit;
  if CanFocus then
    SetFocus;
  Cur := k;
  if Assigned(OnToggle) then
    OnToggle(Self);
end;

procedure TAppRows.KeyDown(var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_UP: Cur := Cur - 1;
    VK_DOWN: Cur := Cur + 1;
    VK_HOME: Cur := 0;
    VK_END: Cur := High(List);
    VK_SPACE, VK_RETURN:
      if (Length(List) > 0) and Assigned(OnToggle) then
        OnToggle(Self);
  else
    inherited KeyDown(Key, Shift);
    Exit;
  end;
  Key := 0;
end;

procedure TAppRows.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TAppRows.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ ───────── TTvAppsForm ───────── }

function TTvAppsForm.Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Pt: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := B;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.ShowAccelChar := False;
  Result.Caption := A;
  Result.Font.Color := Col;
  Result.Font.Size := FS(Pt);
  Result.SetBounds(X, Y, AW, H);
end;

function TTvAppsForm.Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := B;
  Result.Kind := K;
  Result.Icon := AIcon;
  Result.Caption := A;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

constructor TTvAppsForm.Make(const Ip: string; Names: TStrings);
var
  hd, ft: TPanel;
  y: Integer;
  l: TLabel;
begin
  inherited CreateNew(nil);
  FNames := Names;
  T := TTvApps.Create;
  T.Ip := Ip;
  Caption := AppName + ' – ' + _('Tắt app không dùng trên TV');
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := Min(S(680), Screen.WorkAreaWidth - S(20));
  ClientHeight := Min(S(600), Screen.WorkAreaHeight - S(40));
  Font.Name := UIFontBody;
  Font.Size := FS(10);
  Color := clWhite;
  OnCloseQuery := @QueryClose;

  hd := TPanel.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.Height := S(66);
  hd.BevelOuter := bvNone;
  hd.Color := ClrNavy;
  l := Lab(hd, _('Tắt app không dùng trên TV'), S(20), S(4), ClientWidth - S(40), S(34), clWhite, 14);
  l.Font.Name := UIFontHead;
  l.Font.Style := [fsBold];
  Lab(hd, 'TV ' + Ip, S(20), S(38), ClientWidth - S(40), S(20), HexToColor('#94A3B8'));   {noi18n}

  ft := TPanel.Create(Self);
  ft.Parent := Self;
  ft.Align := alBottom;
  ft.Height := S(56);
  ft.BevelOuter := bvNone;
  ft.Color := ClrSoft;
  BtnClose := Btn(ft, _('Đóng'), '', bkGhost, @CloseClick);
  BtnClose.SetBounds(ClientWidth - S(16) - BtnClose.Width, S(10), BtnClose.Width, BtnClose.Height);
  BtnScan := Btn(ft, _('Lấy lại danh sách'), 'refresh-cw', bkLight, @Scan);
  BtnScan.SetBounds(S(16), S(10), BtnScan.Width, BtnScan.Height);

  y := hd.Height + S(8);
  Lab(Self, _('App tắt sẽ không chạy, không hiện trên màn hình TV; dữ liệu còn nguyên và bật lại lúc nào cũng được. Quảng cáo do hãng gắn sẵn trong màn hình chính có thể vẫn còn.'),
    S(18), y, ClientWidth - S(36), S(56), ClrMuted, 9);
  LState := Lab(Self, '', S(18), y + S(58), ClientWidth - S(36), S(58), ClrInk);
  y := y + S(118);
  Box := TScrollBox.Create(Self);
  Box.Parent := Self;
  Box.BorderStyle := bsNone;
  Box.HorzScrollBar.Visible := False;
  Box.VertScrollBar.Tracking := True;
  Box.Color := clWhite;
  Box.SetBounds(S(18), y, ClientWidth - S(28), ClientHeight - ft.Height - y - S(4));
  Rows := TAppRows.Create(Self);
  Rows.Parent := Box;
  Rows.SetBounds(0, 0, Box.Width - S(22), S(46));
  Rows.OnToggle := @Toggle;
  Rows.Visible := False;
  Tm := TTimer.Create(Self);
  Tm.Interval := 250;
  Tm.OnTimer := @TimerTick;
  Scan(nil);
end;

destructor TTvAppsForm.Destroy;
begin
  T.Cancel;
  if W <> nil then
  begin
    W.WaitFor;
    W.Free;
  end;
  T.Close;
  T.Free;
  inherited Destroy;
end;

procedure TTvAppsForm.Say(const A: string; Bad: Boolean);
begin
  LState.Font.Color := IfThen(Bad, ClrDanger, ClrInk);
  LState.Caption := A;
end;

procedure TTvAppsForm.WorkLoad;
begin
  T.Load;
end;

procedure TTvAppsForm.WorkChange;
begin
  T.Change;
end;

procedure TTvAppsForm.Fill;
var
  i, k: Integer;
begin
  for i := 0 to High(T.List) do
    for k := 0 to FNames.Count - 1 do
      if StartsStr(T.List[i].Id + #9, FNames[k]) then
        T.List[i].Name := Copy(FNames[k], Length(T.List[i].Id) + 2, 80);
  Rows.List := Copy(T.List);
  Rows.Busy := '';
  Rows.Visible := Length(Rows.List) > 0;
  Rows.Fit;
end;

procedure TTvAppsForm.Scan(Sender: TObject);
begin
  if W <> nil then
    Exit;
  Say(IfThen(AdbReady, _('Đang nối TV…'), _('Đang tải công cụ ADB của Google (khoảng 8 MB, một lần) rồi nối TV…')));
  BtnScan.Enabled := False;
  Reading := True;
  T.Port := 0;
  W := TWorker.Create(@WorkLoad);
end;

procedure TTvAppsForm.Toggle(Sender: TObject);
var
  a: TTvApp;
  n: string;
begin
  if (W <> nil) or (Rows.Cur > High(Rows.List)) then
    Exit;
  a := Rows.List[Rows.Cur];
  if a.Lock then
  begin
    Say(_('TV cần app này nên không cho tắt.'));
    Exit;
  end;
  n := IfThen(a.Name <> '', a.Name, a.Id);
  if a.Sys and not a.Off then
    if MessageDlg(AppName, Format(_('Tắt "%s"? App này đi kèm TV. Nếu không chắc nó làm gì thì nên để yên. Tắt rồi mà TV thiếu tính năng nào đó thì vào lại đây bật lên.'), [n]),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
  T.Pick := a.Id;
  T.PickOff := not a.Off;
  Rows.Busy := a.Id;
  Rows.Invalidate;
  Say(Format(IfThen(T.PickOff, _('Đang tắt %s…'), _('Đang bật lại %s…')), [n]));
  BtnScan.Enabled := False;
  Reading := False;
  W := TWorker.Create(@WorkChange);
end;

procedure TTvAppsForm.TimerTick(Sender: TObject);
var
  e, n: string;
  a: TTvApp;
  k: Integer;
begin
  if (W <> nil) and not W.Finished then
  begin
    if T.Wait = twAllow then
      Say(_('Nhìn lên TV: tích "Luôn cho phép từ máy tính này" rồi chọn Cho phép.'));
    Exit;
  end;
  if W = nil then
    Exit;
  W.WaitFor;
  e := W.Err;
  FreeAndNil(W);
  if Closing then
  begin
    ModalResult := mrCancel;
    Exit;
  end;
  BtnScan.Enabled := True;
  if e = '' then
    e := T.Err;
  Fill;
  if e <> '' then
  begin
    Say(e, True);
    Exit;
  end;
  if Reading then
  begin
    k := 0;
    for a in T.List do
      k := k + Ord(a.Off);
    Say(Format(_('%d app, %d đang tắt. Bấm vào một app để tắt hoặc bật lại.'), [Length(T.List), k]));
    if Rows.Visible and Rows.CanFocus then
      Rows.SetFocus;
    Exit;
  end;
  n := T.Pick;
  for a in T.List do
    if (a.Id = T.Pick) and (a.Name <> '') then
      n := a.Name;
  Say(Format(IfThen(T.PickOff, _('Đã tắt %s.'), _('Đã bật lại %s.')), [n]));
end;

procedure TTvAppsForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TTvAppsForm.QueryClose(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := W = nil;
  if CanClose then
    Exit;
  T.Cancel;                    // luồng nền xong thì TimerTick đóng cửa sổ
  Closing := True;
end;

procedure TvAppsDialog(const Ip: string; Names: TStrings);
var
  f: TTvAppsForm;
begin
  f := TTvAppsForm.Make(Ip, Names);
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

end.

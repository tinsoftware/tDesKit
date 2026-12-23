{ tDesKit – cửa sổ "Cài app lên TV": 1 chuẩn bị trên TV (hình minh họa từng bước) → 2 chọn TV dò được trong mạng → 3 cài, chờ bấm Cho phép
  trên TV, xong thì ghép luôn. Việc nặng ở TTvInstall (tdk_tvadb), chạy trong luồng nền; cửa sổ hỏi trạng thái theo bộ đếm giờ. }
unit tdk_tvinstall;

{$mode objfpc}{$H+}

interface

{ True = đã cài xong; TV nằm đầu danh sách đã dùng (LoadTvAddr). Paired = không cần PIN }
function InstallTvDialog(const StartIp: string; out Paired: Boolean): Boolean;

implementation

uses
  Classes, SysUtils, Math, StrUtils, Types, Controls, Forms, Graphics, ExtCtrls, StdCtrls, Dialogs,
  tdk_ui, tdk_field, tdk_view, tdk_i18n, tdk_brand, tdk_tvcore, tdk_tvfind, tdk_tvadb;

type
  { một bước có hình màn hình TV }
  TTvCard = class(TCustomControl)
  protected
    procedure Paint; override;
  public
    No: Integer;               // 0 = không đánh số
    Head, Body, Screen, Mark: string;
    Lines: TStringArray;       // dòng trên màn hình TV; '>' đứng đầu = đang chọn, '+' = công tắc bật
    constructor Create(AOwner: TComponent); override;
  end;

  { các việc của bước 3 }
  TTvSteps = class(TCustomControl)
  protected
    procedure Paint; override;
  public
    T: TTvInstall;
    Run: Boolean;
    Tick: Integer;
    constructor Create(AOwner: TComponent); override;
  end;

  TTvInstallForm = class(TForm)
  private
    T: TTvInstall;
    Found: TTvFounds;
    W: TWorker;
    Scanning, Closing: Boolean;
    Page: Integer;
    Pages: array[0..2] of TScrollBox;   // màn hình thấp + chữ lớn thì cuộn
    PgW, PgH: Integer;         // cỡ bố trí bên trong (không nhỏ hơn mức đọc được)
    LSub, LFind, LState, LCode, LPort, LNoPair: TLabel;
    Lst: TListBox;
    EIp, ECode, EPort: TEdit;
    CPair: TCheckBox;
    BtnScan, BtnBack, BtnNext, BtnClose: TTdkButton;
    Steps: TTvSteps;
    Ask: TTvCard;
    Tm: TTimer;
    function Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Bold: Boolean = False; Pt: Integer = 10): TLabel;
    function Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
    procedure Build1;
    procedure Build2;
    procedure Build3;
    procedure GoPage(I: Integer);
    procedure Foot;
    procedure WorkFind;
    procedure WorkRun;
    procedure Scan(Sender: TObject);
    procedure FillList;
    procedure PickTv(Sender: TObject);
    procedure PairClick(Sender: TObject);
    procedure StartRun;
    procedure NextClick(Sender: TObject);
    procedure BackClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure QueryClose(Sender: TObject; var CanClose: Boolean);
  public
    constructor Make(const StartIp: string);
    destructor Destroy; override;
  end;

{ chữ xuống dòng trong khung; trả về Y kế tiếp }
function DrawWrap(C: TCanvas; const A: string; const R: TRect): Integer;
var
  ln, wd: string;
  p: TStringArray;
  h: Integer;
begin
  Result := R.Top;
  h := C.TextHeight('Ậg') + S(2);   {noi18n}
  ln := '';
  p := A.Split([' ']);
  for wd in p do
  begin
    if (ln <> '') and (C.TextWidth(ln + ' ' + wd) > R.Width) then
    begin
      C.TextOut(R.Left, Result, ln);
      Result := Result + h;
      ln := wd;
    end
    else
      ln := ln + IfThen(ln <> '', ' ') + wd;
  end;
  C.TextOut(R.Left, Result, ln);
  Result := Result + h;
end;

{ ───────── TTvCard ───────── }

constructor TTvCard.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TTvCard.Paint;
var
  c: TCanvas;
  tv, r: TRect;
  i, y, h, x: Integer;
  l: string;
  sel, tog: Boolean;
begin
  c := Canvas;
  c.Font := Font;
  c.Brush.Color := clWhite;
  c.FillRect(ClientRect);
  c.Brush.Color := ClrSoft;
  c.Pen.Color := ClrLine;
  c.RoundRect(0, 0, Width, Height, S(12), S(12));
  // màn hình TV thu nhỏ
  tv := Bounds(S(12), S(12), S(172), Height - S(24));
  c.Brush.Color := ClrNavy;
  c.Pen.Color := ClrNavy;
  c.RoundRect(tv.Left, tv.Top, tv.Right, tv.Bottom, S(8), S(8));
  c.Brush.Style := bsClear;
  c.Font.Name := UIFontBody;
  c.Font.Size := FS(8);
  c.Font.Style := [fsBold];
  c.Font.Color := HexToColor('#94A3B8');
  if c.TextWidth(Screen) > tv.Width - S(16) then
    c.Font.Size := FS(7);
  c.TextOut(tv.Left + S(10), tv.Top + S(7), Screen);
  c.Font.Size := FS(8);
  y := tv.Top + S(25);
  h := S(20);
  for l in Lines do
  begin
    sel := StartsStr('>', l);
    tog := Pos('+', l) in [1, 2];
    r := Rect(tv.Left + S(6), y, tv.Right - S(6), y + h);
    if sel then
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := ClrPrimary;
      c.Pen.Color := ClrPrimary;
      c.RoundRect(r.Left, r.Top, r.Right, r.Bottom, S(6), S(6));
      c.Brush.Style := bsClear;
    end;
    c.Font.Style := [];
    c.Font.Color := IfThen(sel, clWhite, HexToColor('#CBD5E1'));
    c.TextOut(r.Left + S(6), y + (h - c.TextHeight('Ag')) div 2, Copy(l, 1 + Ord(sel) + Ord(tog), 100));
    if tog then
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := HexToColor('#22C55E');
      c.Pen.Color := c.Brush.Color;
      x := r.Right - S(26);
      c.RoundRect(x, y + S(5), x + S(20), y + S(15), S(10), S(10));
      c.Brush.Color := clWhite;
      c.Pen.Color := clWhite;
      c.Ellipse(x + S(11), y + S(6), x + S(19), y + S(14));
      c.Brush.Style := bsClear;
    end;
    y := y + h + S(1);
  end;
  if Mark <> '' then
  begin
    c.Font.Style := [fsBold];
    x := c.TextWidth(Mark) + S(14);
    c.Brush.Style := bsSolid;
    c.Brush.Color := HexToColor('#FACC15');
    c.Pen.Color := c.Brush.Color;
    r := Rect(tv.Right - x - S(6), tv.Bottom - S(24), tv.Right - S(6), tv.Bottom - S(5));
    c.RoundRect(r.Left, r.Top, r.Right, r.Bottom, S(8), S(8));
    c.Brush.Style := bsClear;
    c.Font.Color := ClrNavy;
    c.TextOut(r.Left + S(7), r.Top + (r.Height - c.TextHeight('Ag')) div 2, Mark);
  end;
  // chữ
  x := tv.Right + S(14);
  y := S(12);
  if No > 0 then
  begin
    c.Brush.Style := bsSolid;
    c.Brush.Color := ClrPrimary;
    c.Pen.Color := ClrPrimary;
    c.Ellipse(x, y, x + S(22), y + S(22));
    c.Brush.Style := bsClear;
    c.Font.Style := [fsBold];
    c.Font.Size := FS(10);
    c.Font.Color := clWhite;
    l := IntToStr(No);
    c.TextOut(x + (S(22) - c.TextWidth(l)) div 2, y + (S(22) - c.TextHeight(l)) div 2, l);
  end;
  c.Font.Style := [fsBold];
  c.Font.Size := FS(11);
  c.Font.Color := ClrInk;
  y := DrawWrap(c, Head, Rect(x + IfThen(No > 0, S(30), 0), y + S(1), Width - S(12), Height)) + S(4);
  c.Font.Style := [];
  c.Font.Size := FS(9);
  c.Font.Color := ClrText;
  DrawWrap(c, Body, Rect(x, Max(y, S(40)), Width - S(12), Height));
end;

{ ───────── TTvSteps ───────── }

constructor TTvSteps.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TTvSteps.Paint;
var
  i: TTvStep;
  y, x: Integer;
  c: TCanvas;
  st: Integer;                 // 0 chưa tới · 1 đang làm · 2 xong · 3 lỗi

  function Name(K: TTvStep): string;
  begin
    case K of
      tsTool: Result := _('Chuẩn bị công cụ ADB của Google (lần đầu tải khoảng 8 MB)');
      tsApk: Result := _('Tải app tDesKit cho TV');
      tsConnect: Result := _('Nối với TV');
      tsInstall: Result := _('Cài app');
      tsGrant: Result := _('Cấp quyền: màn hình chờ, tự hiện khi mở TV, tự cập nhật');
    else
      Result := _('Mở app và ghép với máy này');
    end;
  end;

begin
  c := Canvas;
  c.Brush.Color := clWhite;
  c.FillRect(ClientRect);
  c.Font := Font;
  c.Font.Size := FS(10);
  y := 0;
  for i := tsTool to tsPair do
  begin
    if i < T.Step then
      st := 2
    else if i > T.Step then
      st := 0
    else if Run then
      st := 1
    else
      st := 3;
    x := S(11);
    c.Brush.Style := bsSolid;
    c.Pen.Width := 1;
    c.Pen.Color := ClrLine;
    c.Brush.Color := ClrSoft;
    case st of
      1: c.Brush.Color := IfThen(Odd(Tick), HexToColor('#93C5FD'), ClrPrimary);
      2: c.Brush.Color := HexToColor('#16A34A');
      3: c.Brush.Color := HexToColor('#DC2626');
    end;
    if st > 0 then
      c.Pen.Color := c.Brush.Color;
    c.Ellipse(x - S(9), y + S(4), x + S(9), y + S(22));
    if st = 2 then
      DrawIcon(c, 'check', 'W', x - S(6), y + S(7), S(12))
    else if st = 3 then
      DrawIcon(c, 'x', 'W', x - S(6), y + S(7), S(12));
    c.Brush.Style := bsClear;
    c.Font.Color := IfThen(st = 0, ClrMuted, ClrInk);
    c.Font.Style := [];
    if st = 1 then
      c.Font.Style := [fsBold];
    c.TextOut(S(32), y + (S(26) - c.TextHeight('Ag')) div 2, Name(i));
    y := y + S(28);
  end;
end;

{ ───────── TTvInstallForm ───────── }

function TTvInstallForm.Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Bold: Boolean; Pt: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := B;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.ShowAccelChar := False;
  Result.Caption := A;
  Result.Font.Color := Col;
  Result.Font.Size := FS(Pt);
  if Bold then
    Result.Font.Style := [fsBold];
  Result.SetBounds(X, Y, AW, H);
end;

function TTvInstallForm.Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := B;
  Result.Kind := K;
  Result.Icon := AIcon;
  Result.Caption := A;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

constructor TTvInstallForm.Make(const StartIp: string);
var
  hd, ft: TPanel;
  i: Integer;
begin
  inherited CreateNew(nil);
  T := TTvInstall.Create;
  Caption := AppName + ' – ' + _('Cài app lên TV');
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := Min(S(820), Screen.WorkAreaWidth - S(20));
  ClientHeight := Min(S(560), Screen.WorkAreaHeight - S(40));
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
  Lab(hd, _('Cài app lên TV'), S(20), S(4), S(700), S(34), clWhite, True, 14).Font.Name := UIFontHead;
  LSub := Lab(hd, '', S(20), S(38), S(780), S(20), HexToColor('#94A3B8'));

  ft := TPanel.Create(Self);
  ft.Parent := Self;
  ft.Align := alBottom;
  ft.Height := S(56);
  ft.BevelOuter := bvNone;
  ft.Color := ClrSoft;
  BtnClose := Btn(ft, _('Đóng'), '', bkGhost, @CloseClick);
  BtnBack := Btn(ft, _('Quay lại'), 'arrow-left', bkLight, @BackClick);
  BtnNext := Btn(ft, _('Tiếp tục'), 'arrow-right', bkPrimary, @NextClick);

  for i := 0 to 2 do
  begin
    Pages[i] := TScrollBox.Create(Self);
    Pages[i].Parent := Self;
    Pages[i].BorderStyle := bsNone;
    Pages[i].HorzScrollBar.Visible := False;
    Pages[i].VertScrollBar.Tracking := True;
    Pages[i].Color := clWhite;
    Pages[i].Visible := False;
    Pages[i].SetBounds(0, hd.Height, ClientWidth, ClientHeight - hd.Height - ft.Height);
  end;
  PgH := Max(Pages[0].Height, S(430));
  PgW := ClientWidth - IfThen(PgH > Pages[0].Height, S(18), 0);
  Build1;
  Build2;
  Build3;
  EIp.Text := StartIp;
  Tm := TTimer.Create(Self);
  Tm.Interval := 250;
  Tm.OnTimer := @TimerTick;
  GoPage(0);
end;

destructor TTvInstallForm.Destroy;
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

procedure TTvInstallForm.Build1;
var
  cw, ch, i, cols: Integer;

  procedure Card(const AHead, ABody, AScreen: string; const L: TStringArray; const AMark: string);
  var
    c: TTvCard;
  begin
    c := TTvCard.Create(Self);
    c.Parent := Pages[0];
    c.No := i + 1;
    c.Head := AHead;
    c.Body := ABody;
    c.Screen := AScreen;
    c.Lines := L;
    c.Mark := AMark;
    c.SetBounds(S(16) + (i mod cols) * (cw + S(12)), S(12) + (i div cols) * (ch + S(12)), cw, ch);
    Inc(i);
  end;

begin
  cols := IfThen(PgW < S(760), 1, 2);
  cw := (PgW - S(20) - cols * S(12)) div cols;
  ch := Min(S(168), (PgH - S(110)) div 2);
  i := 0;
  Card(_('Mở Cài đặt'), _('Bấm nút Home trên remote, rồi chọn biểu tượng bánh răng ở góc trên của màn hình.'),
    _('Màn hình chính'), [_('Ứng dụng'), _('Đầu vào'), '>' + _('Cài đặt')], '');
  Card(_('Vào Giới thiệu'), _('Chọn Hệ thống › Giới thiệu. Trên TV đời cũ là Tùy chọn thiết bị › Giới thiệu.'),
    _('Hệ thống'), [_('Ngày và giờ'), _('Ngôn ngữ'), '>' + _('Giới thiệu')], '');
  Card(_('Bấm OK 7 lần'), _('Kéo xuống dòng "Bản dựng hệ điều hành Android TV" rồi bấm OK liền 7 lần, tới khi TV báo bạn đã là nhà phát triển.'),
    _('Giới thiệu'), [_('Tên thiết bị'), _('Kiểu máy'), '>' + _('Bản dựng hệ điều hành')], _('OK × 7'));
  Card(_('Bật Gỡ lỗi'), _('Bấm Back về Hệ thống, mở "Tùy chọn cho nhà phát triển", bật "Gỡ lỗi qua USB". Có "Gỡ lỗi không dây" thì bật luôn.'),
    _('Tùy chọn cho nhà phát triển'), ['+' + _('Gỡ lỗi không dây'), '>+' + _('Gỡ lỗi qua USB')], '');
  Lab(Pages[0], _('Chỉ làm một lần. Không cần dây cáp: máy tính và TV chung mạng là được. Mỗi hãng có thể đặt tên mục hơi khác. Cài xong bạn có thể tắt Gỡ lỗi.'),
    S(18), S(12) + (4 div cols) * (ch + S(12)), PgW - S(36), S(44), ClrMuted);
end;

procedure TTvInstallForm.Build2;
var
  b: TScrollBox;
  x, aw, lh: Integer;
begin
  b := Pages[1];
  aw := PgW - S(36);
  LFind := Lab(b, '', S(18), S(8), aw - S(130), S(44), ClrInk, True, 10);
  BtnScan := Btn(b, _('Dò lại'), 'refresh-cw', bkLight, @Scan);
  BtnScan.SetBounds(PgW - S(18) - BtnScan.Width, S(8), BtnScan.Width, BtnScan.Height);
  lh := Max(S(70), PgH - S(290));
  Lst := TListBox.Create(Self);
  Lst.Parent := b;
  Lst.SetBounds(S(18), S(54), aw, lh);
  Lst.OnClick := @PickTv;
  WrapBox(Lst);
  x := S(54) + lh + S(12);
  Lab(b, _('Địa chỉ IP của TV'), S(18), x, S(200), S(20), ClrText);
  EIp := TEdit.Create(Self);
  EIp.Parent := b;
  EIp.TextHint := '192.168.1.20';
  EIp.SetBounds(S(18), x + S(20), S(200), S(34));
  Lab(b, _('Không thấy TV trong danh sách thì nhập tay. Xem IP trên TV: Cài đặt › Mạng và Internet › chọn mạng đang nối.'), S(234), x + S(16), aw - S(218),
    S(42), ClrMuted);
  x := x + S(64);
  CPair := TCheckBox.Create(Self);
  CPair.Parent := b;
  CPair.Caption := _('TV chỉ có "Gỡ lỗi không dây" (cần mã ghép nối 6 số)');
  CPair.SetBounds(S(18), x, aw, S(26));
  CPair.OnChange := @PairClick;
  x := x + S(30);
  LCode := Lab(b, _('Mã ghép nối'), S(18), x, S(110), S(20), ClrText);
  ECode := TEdit.Create(Self);
  ECode.Parent := b;
  ECode.TextHint := '123456';
  ECode.SetBounds(S(18), x + S(20), S(110), S(34));
  LPort := Lab(b, _('Cổng ghép'), S(138), x, S(80), S(20), ClrText);
  EPort := TEdit.Create(Self);
  EPort.Parent := b;
  EPort.TextHint := '37123';
  EPort.SetBounds(S(138), x + S(20), S(80), S(34));
  LNoPair := Lab(b, _('Trên TV: Gỡ lỗi không dây › Ghép nối thiết bị bằng mã ghép nối. TV hiện mã 6 số và địa chỉ dạng 192.168.1.20:37123 – cổng ghép là số sau dấu hai chấm. Để nguyên hộp đó trên TV rồi bấm Cài.'),
    S(234), x, aw - S(218), S(62), ClrMuted);
  x := x + S(62);
  Lab(b, _('Để cài, app tải công cụ ADB chính thức của Google (khoảng 8 MB) một lần duy nhất. Không dùng tính năng này thì không tải.'), S(18), x, aw, S(40), ClrMuted, False, 9);
  PairClick(nil);
end;

procedure TTvInstallForm.Build3;
var
  b: TScrollBox;
begin
  b := Pages[2];
  Steps := TTvSteps.Create(Self);
  Steps.Parent := b;
  Steps.T := T;
  Steps.SetBounds(S(18), S(14), PgW - S(36), S(170));
  LState := Lab(b, '', S(18), S(192), PgW - S(36), PgH - S(200), ClrText);
  Ask := TTvCard.Create(Self);
  Ask.Parent := b;
  Ask.Head := _('Nhìn lên TV và bấm Cho phép');
  Ask.Body := _('TV đang hỏi có cho máy tính này gỡ lỗi không. Dùng remote tích "Luôn cho phép từ máy tính này", rồi chọn Cho phép. App tự làm tiếp.');
  Ask.Screen := _('Cho phép gỡ lỗi?');
  Ask.Lines := ['+' + _('Luôn cho phép'), '>' + _('Cho phép'), _('Hủy')];
  Ask.SetBounds(S(18), S(192), PgW - S(36), Min(S(120), PgH - S(200)));
  Ask.Visible := False;
end;

procedure TTvInstallForm.GoPage(I: Integer);
var
  k: Integer;
begin
  Page := I;
  for k := 0 to 2 do
    Pages[k].Visible := k = I;
  case I of
    0: LSub.Caption := _('Bước 1 / 3 – Chuẩn bị trên TV (khoảng 2 phút, bằng remote)');
    1: LSub.Caption := _('Bước 2 / 3 – Chọn TV');
  else
    LSub.Caption := _('Bước 3 / 3 – Cài app');
  end;
  Foot;
  if (I = 1) and (Length(Found) = 0) then
    Scan(nil);
end;

procedure TTvInstallForm.Foot;
var
  x: Integer;
  run, done: Boolean;
begin
  run := (Page = 2) and (W <> nil);
  done := (Page = 2) and not run and (T.Step = tsDone);
  BtnClose.Caption := IfThen(run, _('Dừng'), _('Đóng'));
  BtnClose.Visible := not done;
  BtnBack.Visible := (Page > 0) and not run and not done;
  BtnNext.Visible := not run;
  case Page of
    0: BtnNext.Caption := _('Đã bật xong, tìm TV');
    1: BtnNext.Caption := _('Cài');
  else
    BtnNext.Caption := IfThen(done, _('Xong'), _('Thử lại'));
  end;
  BtnNext.Icon := IfThen(Page = 0, 'arrow-right', IfThen(Page = 1, 'download', IfThen(done, 'check', 'refresh-cw')));
  BtnClose.FitWidth;
  BtnNext.FitWidth;
  x := ClientWidth - S(16) - BtnNext.Width;
  BtnNext.SetBounds(x, S(10), BtnNext.Width, BtnNext.Height);
  BtnBack.SetBounds(x - S(8) - BtnBack.Width, S(10), BtnBack.Width, BtnBack.Height);
  BtnClose.SetBounds(S(16), S(10), BtnClose.Width, BtnClose.Height);
end;

{ ── dò TV ── }

procedure TTvInstallForm.WorkFind;
begin
  Found := T.Find(True);
end;

procedure TTvInstallForm.WorkRun;
begin
  T.Run;
end;

procedure TTvInstallForm.Scan(Sender: TObject);
begin
  if W <> nil then
    Exit;
  LFind.Caption := IfThen(AdbReady, _('Đang dò TV trong mạng…'), _('Đang tải công cụ ADB rồi dò TV trong mạng…'));
  BtnScan.Enabled := False;
  Scanning := True;
  W := TWorker.Create(@WorkFind);
end;

procedure TTvInstallForm.FillList;
var
  f: TTvFound;
  k, i, live: Integer;
  t1, ln, ip: string;
  has: Boolean;
  L: TStringList;
begin
  live := Length(Found);
  // TV đã nhớ mà không trả lời vẫn hiện, để biết vì sao và chọn thử được
  L := TStringList.Create;
  LoadTvList(L);
  for ln in L do
  begin
    ip := Copy(ln, 1, Pos(':', StringReplace(ln, #9, ':', []) + ':') - 1);
    has := False;
    for f in Found do
      has := has or (f.Ip = ip);
    if has or not LanIp(ip) then
      Continue;
    f := Default(TTvFound);
    f.Ip := ip;
    f.Name := Copy(ln, Pos(#9, ln + #9) + 1, 60);
    f.AdbPort := -1;
    Insert(f, Found, Length(Found));
  end;
  L.Free;
  Lst.Items.BeginUpdate;
  try
    Lst.Items.Clear;
    for f in Found do
    begin
      t1 := IfThen(f.Name <> '', f.Name, _('Thiết bị Android')) + '   ·   ' + f.Ip + '   ·   ';
      if f.AdbPort < 0 then
        t1 := IfThen(f.Name <> '', f.Name, _('TV đã nhớ')) + '   ·   ' + f.Ip + '   ·   ' + _('không trả lời')
      else if f.AdbPort = 0 then
        t1 := t1 + _('chưa bật Gỡ lỗi – xem bước 1')
      else if f.NeedPair then
        t1 := t1 + _('Gỡ lỗi không dây – cần mã ghép nối')
      else
        t1 := t1 + _('sẵn sàng cài');
      if f.AppVer <> '' then
        t1 := t1 + '   ·   ' + Format(_('đang có tDesKit %s'), [f.AppVer]);
      Lst.Items.Add(t1);
    end;
  finally
    Lst.Items.EndUpdate;
  end;
  if (live = 0) and (Length(TvNets) = 0) then
    LFind.Caption := _('Máy tính này chưa nối mạng nội bộ nào. Nối cùng mạng với TV rồi bấm Dò lại.')
  else if live = 0 then
    LFind.Caption := Format(_('Chưa thấy TV nào trong mạng %s. Bật màn hình TV, xem IP trên TV có cùng dải này không rồi bấm Dò lại.'), [string.Join(', ', TvNets)])
  else
    LFind.Caption := Format(_('Tìm thấy %d thiết bị – chọn TV cần cài'), [live]);
  // chọn sẵn: đúng IP đang nhập, không thì TV đầu tiên cài được ngay
  k := -1;
  for i := High(Found) downto 0 do
    if (Trim(EIp.Text) = Found[i].Ip) or ((Trim(EIp.Text) = '') and (Found[i].AdbPort > 0)) then
      k := i;
  Lst.ItemIndex := k;
  if k >= 0 then
    PickTv(nil);
end;

procedure TTvInstallForm.PickTv(Sender: TObject);
var
  k: Integer;
begin
  k := Lst.ItemIndex;
  if (k < 0) or (k > High(Found)) then
    Exit;
  EIp.Text := Found[k].Ip;
  CPair.Checked := Found[k].NeedPair;
  PairClick(nil);
end;

procedure TTvInstallForm.PairClick(Sender: TObject);
begin
  LCode.Visible := CPair.Checked;
  LPort.Visible := CPair.Checked;
  LNoPair.Visible := CPair.Checked;
  // control bọc viền (lớp chèn) tự theo Visible của ô nhập
  ECode.Visible := CPair.Checked;
  EPort.Visible := CPair.Checked;
end;

{ ── cài ── }

procedure TTvInstallForm.StartRun;
var
  a: string;
  i, p: Integer;
begin
  a := Trim(EIp.Text);
  T.Port := 5555;
  p := Pos(':', a);
  if p > 0 then
  begin
    T.Port := StrToIntDef(Copy(a, p + 1, 9), 5555);
    a := Copy(a, 1, p - 1);
  end;
  for i := 0 to High(Found) do
    if (Found[i].Ip = a) and (p = 0) and (Found[i].AdbPort > 0) then
      T.Port := Found[i].AdbPort;
  if Length(a.Split(['.'])) <> 4 then
  begin
    MessageDlg(AppName, _('Chọn TV trong danh sách, hoặc nhập địa chỉ IP của TV, VD 192.168.1.20.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  T.Ip := a;
  T.PairCode := '';
  T.PairPort := 0;
  if CPair.Checked and (Trim(ECode.Text) <> '') then
  begin
    T.PairCode := StringReplace(Trim(ECode.Text), ' ', '', [rfReplaceAll]);
    T.PairPort := StrToIntDef(Trim(EPort.Text), 0);
    if (Length(T.PairCode) <> 6) or (T.PairPort <= 0) or (T.PairPort > 65535) then
    begin
      MessageDlg(AppName, _('Nhập đủ mã ghép nối 6 số và cổng ghép đang hiện trên TV.'), mtInformation, [mbOK], 0);
      Exit;
    end;
  end;
  T.Step := tsTool;
  T.Err := '';
  LState.Caption := '';
  Scanning := False;
  Steps.Run := True;
  W := TWorker.Create(@WorkRun);
  GoPage(2);
end;

procedure TTvInstallForm.TimerTick(Sender: TObject);
var
  e, m: string;
begin
  if Page = 2 then
  begin
    if W <> nil then
    begin
      Inc(Steps.Tick);
      Steps.Invalidate;
    end;
    Ask.Visible := (W <> nil) and (T.Wait = twAllow);
    if (W <> nil) and (T.Step = tsPair) and (LState.Caption = '') then
    begin
      LState.Font.Color := ClrText;
      LState.Caption := _('App đã cài xong, đang chờ app mở trên TV để ghép với máy này – có thể mất 1–2 phút.') + ' ' + _('App chưa tự mở thì mở bằng remote. Không muốn chờ thì bấm Dừng: app vẫn còn trên TV, lần đầu gửi thì nhập mã PIN.');
    end;
  end;
  if (W = nil) or not W.Finished then
    Exit;
  W.WaitFor;
  e := W.Err;
  FreeAndNil(W);
  if Closing then
  begin
    ModalResult := mrCancel;
    Exit;
  end;
  if Scanning then
  begin
    Scanning := False;
    BtnScan.Enabled := True;
    FillList;
    Exit;
  end;
  Ask.Visible := False;
  Steps.Run := False;
  Steps.Invalidate;
  if e = '' then
    e := T.Err;
  if (e = '') and (T.Step = tsDone) then
  begin
    m := Format(_('Đã cài tDesKit %s lên %s.'), [T.AppVer, IfThen(T.Model <> '', T.Model + ' (' + T.Ip + ')', T.Ip)]) + LineEnding;
    if T.Paired then
      m := m + _('TV đã ghép với máy này: soạn màn hình rồi bấm Gửi sang TV, không cần PIN.')
    else
      m := m + _('Mã PIN đang hiện trên TV: nhập mã đó ở ô Mã PIN rồi bấm Gửi sang TV.');
    m := m + LineEnding + _('Để làm màn hình chờ: trên TV, chọn "Đặt làm màn hình chờ" trong app tDesKit.');
    if T.Skipped <> '' then
      m := m + LineEnding + Format(_('TV này không cho cấp quyền: %s. Các tính năng khác vẫn dùng được.'), [T.Skipped]);
    if T.OldApp then
      m := m + LineEnding + _('TV còn bản thử cũ tên tTVKit – gỡ trong Cài đặt › Ứng dụng.');
    m := m + LineEnding + _('Nên tắt lại Gỡ lỗi trên TV.');
    LState.Font.Color := ClrText;
    LState.Caption := m;
  end
  else
  begin
    LState.Font.Color := ClrDanger;
    LState.Caption := e;
  end;
  Foot;
end;

procedure TTvInstallForm.NextClick(Sender: TObject);
begin
  if Page = 0 then
    GoPage(1)
  else if (Page = 2) and (T.Step = tsDone) then
    ModalResult := mrOk
  else if W <> nil then
    MessageDlg(AppName, _('Đang dò TV – chờ xong rồi bấm Cài.'), mtInformation, [mbOK], 0)
  else
    StartRun;
end;

procedure TTvInstallForm.BackClick(Sender: TObject);
begin
  if Page > 0 then
    GoPage(Page - 1);
end;

procedure TTvInstallForm.CloseClick(Sender: TObject);
begin
  if (Page = 2) and (W <> nil) then
  begin
    T.Cancel;                  // dừng: ở lại cửa sổ để thử lại
    BtnClose.Caption := _('Đang dừng…');
    BtnClose.FitWidth;
  end
  else
    Close;
end;

procedure TTvInstallForm.QueryClose(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := W = nil;
  if CanClose then
    Exit;
  T.Cancel;                    // luồng nền xong thì TimerTick đóng cửa sổ
  Closing := True;
end;

function InstallTvDialog(const StartIp: string; out Paired: Boolean): Boolean;
var
  f: TTvInstallForm;
begin
  f := TTvInstallForm.Make(StartIp);
  try
    f.ShowModal;
    Result := (f.Page = 2) and (f.T.Step = tsDone);
    Paired := f.T.Paired;
  finally
    f.Free;
  end;
end;

end.

{ tDesKit – cửa sổ chính: thanh đầu tGKIT (Ngôn ngữ · Cỡ chữ · Hướng dẫn F1 · Giới thiệu · Cài đặt Ctrl+, · Cập nhật) +
  thanh trạng thái (trạng thái trái · ô giới thiệu app tinsoftware phải) + màn hình chính các thẻ chế độ; bấm thẻ / kéo thả file → mở chế độ
  (TModeView: tdk_remote, tdk_record) – mỗi chế độ tạo một lần, giữ trạng thái khi về Trang chính.
  Kéo thả file (hoặc mở bằng "tDesKit <file>") → nhận chế độ theo đuôi file (tdk_modes).
  Giao diện dựng bằng code, không .lfm; mọi kích thước qua S() / FS() (tGKIT mục 3). }
unit tdk_main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Dialogs, LCLType, Types, Menus,
  tdk_ui, tdk_menu, tdk_modes, tdk_view, tdk_update, tdk_recent;

type
  { TModeCard – thẻ chọn chế độ: biểu tượng, tên (tRemote…), tiêu đề, mô tả; rê chuột viền xanh }

  TModeCard = class(TCustomControl)
  private
    FMode: TMode;
    FHot: Boolean;
    FAct: string;
    FLive: Boolean;
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
  public
    constructor Create(AOwner: TComponent; AMode: TMode); reintroduce;
    { chiều cao đủ hiện hết mô tả khi thẻ rộng W }
    function NeededHeight(W: Integer): Integer;
    property Mode: TMode read FMode;
    property OnClick;
    { việc đang chạy trong chế độ (dòng cuối thẻ, chấm xanh khi Live) }
    procedure SetActivity(const S: string; ALive: Boolean);
  end;

  TModePick = procedure(M: TMode) of object;

  { TModeSwitch – thanh chuyển chế độ trên thanh đầu (chỉ hiện khi đang ở một chế độ): chế độ đang mở tô xanh, ghi rõ
    "tRemote · Điều khiển từ xa"; các chế độ khác chỉ biểu tượng + tên ngắn – bấm để chuyển thẳng (Ctrl+1, Ctrl+2…) }
  TModeSwitch = class(TCustomControl)
  private
    FActive: TMode;
    FHot: Integer;            // -1 = không
    FCompact, FIconsOnly: Boolean;        // chật: chế độ đang mở cũng chỉ ghi tên ngắn
    FOnPick: TModePick;
    function SegText(M: TMode): string;
    function SegWidth(M: TMode): Integer;
    function SegAt(X: Integer): Integer;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    function NeededWidth(Compact: Boolean): Integer;
    procedure SetActive(M: TMode);
    property IconsOnly: Boolean read FIconsOnly write FIconsOnly;
    property Compact: Boolean read FCompact write FCompact;
    property OnPick: TModePick read FOnPick write FOnPick;
  end;

  TRecentPick = procedure(Idx: Integer) of object;

  { TRecentList – file / project mở gần đây ở màn hình chính: biểu tượng chế độ · tên file · thư mục · thời gian }
  TRecentList = class(TCustomControl)
  private
    FItems: TRecentItems;
    FHot: Integer;
    FOnPick: TRecentPick;
    function RowH: Integer;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetItems(const A: TRecentItems);
    property Items: TRecentItems read FItems;
    property OnPick: TRecentPick read FOnPick write FOnPick;
  end;

  { TMainForm }

  TMainForm = class(TForm)
  private
    { ===== TRƯỜNG GIAO DIỆN: mọi trường trỏ tới component do BuildUI / NeedView tạo – CHỈ khai báo ở giữa FUiFirst và
      FUiLast, và CHỈ kiểu lớp TComponent (hoặc mảng tĩnh của chúng). Không string / mảng động / số / record / luồng ở đây.
      DestroyUi (đổi ngôn ngữ / cỡ chữ) chỉ quét từ @FUiFirst tới @FUiLast và gán nil ô nào trỏ vào component vừa huỷ;
      CheckUiFields (chạy thử) kiểm tra mọi ô là nil hoặc component còn sống của form. ===== }
    FUiFirst: Pointer;
    Header: TTdkHeader;
    Body: TPanel;
    LblAsk: TLabel;
    LblDrop: TLabel;
    Cards: array[TMode] of TModeCard;
    Switch: TModeSwitch;
    LblRecent, LblRecentClear: TLabel;
    Recent: TRecentList;
    Views: array[TMode] of TModeView;
    ActiveView: TModeView;
    HdrBar: TPanel;
    BtnVer, BtnCheck: TTdkButton;   // BtnVer: nút phiên bản cố định (tGKIT mục 5) – xanh / cam / đỏ
    BtnLang, BtnZoom, BtnHelp, BtnAbout, BtnSettings: TTdkButton;
    LangMenu, ZoomMenu: TTdkPopup;
    StatusBar: TPanel;
    LblStatus: TLabel;
    Promo: TTdkPromo;
    FUiLast: Pointer;
    // ===== hết khối trường giao diện – dưới đây là trạng thái (giữ nguyên khi dựng lại giao diện) =====
    ActTimer: TTimer;
    // tự cập nhật (quy tắc chung tKit – tdk_update)
    FVerFull, FVerShort: string;
    FVerCompact: Boolean;
    UpdTimer: TTimer;
    UpdThread: TThread;
    UpdSilent: Boolean;
    UpdInfo: TUpdateInfo;
    UpdZip: string;
    // đổi ngôn ngữ / cỡ chữ áp dụng ngay: dựng lại giao diện trong cùng cửa sổ (RebuildUI), phiên / trình chiếu / quay chạy tiếp
    FBuilt: Boolean;              // đã dựng giao diện lần đầu (BuildUI lần sau không đặt lại vị trí / kích thước cửa sổ)
    FRebuilding, FReliveQueued, FRelivePending, FReopenSettings: Boolean;
    FPendingWhy: string;          // lý do đang hoãn (hiện ở thanh trạng thái)
    FReliveSteps: TStringList;    // chạy thử: TDK_RELANG / TDK_REZOOM – mỗi dòng "ngôn ngữ|cỡ chữ"
    FReliveAt: QWord;
    FReliveLog: string;
    procedure QueueRelive;
    procedure ReliveAsync(Data: PtrInt);
    function RebuildBlocker: string;
    function RebuildUI: Integer;
    procedure DestroyUi;
    function CheckUiFields: string;
    procedure ReliveTestTick;
    procedure ReliveRepaint(Data: PtrInt);
    procedure ReopenSettings(Data: PtrInt);
    procedure SettingsRelive(Sender: TObject);
    procedure BuildUI;
    procedure GoHome(Sender: TObject);
    procedure ActTick(Sender: TObject);
    procedure TvCast(Sender: TObject);
    procedure FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure LayoutHeader;
    procedure HeaderResize(Sender: TObject);
    procedure SwitchPick(M: TMode);
    procedure RecentPick(Idx: Integer);
    procedure RecentClearClick(Sender: TObject);
    procedure RefreshRecent;
    procedure StartCheck(Silent: Boolean);
    procedure CheckClick(Sender: TObject);
    procedure UpdClick(Sender: TObject);
    procedure UpdTick(Sender: TObject);
    procedure OfferUpdate;
    procedure ApplyDownloaded(Auto: Boolean = False);
    function LiveWork(SkipOwnPrompt: Boolean): string;
    function AllCanLeave(const Question: string): Boolean;
    procedure BodyResize(Sender: TObject);
    procedure CardClick(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure OpenDropped(Files: TStrings);
    procedure FormShowFirst(Sender: TObject);
    procedure ApplyOpenArgs(const A: TStringArray);
    function NeedView(AMode: TMode): TModeView;
    procedure OpenMode(AMode: TMode; const FileName: string);
    function HdrBtn(const Cap, AIcon, AHint: string; Ev: TNotifyEvent): TTdkButton;
    procedure LangClick(Sender: TObject);
    procedure LangPick(Sender: TObject);
    procedure ZoomClick(Sender: TObject);
    procedure ZoomPick(Sender: TObject);
    procedure HelpClick(Sender: TObject);
    procedure AboutClick(Sender: TObject);
    procedure RefreshVerBtn;
    procedure LayoutHeaderOnce;
    procedure SettingsClick(Sender: TObject);
    procedure RelaunchApp(Sender: TObject);
    procedure AskRelaunch;
    procedure PromoHide(Sender: TObject);
    procedure LayoutStatus(Sender: TObject);
    procedure AppException(Sender: TObject; E: Exception);
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  MainForm: TMainForm;

implementation

uses
  {$IFDEF WINDOWS}LCLIntf,{$ENDIF}
  StrUtils, tdk_brand, tdk_i18n, tdk_field, tdk_services, tdk_uistate, tdk_sys, tdk_media, tdk_remote, tdk_host, tdk_record, tdk_share, tdk_tv, tdk_upddlg, tdk_settings, tdk_guideform, tdk_tools,
  tkit_link, tdk_move;

type
  { hỏi máy chủ cập nhật / tải gói cập nhật trong luồng nền – giao diện hỏi Finished theo bộ đếm giờ }
  TUpdCheckThread = class(TThread)
  public
    Info: TUpdateInfo;
    Done: Boolean;
  protected
    procedure Execute; override;
  end;

  TUpdDownloadThread = class(TThread)
  public
    Info: TUpdateInfo;
    Zip, Err: string;
    Ok, Done: Boolean;
  protected
    procedure Execute; override;
  end;

procedure TUpdCheckThread.Execute;
begin
  try
    Info := CheckForUpdate;
  except
    on E: Exception do
      Info.Err := E.Message;
  end;
  Done := True;
end;

procedure TUpdDownloadThread.Execute;
begin
  try
    Ok := DownloadUpdate(Info, Zip, Err);
  except
    on E: Exception do
      Err := E.Message;
  end;
  Done := True;
end;

function ViewClassOf(M: TMode): TModeViewClass;
begin
  case M of
    mdRemote: Result := TRemoteView;
    mdRecord: Result := TRecordView;
    mdShare: Result := TShareView;
    mdTv: Result := TTvView;
  else
    Result := TRemoteView;
  end;
end;

{ TModeCard }

constructor TModeCard.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner);
  FMode := AMode;
  DoubleBuffered := True;
  Cursor := crHandPoint;
  Color := clWhite;
end;

procedure TModeCard.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  Invalidate;
end;

procedure TModeCard.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  Invalidate;
end;

procedure TModeCard.Paint;
var
  r: TRect;
  pad, ico, y: Integer;
  ts: TTextStyle;
begin
  // nền trang (góc bo lộ ra) rồi thẻ trắng bo góc
  Canvas.Brush.Color := ClrBg;
  Canvas.FillRect(ClientRect);
  Canvas.Brush.Color := clWhite;
  if FHot then
  begin
    Canvas.Pen.Color := ClrPrimary;
    Canvas.Pen.Width := Max(1, S(2));
  end
  else
  begin
    Canvas.Pen.Color := ClrLine;
    Canvas.Pen.Width := 1;
  end;
  Canvas.RoundRect(0, 0, Width - 1, Height - 1, S(16), S(16));
  Canvas.Pen.Width := 1;

  pad := S(20);
  ico := S(40);
  if FHot then
    DrawIcon(Canvas, MODE_ICONS[FMode], 'B', pad, pad, ico)
  else
    DrawIcon(Canvas, MODE_ICONS[FMode], 'D', pad, pad, ico);

  Canvas.Brush.Style := bsClear;
  // tên chế độ (tRemote…) – phông tiêu đề; màu chữ giao diện, không dùng màu logo (tGKIT mục 2)
  y := pad + ico + S(14);
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Size := FS(16);
  Canvas.Font.Color := ClrInk;
  Canvas.TextOut(pad, y, MODE_NAMES[FMode]);
  y := y + Canvas.TextHeight('Ag') + S(2);
  Canvas.Font.Size := FS(11);
  Canvas.Font.Color := ClrPrimary;
  Canvas.TextOut(pad, y, ModeTitle(FMode));
  y := y + Canvas.TextHeight('Ag') + S(10);

  // mô tả – tự xuống dòng trong khung
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Style := [];
  Canvas.Font.Size := FS(9);
  Canvas.Font.Color := ClrMuted;
  ts := Canvas.TextStyle;
  ts.Wordbreak := True;
  ts.SingleLine := False;
  ts.Clipping := True;
  r := Types.Rect(pad, y, Width - pad, Height - pad - S(28));
  Canvas.TextRect(r, r.Left, r.Top, ModeDesc(FMode), ts);
  // việc đang chạy: chấm xanh (đang hoạt động) / xám + chữ, sát đáy thẻ
  if FAct <> '' then
  begin
    Canvas.Font.Size := FS(9);
    Canvas.Font.Style := [fsBold];
    y := Height - pad - Canvas.TextHeight('Ag');
    Canvas.Brush.Style := bsSolid;
    if FLive then
      Canvas.Brush.Color := HexToColor('#16A34A')
    else
      Canvas.Brush.Color := HexToColor('#94A3B8');
    Canvas.Pen.Color := Canvas.Brush.Color;
    Canvas.Ellipse(pad, y + (Canvas.TextHeight('Ag') - S(8)) div 2, pad + S(8), y + (Canvas.TextHeight('Ag') - S(8)) div 2 + S(8));
    Canvas.Brush.Style := bsClear;
    if FLive then
      Canvas.Font.Color := HexToColor('#166534')
    else
      Canvas.Font.Color := ClrInk;
    r := Types.Rect(pad + S(14), y, Width - pad, Height);
    ts.Wordbreak := False;
    ts.SingleLine := True;
    ts.EndEllipsis := True;
    Canvas.TextRect(r, r.Left, r.Top, FAct, ts);
  end;
  Canvas.Brush.Style := bsSolid;
end;

procedure TModeCard.SetActivity(const S: string; ALive: Boolean);
begin
  if (S = FAct) and (ALive = FLive) then
    Exit;
  FAct := S;
  FLive := ALive;
  Invalidate;
end;

function TModeCard.NeededHeight(W: Integer): Integer;
var
  words: TStringArray;
  i, lines, lw, sp: Integer;
  h1, h2, h3: Integer;
begin
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Size := FS(16);
  h1 := Canvas.TextHeight('Ag');
  Canvas.Font.Size := FS(11);
  h2 := Canvas.TextHeight('Ag');
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Style := [];
  Canvas.Font.Size := FS(9);
  h3 := Canvas.TextHeight('Ag');
  // ngắt dòng như TextRect (Wordbreak) trong khung rộng W - 2 lề
  words := ModeDesc(FMode).Split([' ']);
  sp := Canvas.TextWidth(' ');
  lines := 1;
  lw := 0;
  for i := 0 to High(words) do
  begin
    if (lw > 0) and (lw + sp + Canvas.TextWidth(words[i]) > W - S(40)) then
    begin
      Inc(lines);
      lw := Canvas.TextWidth(words[i]);
    end
    else
      lw := lw + IfThen(lw > 0, sp, 0) + Canvas.TextWidth(words[i]);
  end;
  Result := S(20) + S(40) + S(14) + h1 + S(2) + h2 + S(10) + lines * h3 + S(24) + S(28);   // + dòng việc đang chạy
end;

{ TModeSwitch }

constructor TModeSwitch.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHot := -1;
  DoubleBuffered := True;
  Cursor := crHandPoint;
  Visible := False;
end;

function TModeSwitch.SegText(M: TMode): string;
begin
  if FIconsOnly then
    Result := ''               // chật hơn nữa: chỉ biểu tượng, tên chế độ nằm ở gợi ý
  else if (M = FActive) and not FCompact then
    Result := MODE_NAMES[M] + ' · ' + ModeTitle(M)
  else
    Result := MODE_NAMES[M];
end;

function TModeSwitch.SegWidth(M: TMode): Integer;
begin
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Size := FS(9);
  Canvas.Font.Style := [fsBold];
  if FIconsOnly then
    Exit(S(12) + S(18) + S(12));
  Result := S(12) + S(18) + S(8) + Canvas.TextWidth(SegText(M)) + S(14);
end;

function TModeSwitch.NeededWidth(Compact: Boolean): Integer;
var
  m: TMode;
  old: Boolean;
begin
  old := FCompact;
  FCompact := Compact;
  Result := S(8);
  for m := Low(TMode) to High(TMode) do
    Result := Result + SegWidth(m) + S(4);
  FCompact := old;
end;

function TModeSwitch.SegAt(X: Integer): Integer;
var
  m: TMode;
  x0: Integer;
begin
  Result := -1;
  x0 := S(4);
  for m := Low(TMode) to High(TMode) do
  begin
    if (X >= x0) and (X < x0 + SegWidth(m)) then
      Exit(Ord(m));
    x0 := x0 + SegWidth(m) + S(4);
  end;
end;

procedure TModeSwitch.SetActive(M: TMode);
begin
  FActive := M;
  Invalidate;
end;

procedure TModeSwitch.Paint;
var
  m: TMode;
  x0, w, h, y0: Integer;
  t: string;
begin
  Canvas.Brush.Color := ClrNavy;
  Canvas.FillRect(ClientRect);
  h := Height - S(8);
  y0 := S(4);
  // khung chung bo góc
  Canvas.Brush.Color := ClrNavy2;
  Canvas.Pen.Color := HexToColor('#334155');
  Canvas.RoundRect(0, 0, Width - 1, Height - 1, S(12), S(12));
  x0 := S(4);
  for m := Low(TMode) to High(TMode) do
  begin
    w := SegWidth(m);
    if m = FActive then
    begin
      Canvas.Brush.Color := ClrPrimary;
      Canvas.Pen.Color := ClrPrimary;
      Canvas.RoundRect(x0, y0, x0 + w, y0 + h, S(9), S(9));
    end
    else if FHot = Ord(m) then
    begin
      Canvas.Brush.Color := HexToColor('#334155');
      Canvas.Pen.Color := HexToColor('#334155');
      Canvas.RoundRect(x0, y0, x0 + w, y0 + h, S(9), S(9));
    end;
    DrawIcon(Canvas, MODE_ICONS[m], 'W', x0 + S(12), y0 + (h - S(18)) div 2, S(18));
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Name := UIFontBody;
    Canvas.Font.Size := FS(9);
    Canvas.Font.Style := [fsBold];
    if m = FActive then
      Canvas.Font.Color := clWhite
    else
      Canvas.Font.Color := HexToColor('#CBD5E1');
    t := SegText(m);
    Canvas.TextOut(x0 + S(12) + S(18) + S(8), y0 + (h - Canvas.TextHeight(t)) div 2, t);
    Canvas.Brush.Style := bsSolid;
    x0 := x0 + w + S(4);
  end;
end;

procedure TModeSwitch.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  k := SegAt(X);
  if k <> FHot then
  begin
    FHot := k;
    if k >= 0 then
    begin
      Hint := MODE_NAMES[TMode(k)] + ' · ' + ModeTitle(TMode(k)) + ' (Ctrl+' + IntToStr(k + 1) + ')';   {noi18n}
      ShowHint := True;
    end;
    Invalidate;
  end;
end;

procedure TModeSwitch.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TModeSwitch.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  k := SegAt(X);
  if (Button = mbLeft) and (k >= 0) and (TMode(k) <> FActive) and Assigned(FOnPick) then
    FOnPick(TMode(k));
end;

{ TRecentList }

constructor TRecentList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHot := -1;
  DoubleBuffered := True;
  Color := ClrBg;
end;

function TRecentList.RowH: Integer;
begin
  Result := S(36);
end;

procedure TRecentList.SetItems(const A: TRecentItems);
begin
  FItems := A;
  FHot := -1;
  Invalidate;
end;

procedure TRecentList.Paint;
var
  i, y, x, tw, n: Integer;
  nm, dir, tm: string;
  r: TRect;
  ts: TTextStyle;
begin
  Canvas.Brush.Color := ClrBg;
  Canvas.FillRect(ClientRect);
  n := Min(Length(FItems), Height div RowH);
  ts := Canvas.TextStyle;
  ts.Clipping := True;
  ts.EndEllipsis := True;
  ts.SingleLine := True;
  ts.Layout := tlCenter;
  for i := 0 to n - 1 do
  begin
    y := i * RowH;
    Canvas.Pen.Color := ClrLine;
    if i = FHot then
      Canvas.Brush.Color := HexToColor('#EFF6FF')
    else
      Canvas.Brush.Color := clWhite;
    Canvas.RoundRect(0, y, Width - 1, y + RowH - S(4), S(8), S(8));
    DrawIcon(Canvas, MODE_ICONS[FItems[i].Mode], 'D', S(12), y + (RowH - S(4) - S(18)) div 2, S(18));
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Name := UIFontBody;
    Canvas.Font.Size := FS(9);
    // chế độ · tên file (đậm) · thư mục (mờ) · thời gian bên phải
    x := S(40);
    Canvas.Font.Style := [fsBold];
    Canvas.Font.Color := ClrPrimary;
    Canvas.TextOut(x, y + (RowH - S(4) - Canvas.TextHeight('Ag')) div 2, MODE_NAMES[FItems[i].Mode]);
    x := x + S(46);
    Canvas.Font.Color := ClrInk;
    nm := ExtractFileName(FItems[i].Path);
    dir := ExtractFileDir(FItems[i].Path);
    tm := FormatDateTime('dd/mm/yyyy hh:nn', FItems[i].When);   {noi18n}
    Canvas.Font.Style := [];
    tw := Canvas.TextWidth(tm);
    Canvas.Font.Style := [fsBold];
    r := Types.Rect(x, y, Min(x + Canvas.TextWidth(nm), Width - tw - S(40)), y + RowH - S(4));
    Canvas.TextRect(r, r.Left, r.Top, nm, ts);
    Canvas.Font.Style := [];
    Canvas.Font.Color := ClrMuted;
    r := Types.Rect(r.Right + S(12), y, Width - tw - S(28), y + RowH - S(4));
    if r.Right > r.Left + S(40) then
      Canvas.TextRect(r, r.Left, r.Top, dir, ts);
    Canvas.TextOut(Width - tw - S(14), y + (RowH - S(4) - Canvas.TextHeight('Ag')) div 2, tm);
    Canvas.Brush.Style := bsSolid;
  end;
end;

procedure TRecentList.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  k := Y div RowH;
  if (k >= Length(FItems)) or (k >= Height div RowH) then
    k := -1;
  if k <> FHot then
  begin
    FHot := k;
    if k >= 0 then
    begin
      Cursor := crHandPoint;
      Hint := FItems[k].Path;
      ShowHint := True;
    end
    else
      Cursor := crDefault;
    Invalidate;
  end;
end;

procedure TRecentList.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TRecentList.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  k := Y div RowH;
  if (Button = mbLeft) and (k >= 0) and (k < Length(FItems)) and Assigned(FOnPick) then
    FOnPick(k);
end;

{ TMainForm }

constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 1);
  BuildUI;
  FBuilt := True;
end;

procedure TMainForm.BuildUI;
var
  m: TMode;
  i: Integer;
  mi: TMenuItem;
begin
  Caption := AppName + ' – ' + _(AppTagline);
  if not FBuilt then   // dựng lại (đổi ngôn ngữ / cỡ chữ): giữ vị trí, kích thước, trạng thái cửa sổ
  begin
    Width := Min(S(1180), Screen.WorkAreaWidth - 40);
    Height := Min(S(760), Screen.WorkAreaHeight - 60);
    Position := poScreenCenter;
    OnShow := @FormShowFirst;
  end;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := ClrBg;
  AllowDropFiles := True;
  OnDropFiles := @FormDropFiles;
  Application.OnException := @AppException;
  KeyPreview := True;
  OnKeyDown := @FormKey;
  OnCloseQuery := @FormCloseQuery;

  Header := TTdkHeader.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  HdrBar := TPanel.Create(Self);
  HdrBar.Parent := Header;
  HdrBar.Align := alRight;
  HdrBar.BevelOuter := bvNone;
  HdrBar.Color := ClrNavy;
  Switch := TModeSwitch.Create(Self);
  Switch.Parent := Header;
  Switch.OnPick := @SwitchPick;
  Header.OnResize := @HeaderResize;
  // tGKIT mục 5: nút nền tối chỉ có biểu tượng (rê chuột xem tên) – Ngôn ngữ · Cỡ chữ · Hướng dẫn · Giới thiệu · Cài đặt
  BtnLang := HdrBtn(IfThen(IsVi, 'VI', 'EN'), 'languages', 'Ngôn ngữ / Language', @LangClick);   {noi18n}
  BtnLang.IconOnly := False;
  BtnLang.FitWidth;
  BtnZoom := HdrBtn('', 'a-large-small', _('Cỡ chữ & giao diện') + ' (' + IntToStr(UiZoom) + '%)', @ZoomClick);
  BtnHelp := HdrBtn('', 'book-open', _('Hướng dẫn sử dụng (F1)'), @HelpClick);
  BtnAbout := HdrBtn('', 'info', _('Giới thiệu, kiểm tra bản mới, phím tắt'), @AboutClick);
  BtnSettings := HdrBtn('', 'settings-2', _('Cài đặt (Ctrl+,)'), @SettingsClick);
  BtnCheck := nil;
  LangMenu := TTdkPopup.Create(Self);
  for i := 0 to 2 do
  begin
    mi := TMenuItem.Create(LangMenu);
    case i of
      0: mi.Caption := 'Tiếng Việt';   {noi18n}
      1: mi.Caption := 'English';   {noi18n}
    else
      mi.Caption := _('Theo hệ thống');
    end;
    mi.Tag := i;
    mi.OnClick := @LangPick;
    LangMenu.Items.Add(mi);
  end;
  ZoomMenu := TTdkPopup.Create(Self);
  for i := 0 to High(UI_ZOOMS) do
  begin
    mi := TMenuItem.Create(ZoomMenu);
    mi.Caption := IntToStr(UI_ZOOMS[i]) + '%';
    mi.Tag := UI_ZOOMS[i];
    mi.Checked := UI_ZOOMS[i] = UiZoom;
    mi.OnClick := @ZoomPick;
    ZoomMenu.Items.Add(mi);
  end;
  // Chuẩn tKit 12/2026: bấm logo = Giới thiệu · nút phiên bản luôn hiện, đầu dãy nút bên phải
  Header.OnLogoClick := @AboutClick;
  Header.Hint := Format(_('Giới thiệu %s'), [AppName]);
  Header.ShowHint := True;
  BtnVer := TTdkButton.Create(Self);
  BtnVer.Parent := HdrBar;
  BtnVer.Kind := bkGhost;
  BtnVer.ShowHint := True;
  BtnVer.OnClick := @UpdClick;
  if not FBuilt then   // đồng hồ giữ nguyên khi dựng lại giao diện (UpdTimer đang theo dõi tải bản mới)
  begin
    ActTimer := TTimer.Create(Self);
    ActTimer.Interval := 1000;
    ActTimer.OnTimer := @ActTick;
    UpdTimer := TTimer.Create(Self);
    UpdTimer.Interval := 300;
    UpdTimer.Enabled := False;
    UpdTimer.OnTimer := @UpdTick;
  end;
  LayoutHeader;

  // thanh trạng thái (tGKIT mục 9): trái = trạng thái · phải = ô giới thiệu app tinsoftware (chuột phải để ẩn)
  StatusBar := TPanel.Create(Self);
  StatusBar.Parent := Self;
  StatusBar.Align := alBottom;
  StatusBar.Height := S(30);
  StatusBar.BevelOuter := bvNone;
  StatusBar.Color := ClrSoft;
  StatusBar.ParentColor := False;
  StatusBar.OnResize := @LayoutStatus;
  LblStatus := TLabel.Create(Self);
  LblStatus.Parent := StatusBar;
  LblStatus.ShowAccelChar := False;
  LblStatus.Font.Color := ClrMuted;
  LblStatus.Caption := AppName + ' ' + AppVersion + ' · ' + _('Điều khiển máy tính khác bằng ID (mạng nội bộ / Internet), quay màn hình chính xác từng pixel');
  Promo := TTdkPromo.Create(Self);
  Promo.Parent := StatusBar;
  Promo.AddApp('TVA_LOGO_64', 'tVideoAuto', _('Tải, ghi live, xử lý & đăng video tự động'), TvaUrl);
  Promo.AddApp('TFA_LOGO_64', 'tFolderAudit', _('Dung lượng & phân quyền thư mục'), TfaUrl);
  Promo.AddApp('TNK_LOGO_64', 'tNetKit', _('Quét mạng & kiểm kê thiết bị cho IT'), TnkUrl);
  Promo.AddApp('TCK_LOGO_64', 'tCleanKit', _('Dọn rác máy tính, rác AI & ứng dụng an toàn'), TckUrl);
  Promo.AddApp('TMK_LOGO_64', 'tMediaKit', _('Dựng video, karaoke, audio, ảnh'), TmkUrl);
  Promo.OnHideRequest := @PromoHide;
  Promo.OnChange := @LayoutStatus;
  Promo.Visible := not CfgPromoHidden;

  Body := TPanel.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BevelOuter := bvNone;
  Body.Color := ClrBg;
  Body.OnResize := @BodyResize;

  LblAsk := TLabel.Create(Self);

  LblAsk.ShowAccelChar := False;
  LblAsk.Parent := Body;
  LblAsk.Caption := _('Bạn muốn làm gì?');
  LblAsk.Font.Name := UIFontHead;
  LblAsk.Font.Style := [fsBold];
  LblAsk.Font.Size := FS(15);
  LblAsk.Font.Color := ClrInk;

  for m := Low(TMode) to High(TMode) do
  begin
    Cards[m] := TModeCard.Create(Self, m);
    Cards[m].Parent := Body;
    Cards[m].OnClick := @CardClick;
  end;

  LblDrop := TLabel.Create(Self);

  LblDrop.ShowAccelChar := False;
  LblDrop.Parent := Body;
  LblDrop.Caption := _('Đang phát triển: chụp màn hình, ghi âm – mỗi phần chỉ hiện khi đã chạy được.');
  LblDrop.Font.Color := ClrMuted;
  LblDrop.Font.Size := FS(9);

  LblRecent := TLabel.Create(Self);
  LblRecent.ShowAccelChar := False;
  LblRecent.Parent := Body;
  LblRecent.Caption := _('Mở gần đây');
  LblRecent.Font.Name := UIFontHead;
  LblRecent.Font.Style := [fsBold];
  LblRecent.Font.Size := FS(11);
  LblRecent.Font.Color := ClrInk;
  LblRecentClear := TLabel.Create(Self);
  LblRecentClear.ShowAccelChar := False;
  LblRecentClear.Parent := Body;
  LblRecentClear.Caption := _('Xóa danh sách');
  LblRecentClear.Font.Color := ClrPrimary;
  LblRecentClear.Font.Size := FS(9);
  LblRecentClear.Cursor := crHandPoint;
  LblRecentClear.OnClick := @RecentClearClick;
  Recent := TRecentList.Create(Self);
  Recent.Parent := Body;
  Recent.OnPick := @RecentPick;
  RefreshRecent;
end;

procedure TMainForm.RefreshRecent;
var
  a: TRecentItems;
begin
  if Recent = nil then
    Exit;
  a := RecentList;
  Recent.SetItems(a);
  LblRecent.Visible := Length(a) > 0;
  LblRecentClear.Visible := Length(a) > 0;
  Recent.Visible := Length(a) > 0;
  BodyResize(nil);
end;

procedure TMainForm.RecentPick(Idx: Integer);
var
  it: TRecentItem;
begin
  if (Idx < 0) or (Idx > High(Recent.Items)) then
    Exit;
  it := Recent.Items[Idx];
  if not (FileExists(it.Path) or DirectoryExists(it.Path)) then
  begin
    RefreshRecent;
    Exit;
  end;
  OpenMode(it.Mode, it.Path);
end;

procedure TMainForm.RecentClearClick(Sender: TObject);
begin
  RecentClear;
  RefreshRecent;
end;

procedure TMainForm.SwitchPick(M: TMode);
begin
  OpenMode(M, '');
end;

procedure TMainForm.HeaderResize(Sender: TObject);
begin
  LayoutHeader;
end;

{ 4 thẻ một hàng (thẻ hẹp tới S(190) vẫn 4 cột), không thì 2 × 2; nội dung canh giữa, rộng tối đa S(1120);
  bên dưới: Mở gần đây (file / project) tới hết chiều cao }
procedure TMainForm.BodyResize(Sender: TObject);
var
  cols, gap, cw, ch, x0, y0, wide, i, rows, need, minH, nm: Integer;
  m: TMode;
begin
  if (LblDrop = nil) or (Recent = nil) then   // BuildUI chưa xong
    Exit;
  gap := S(16);
  wide := Min(Body.ClientWidth - S(48), S(1120));
  x0 := (Body.ClientWidth - wide) div 2;
  nm := Ord(High(TMode)) + 1;
  if (nm >= 4) and ((wide - 3 * gap) div 4 >= S(190)) then
    cols := 4
  else
    cols := Min(nm, 2);
  cw := (wide - (cols - 1) * gap) div cols;
  ch := S(150);
  for m := Low(TMode) to High(TMode) do
    ch := Max(ch, Cards[m].NeededHeight(cw));
  y0 := S(24);
  LblAsk.SetBounds(x0, y0, wide, LblAsk.Height);
  y0 := y0 + LblAsk.Height + S(16);
  // cửa sổ thấp: thẻ thấp lại (mô tả bị cắt bớt) để Mở gần đây còn ít nhất 3 dòng
  rows := (nm + cols - 1) div cols;
  minH := S(150);
  need := LblDrop.Height + S(24);
  if Recent.Visible then
    need := need + S(22) + LblRecent.Height + S(8) + Min(3, Length(Recent.Items)) * S(36) + S(12);
  if y0 + rows * (ch + gap) + need > Body.ClientHeight then
    ch := Max(minH, (Body.ClientHeight - y0 - need) div rows - gap);
  i := 0;
  for m := Low(TMode) to High(TMode) do
  begin
    Cards[m].SetBounds(x0 + (i mod cols) * (cw + gap), y0 + (i div cols) * (ch + gap), cw, ch);
    Inc(i);
  end;
  y0 := y0 + rows * (ch + gap) + S(2);
  LblDrop.SetBounds(x0, y0, wide, LblDrop.Height);
  y0 := y0 + LblDrop.Height + S(22);
  LblRecent.SetBounds(x0, y0, LblRecent.Width, LblRecent.Height);
  LblRecentClear.SetBounds(x0 + wide - LblRecentClear.Width, y0 + (LblRecent.Height - LblRecentClear.Height) div 2,
    LblRecentClear.Width, LblRecentClear.Height);
  y0 := y0 + LblRecent.Height + S(8);
  Recent.SetBounds(x0, y0, wide, Max(0, Body.ClientHeight - y0 - S(12)));
end;

procedure TMainForm.CardClick(Sender: TObject);
begin
  OpenMode((Sender as TModeCard).Mode, '');
end;

{ kéo thả (cả thư mục, nhiều file): đang ở một chế độ dùng được hết các file → đưa vào chế độ đó; không thì chọn chế độ
  hợp với đa số file (video → tRecord) }
procedure TMainForm.FormDropFiles(Sender: TObject; const FileNames: array of string);
var
  L: TStringList;
  i: Integer;
begin
  L := TStringList.Create;
  try
    for i := 0 to High(FileNames) do
      L.Add(FileNames[i]);
    OpenDropped(L);
  finally
    L.Free;
  end;
end;

procedure TMainForm.OpenDropped(Files: TStrings);
var
  L, use: TStringList;
  i, best: Integer;
  m, pick: TMode;
  score: array[TMode] of Integer;
  sr: TSearchRec;
  d, skipped: string;
  all: Boolean;
  v: TModeView;
  minf: TMediaInfo;

  function GuessMode(const FN: string; out AMode: TMode): Boolean;
  begin
    Result := ModeOfFile(FN, AMode);
    if Result or not FFmpegReady then
      Exit;
    minf := Probe(FN);
    if minf.HasVideo then
    begin
      AMode := mdRecord;
      Result := True;
    end;
  end;

begin
  L := TStringList.Create;
  use := TStringList.Create;
  try
    // thư mục → các file trong đó (không đi sâu), theo tên
    for i := 0 to Files.Count - 1 do
      if DirectoryExists(Files[i]) then
      begin
        d := IncludeTrailingPathDelimiter(Files[i]);
        if FindFirst(d + '*', faAnyFile, sr) = 0 then
        try
          repeat
            if (sr.Attr and faDirectory) = 0 then
              L.Add(d + sr.Name);
          until FindNext(sr) <> 0;
        finally
          FindClose(sr);
        end;
      end
      else if FileExists(Files[i]) then
        L.Add(Files[i]);
    if L.Count = 0 then
      Exit;
    L.Sort;
    // 1. chế độ đang mở dùng được hết → không chuyển chế độ
    if ActiveView <> nil then
    begin
      all := True;
      for i := 0 to L.Count - 1 do
        if not ActiveView.Accepts(L[i]) then
          all := False;
      if all then
      begin
        ActiveView.OpenFiles(L);
        Exit;
      end;
    end;
    // 2. chế độ hợp với đa số file; project quyết định luôn
    for m := Low(TMode) to High(TMode) do
      score[m] := 0;
    for i := 0 to L.Count - 1 do
      if GuessMode(L[i], m) then
      begin
        if FileKindOf(L[i]) = fkCamList then
          Inc(score[m], 1000)
        else
          Inc(score[m]);
      end;
    best := 0;
    pick := mdRecord;
    for m := Low(TMode) to High(TMode) do
      if score[m] > best then
      begin
        best := score[m];
        pick := m;
      end;
    if best = 0 then
    begin
      MessageDlg(AppName, Format(_('Chưa nhận ra loại file: %s'), [ExtractFileName(L[0])]), mtWarning, [mbOK], 0);
      Exit;
    end;
    OpenMode(pick, '');
    v := ActiveView;
    if v = nil then
      Exit;
    skipped := '';
    for i := 0 to L.Count - 1 do
      if v.Accepts(L[i]) or (GuessMode(L[i], m) and (m = pick)) then
        use.Add(L[i])
      else
        skipped := skipped + ExtractFileName(L[i]) + LineEnding;
    if use.Count > 0 then
      v.OpenFiles(use);
    if skipped <> '' then
      MessageDlg(AppName, Format(_('Đã mở bằng %s. Các file không hợp chế độ này được bỏ qua:'), [MODE_NAMES[pick]]) +
        LineEnding + skipped, mtInformation, [mbOK], 0);
  finally
    use.Free;
    L.Free;
  end;
end;

{ mở bằng "tDesKit <file>" (Explorer › Mở bằng) → vào đúng chế độ sau khi cửa sổ hiện }
procedure TMainForm.FormShowFirst(Sender: TObject);
var
  oa: TStringArray;
  mv: string;
  L: TStringList;
  i: Integer;
  m: TMode;
begin
  OnShow := nil;
  CleanTemp;
  // vừa Di chuyển… thư mục cài (Chuẩn tKit 12/2026): dọn chỗ cũ, sửa lối tắt, nhắc mở lại tường lửa (luật gắn với đường dẫn exe)
  mv := HandleMovedFrom;
  if mv <> '' then
    MessageDlg(AppName, Format(_('Đã chuyển %s từ %s tới %s.'), [AppName, mv, InstallDirNow]) + LineEnding + LineEnding +
      _('Windows: luật tường lửa gắn với đường dẫn cũ – vào tRemote bấm "Mở tường lửa…" một lần nữa nếu máy này nhận kết nối.'),
      mtInformation, [mbOK], 0);
  // tự kiểm tra bản mới khi mở app – tối đa 1 lần / ngày, im lặng nếu lỗi mạng
  if UpdateCheckDue and (GetEnvironmentVariable('TDK_OPEN') = '') and (GetEnvironmentVariable('TDK_DLG') = '') then
    StartCheck(True);
  // kiểm thử / ảnh chụp: TDK_OPEN=tremote|trecord|tshare|ttvkit mở sẵn chế độ đó
  if ModeOfKey(GetEnvironmentVariable('TDK_OPEN'), m) then
    OpenMode(m, '');
  // máy này đang đặt nhận kết nối: bật lại ngay khi mở app (sau cập nhật, khởi động lại), không đợi ai vào thẻ tRemote
  if (Views[mdRemote] = nil) and LoadHostOpts.Listen then
    NeedView(mdRemote);
  // tKit Link: "tDesKit --mode tremote|trecord|tshare" mở thẳng chế độ (cap "mode"); "--page <chế độ>" như --mode
  // (tkit.open của extension); "--connect <địa chỉ>" chỉ điền sẵn vào tRemote
  SetLength(oa, ArgCount + 1);
  for i := 0 to ArgCount do
    oa[i] := Arg(i);
  ApplyOpenArgs(oa);
  if ArgCount >= 1 then
  begin
    L := TStringList.Create;
    try
      for i := 1 to ArgCount do
        if (FileExists(Arg(i)) or DirectoryExists(Arg(i))) and not IsMovedFromValue(i) then
          L.Add(Arg(i));
      if L.Count > 0 then
        OpenDropped(L);
    finally
      L.Free;
    end;
  end;
end;

{ tham số mở (A[0] bỏ qua): --mode / --page <chế độ> · --connect <IP | tên máy | ID> – chỉ ĐIỀN SẴN địa chỉ vào tRemote,
  không tự kết nối (extension trình duyệt / app tKit khác gọi; người dùng tự bấm Kết nối, máy kia vẫn hỏi mật khẩu) }
procedure TMainForm.ApplyOpenArgs(const A: TStringArray);
var
  i: Integer;
  m: TMode;
  target: string;
begin
  target := '';
  for i := 1 to High(A) - 1 do
    if ((A[i] = '--mode') or (A[i] = '--page')) and ModeOfKey(A[i + 1], m) then
      OpenMode(m, '')
    else if (A[i] = '--connect') and (Trim(A[i + 1]) <> '') and (Length(A[i + 1]) <= 253) then
      target := Trim(A[i + 1]);
  if target <> '' then
  begin
    OpenMode(mdRemote, '');
    if Views[mdRemote] is TRemoteView then
      TRemoteView(Views[mdRemote]).PrefillTarget(target);
  end;
end;

{ tạo chế độ một lần rồi giữ tới khi đóng app; tạo xong còn ẩn }
function TMainForm.NeedView(AMode: TMode): TModeView;
begin
  Result := Views[AMode];
  if Result <> nil then
    Exit;
  Result := ViewClassOf(AMode).Create(Self, AMode);
  Result.Visible := False;
  Result.Parent := Self;
  Result.Align := alClient;
  Result.OnHome := @GoHome;
  if Result is TTvView then
    TTvView(Result).OnCast := @TvCast;
  Views[AMode] := Result;
end;

procedure TMainForm.OpenMode(AMode: TMode; const FileName: string);
var
  v: TModeView;
begin
  // chuyển chế độ không mất việc đang làm (mỗi chế độ giữ nguyên tới khi đóng app) → không hỏi lưu
  if (ActiveView <> nil) and (ActiveView.Mode <> AMode) then
  begin
    StopPlay;
    ActiveView.Visible := False;
    ActiveView := nil;
  end;
  v := NeedView(AMode);
  Body.Visible := False;
  v.Visible := True;
  v.BringToFront;
  ActiveView := v;
  Caption := AppName + ' – ' + MODE_NAMES[AMode] + ' · ' + ModeTitle(AMode);
  Switch.SetActive(AMode);
  Switch.Visible := True;
  LayoutHeader;
  if FileName <> '' then
    v.OpenFile(FileName);
end;

{ nút "Chiếu màn hình PC" ở thẻ tTVKit: phần trình chiếu nằm ở tShare (có dải báo, danh sách người xem) }
procedure TMainForm.TvCast(Sender: TObject);
var
  a, p: string;
begin
  a := TTvView(Sender).TvAddr;
  p := TTvView(Sender).TvPin;
  OpenMode(mdShare, '');
  (ActiveView as TShareView).CastTo(a, p);
end;

{ màn hình chính: mỗi thẻ hiện việc đang chạy trong chế độ đó (nhận kết nối, đang điều khiển, đang quay, đang trình chiếu…) }
procedure TMainForm.ActTick(Sender: TObject);
var
  m: TMode;
  live: Boolean;
  t: string;
  req: TStringArray;
begin
  if FRebuilding then
    Exit;
  // đổi ngôn ngữ / cỡ chữ đang hoãn (hộp thoại / việc nền) – áp dụng ngay khi hết vướng
  if FRelivePending and not FReliveQueued and (RebuildBlocker = '') then
    QueueRelive;
  if (FReliveSteps = nil) or (FReliveSteps.Count > 0) or (FReliveAt > 0) then
    ReliveTestTick;
  // phiên tDesKit khác (mở từ extension / app tKit khi app đang chạy) gửi tham số mở → đưa cửa sổ lên trước rồi làm theo
  if TakeOpenRequest(req) then
  begin
    if WindowState = wsMinimized then
      WindowState := wsNormal;
    Show;
    BringToFront;
    Application.BringToFront;
    Insert('', req, 0);
    ApplyOpenArgs(req);
  end;
  if (Body = nil) or not Body.Visible then
    Exit;
  for m := Low(TMode) to High(TMode) do
    if Cards[m] <> nil then
    begin
      live := False;
      t := '';
      if Views[m] <> nil then
        t := Views[m].Activity(live);
      Cards[m].SetActivity(t, live);
    end;
end;

procedure TMainForm.GoHome(Sender: TObject);
begin
  if ActiveView = nil then
    Exit;
  StopPlay;
  ActiveView.Visible := False;
  ActiveView := nil;
  Body.Visible := True;
  ActTick(nil);
  Caption := AppName + ' – ' + _(AppTagline);
  Switch.Visible := False;
  RefreshRecent;
end;

{ phím tắt của chế độ – trừ khi đang gõ chữ trong ô nhập (chỉ Esc và Ctrl+… đi tiếp) }
procedure TMainForm.FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  typing: Boolean;
begin
  if (Key = VK_F1) and (Shift = []) then
  begin
    Key := 0;
    HelpClick(nil);
    Exit;
  end;
  if (Key = VK_OEM_COMMA) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    SettingsClick(nil);
    Exit;
  end;
  // Ctrl+1…: chuyển thẳng sang tRemote / tRecord
  if (Key >= VK_1) and (Key <= VK_1 + Ord(High(TMode))) and (Shift = [ssCtrl]) then
  begin
    OpenMode(TMode(Key - VK_1), '');
    Key := 0;
    Exit;
  end;
  if ActiveView = nil then
    Exit;
  typing := (ActiveControl is TCustomEdit) or (ActiveControl is TCustomComboBox);
  // phím chức năng (F9 quay / dừng…) vẫn tới chế độ khi đang ở ô nhập
  if typing and (Key <> VK_ESCAPE) and not (ssCtrl in Shift) and not ((Key >= VK_F2) and (Key <= VK_F12)) then
    Exit;
  if ActiveView.HandleKey(Key, Shift) then
    Key := 0;
end;

{ ───────── tự cập nhật ───────── }

procedure TMainForm.LayoutHeader;
var
  k: Integer;
begin
  if FVerFull = '' then
    RefreshVerBtn;
  // nút phiên bản đầy đủ chữ; thiếu chỗ (thanh chế độ phải thu gọn) → chỉ còn biểu tượng + số phiên bản
  FVerCompact := False;
  LayoutHeaderOnce;
  Header.Canvas.Font.Name := UIFontBody;
  Header.Canvas.Font.Size := FS(8);
  k := Header.ClientWidth - HdrBar.Width - S(16) - (S(66) + Max(S(130), Header.Canvas.TextWidth(Header.SubTitle)) + S(24));
  if Switch <> nil then
    Switch.IconsOnly := False;
  if (Switch <> nil) and (k < Switch.NeededWidth(False)) and (FVerShort <> FVerFull) then
  begin
    FVerCompact := True;
    LayoutHeaderOnce;
  end;
end;

procedure TMainForm.LayoutHeaderOnce;
var
  x, k: Integer;
  b: TTdkButton;
  bs: array[0..4] of TTdkButton;
begin
  x := S(12);
  if FVerCompact then
    BtnVer.Caption := FVerShort
  else
    BtnVer.Caption := FVerFull;
  BtnVer.FitWidth;
  BtnVer.SetBounds(x, (Header.Height - BtnVer.Height) div 2, BtnVer.Width, BtnVer.Height);
  x := x + BtnVer.Width + S(12);
  bs[0] := BtnLang;
  bs[1] := BtnZoom;
  bs[2] := BtnHelp;
  bs[3] := BtnAbout;
  bs[4] := BtnSettings;   // Cài đặt ngoài cùng bên phải
  for k := 0 to 4 do
  begin
    b := bs[k];
    b.SetBounds(x, (Header.Height - b.Height) div 2, b.Width, b.Height);
    x := x + b.Width + S(4);
  end;
  HdrBar.Width := x + S(8);
  // thanh chuyển chế độ: giữa phần logo (tên + khẩu hiệu) và nhóm nút bên phải; chật thì chỉ ghi tên ngắn
  if (Switch <> nil) and Switch.Visible then
  begin
    Header.Canvas.Font.Name := UIFontBody;
    Header.Canvas.Font.Size := FS(8);
    x := S(66) + Max(S(130), Header.Canvas.TextWidth(Header.SubTitle)) + S(24);
    k := Header.ClientWidth - HdrBar.Width - S(16) - x;
    Switch.IconsOnly := False;
    Switch.Compact := Switch.NeededWidth(False) > k;
    Switch.IconsOnly := Switch.NeededWidth(Switch.Compact) > k;
    Switch.SetBounds(x + Max(0, (k - Switch.NeededWidth(Switch.Compact)) div 2), (Header.Height - S(44)) div 2,
      Min(k, Switch.NeededWidth(Switch.Compact)), S(44));
    Header.Invalidate;   // thu hẹp thì phần nền vừa lộ ra còn vết cũ
  end;
end;

function TMainForm.HdrBtn(const Cap, AIcon, AHint: string; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := HdrBar;
  Result.Kind := bkGhost;
  Result.Icon := AIcon;
  Result.Caption := Cap;
  Result.IconOnly := Cap = '';
  Result.Hint := AHint;
  Result.ShowHint := True;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

procedure TMainForm.LangClick(Sender: TObject);
var
  p: TPoint;
  i: Integer;
begin
  for i := 0 to LangMenu.Items.Count - 1 do
    LangMenu.Items[i].Checked := False;
  case CfgLang of
    'vi': LangMenu.Items[0].Checked := True;
    'en': LangMenu.Items[1].Checked := True;
  else
    LangMenu.Items[2].Checked := True;
  end;
  p := BtnLang.ClientToScreen(Point(0, BtnLang.Height));
  LangMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.LangPick(Sender: TObject);
var
  v: string;
begin
  case (Sender as TMenuItem).Tag of
    0: v := 'vi';
    1: v := 'en';
  else
    v := 'auto';
  end;
  if v = CfgLang then
    Exit;
  SetCfgLang(v);
  QueueRelive;   // áp dụng ngay – dựng lại giao diện sau khi menu đóng
end;

procedure TMainForm.ZoomClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnZoom.ClientToScreen(Point(0, BtnZoom.Height));
  ZoomMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.ZoomPick(Sender: TObject);
var
  z, i: Integer;
begin
  z := (Sender as TMenuItem).Tag;
  for i := 0 to ZoomMenu.Items.Count - 1 do
    ZoomMenu.Items[i].Checked := ZoomMenu.Items[i].Tag = z;
  if z = CfgZoom then
    Exit;
  SetCfgZoom(z);
  QueueRelive;
end;

{ dự phòng – chỉ khi dựng lại giữa chừng bị lỗi: hỏi mở lại app (AllCanLeave hỏi tiếp nếu đang có phiên / trình chiếu / quay) }
procedure TMainForm.AskRelaunch;
begin
  if MessageDlg(AppName, _('Mở lại tDesKit ngay để áp dụng?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    RelaunchApp(Self);
end;

{ ---------- đổi ngôn ngữ / cỡ chữ áp dụng ngay (dựng lại giao diện, không mở lại app) ----------
  Giao diện dựng bằng mã một lần theo ngôn ngữ (_()) và cỡ chữ (S() / FS()) → đổi thì dựng lại TOÀN BỘ giao diện trong
  CÙNG cửa sổ chính (giữ vị trí, kích thước, phóng to, Application.MainForm):
    1. chụp trạng thái người dùng chọn / gõ (TUiSnap – ô nhập, ô chọn, ô đánh dấu của mọi chế độ đã mở) + chế độ đang mở;
    2. huỷ mọi component của form trừ ActTimer / UpdTimer với SvcRebuilding = True – chế độ nào giữ trạng thái chỉ có
       trong bộ nhớ (mật khẩu một lần, dải báo đang bị điều khiển, cửa sổ chat / đàm thoại, bản quay đang ghi, mã tham gia
       trình chiếu, hồ sơ tTVKit đang soạn…) cất vào tdk_services (SvcPark) thay vì dừng;
    3. xoá con trỏ cũ (chỉ quét khối trường giao diện FUiFirst … FUiLast), BuildUI lại, tạo lại đúng các chế độ đã mở –
       chế độ mới nhận lại phần đã cất (SvcTake);
    4. khôi phục trạng thái.
  KHÔNG đụng: máy chủ nhận kết nối AppHost (toàn cục – phiên đang điều khiển máy này, dịch vụ Windows, relay, P2P, âm thanh,
  đàm thoại, truyền tệp, đồng bộ, trình chiếu + người xem), cửa sổ phiên điều khiển máy khác (TRemoteForm – luồng hình,
  âm thanh, cửa sổ Tệp), Bảng nhiều máy, Gửi tệp tới nhiều máy, Đồng bộ thư mục (Application sở hữu).
  Đang mở hộp thoại modal / cửa sổ chính đang khoá (chờ UAC) / chế độ đang chạy việc nền → HOÃN, tự áp dụng khi xong.
  Thoát app (dừng việc, dọn tệp tạm, cài bản mới) ở FormCloseQuery – không chạy khi dựng lại. }

{$IFDEF WINDOWS}
const
  WM_SETREDRAW_ = $000B;   // WM_SETREDRAW (không dùng unit Windows – trùng tên DeleteFile / CopyFile…)
{$ENDIF}

procedure TMainForm.QueueRelive;
begin
  if FReliveQueued then
    Exit;
  FReliveQueued := True;
  // chạy sau khi menu / nút gọi đã xong – huỷ chính menu đang bấm trong lúc xử lý sự kiện của nó là lỗi
  Application.QueueAsyncCall(@ReliveAsync, 0);
end;

{ '' = dựng lại được ngay; không thì lý do phải hoãn }
function TMainForm.RebuildBlocker: string;
var
  i: Integer;
  m: TMode;
begin
  Result := '';
  if FRebuilding then
    Exit('rebuilding');  {noi18n}
  for i := 0 to Screen.FormCount - 1 do
    if (Screen.Forms[i] <> Self) and (fsModal in Screen.Forms[i].FormState) then
      Exit(_('đang mở hộp thoại'));
  if not Enabled then   // chờ hộp UAC (cài dịch vụ Windows, mở tường lửa…) – cửa sổ chính bị khoá
    Exit(_('đang chờ cấp quyền quản trị'));
  for m := Low(TMode) to High(TMode) do
    if (Views[m] <> nil) and Views[m].JobRunning then
      Exit(Format(_('%s đang chạy việc nền'), [MODE_NAMES[m]]));
end;

procedure TMainForm.ReliveAsync(Data: PtrInt);
var
  why: string;
begin
  FReliveQueued := False;
  why := RebuildBlocker;
  if why <> '' then
  begin
    // hoãn: ActTick thử lại mỗi giây, áp dụng ngay khi hộp thoại đóng / việc nền xong – không ngắt gì
    FRelivePending := True;
    if (why <> FPendingWhy) and (LblStatus <> nil) then
      LblStatus.Caption := Format(_('Ngôn ngữ / cỡ chữ mới sẽ áp dụng khi xong việc đang làm (%s).'), [why]);
    FPendingWhy := why;
    Exit;
  end;
  FRelivePending := False;
  FPendingWhy := '';
  try
    I18nInit(CfgLang);
    TranslateLclStrings;
    UiZoom := CfgZoom;
    RebuildUI;
    if FReopenSettings then
    begin
      FReopenSettings := False;
      Application.QueueAsyncCall(@ReopenSettings, 0);   // đổi trong Cài đặt → mở lại Cài đặt bằng ngôn ngữ / cỡ chữ mới
    end;
  except
    on E: Exception do
    begin
      // không biết đã huỷ / dựng tới đâu – báo rồi hỏi mở lại (phiên / trình chiếu / quay đang chạy thì AllCanLeave hỏi tiếp)
      MessageDlg(AppName, _('Không áp dụng ngay được ngôn ngữ / cỡ chữ mới: ') + E.Message, mtWarning, [mbOK], 0);
      AskRelaunch;
    end;
  end;
end;

{ mục menu tạo bằng NewItem (Owner = nil) không nằm trong cây sở hữu – chỉ nằm trong cây Items của menu }
procedure AddMenuItems(L: TFPList; M: TMenuItem);
var
  j: Integer;
begin
  for j := 0 to M.Count - 1 do
  begin
    if L.IndexOf(M.Items[j]) < 0 then
      L.Add(M.Items[j]);
    AddMenuItems(L, M.Items[j]);
  end;
end;

{ huỷ mọi component của form trừ ActTimer / UpdTimer; xong thì gán nil mọi trường giao diện còn trỏ vào cái đã huỷ }
procedure TMainForm.DestroyUi;
var
  freed: TFPList;
  keep: TFPList;

  procedure Collect(C: TComponent);
  var
    j: Integer;
  begin
    freed.Add(C);
    for j := 0 to C.ComponentCount - 1 do
      Collect(C.Components[j]);
    if C is TMenu then
      AddMenuItems(freed, TMenu(C).Items);
    if C is TWinControl then
      for j := 0 to TWinControl(C).ControlCount - 1 do
        if freed.IndexOf(TWinControl(C).Controls[j]) < 0 then
          Collect(TWinControl(C).Controls[j]);
  end;

  function Kept(C: TComponent): Boolean;
  begin
    Result := keep.IndexOf(C) >= 0;
  end;

var
  i: Integer;
  p: PPointer;
  c: TComponent;
begin
  freed := TFPList.Create;
  keep := TFPList.Create;
  try
    keep.Add(ActTimer);
    keep.Add(UpdTimer);
    for i := 0 to ComponentCount - 1 do
      if not Kept(Components[i]) then
        Collect(Components[i]);
    // huỷ từ cuối – component huỷ thì tự rời danh sách của chủ (và có thể kéo theo con), nên tìm lại mỗi lượt
    repeat
      c := nil;
      for i := ComponentCount - 1 downto 0 do
        if not Kept(Components[i]) then
        begin
          c := Components[i];
          Break;
        end;
      if c <> nil then
        c.Free;
    until c = nil;
    // control còn gắn vào form mà không thuộc form (hiếm) cũng huỷ
    for i := ControlCount - 1 downto 0 do
      if not Kept(Controls[i]) then
        Controls[i].Free;
    { xoá con trỏ cũ: trường giao diện (khối FUiFirst…FUiLast – chỉ trường kiểu component) còn trỏ vào component vừa
      huỷ thì gán nil – BuildUI gán lại cái nó tạo. Không quét ngoài khối: số / chuỗi / bản ghi không bao giờ bị ghi đè }
    p := PPointer(@FUiFirst);
    Inc(p);
    while PtrUInt(p) < PtrUInt(@FUiLast) do
    begin
      if (p^ <> nil) and (freed.IndexOf(p^) >= 0) then
        p^ := nil;
      Inc(p);
    end;
  finally
    keep.Free;
    freed.Free;
  end;
end;

{ kiểm tra khối trường giao diện (chạy thử – TDK_RELIVE_LOG): mọi ô giữa FUiFirst và FUiLast là nil hoặc trỏ tới một
  component còn sống thuộc form – phát hiện trường không phải component lọt vào khối, hoặc con trỏ treo.
  Trả về '' nếu ổn, không thì mô tả ô sai đầu tiên }
function TMainForm.CheckUiFields: string;
var
  live: TFPList;
  p: PPointer;
  n: Integer;

  procedure Collect(C: TComponent);
  var
    j: Integer;
  begin
    live.Add(C);
    for j := 0 to C.ComponentCount - 1 do
      Collect(C.Components[j]);
    if C is TMenu then
      AddMenuItems(live, TMenu(C).Items);
  end;

begin
  Result := '';
  if PtrUInt(@FUiLast) <= PtrUInt(@FUiFirst) then
    Exit('FUiLast <= FUiFirst');  {noi18n}
  live := TFPList.Create;
  try
    Collect(Self);
    p := PPointer(@FUiFirst);
    Inc(p);
    n := 0;
    while PtrUInt(p) < PtrUInt(@FUiLast) do
    begin
      if (p^ <> nil) and (live.IndexOf(p^) < 0) then
        Exit(Format('slot %d (offset %d): %p not a live component', [n, PtrUInt(p) - PtrUInt(Self), p^]));  {noi18n}
      Inc(p);
      Inc(n);
    end;
  finally
    live.Free;
  end;
end;

{ dựng lại giao diện theo ngôn ngữ / cỡ chữ hiện tại; trả về 2 khi xong }
function TMainForm.RebuildUI: Integer;
var
  snap: TUiSnap;
  ws: TWindowState;
  had: array[TMode] of Boolean;
  order: array of TMode;
  act: TMode;
  hasAct, updOn, live: Boolean;
  txt: string;
  m: TMode;
  i, n: Integer;
begin
  Result := 0;
  FRebuilding := True;
  ActTimer.Enabled := False;
  updOn := UpdTimer.Enabled;
  UpdTimer.Enabled := False;
  snap := TUiSnap.Create;
  try
    // 1. chụp trạng thái
    snap.Capture(Self);
    ws := WindowState;
    hasAct := ActiveView <> nil;
    act := mdRemote;
    if hasAct then
      act := ActiveView.Mode;
    // thứ tự tạo chế độ (theo thứ tự component của form) – tạo lại đúng thứ tự đó
    SetLength(order, 0);
    for m := Low(TMode) to High(TMode) do
      had[m] := Views[m] <> nil;
    for i := 0 to ComponentCount - 1 do
      if Components[i] is TModeView then
      begin
        SetLength(order, Length(order) + 1);
        order[High(order)] := TModeView(Components[i]).Mode;
      end;
    Result := 1;

    // 2. huỷ giao diện cũ (phần cần giữ của chế độ → tdk_services)
    DisableAutoSizing;
    {$IFDEF WINDOWS}
    SendMessage(Handle, WM_SETREDRAW_, 0, 0);   // Windows: không vẽ dở dang trong lúc huỷ / dựng (đỡ nháy)
    {$ENDIF}
    try
      Result := 2;
      SvcRebuilding := True;
      try
        DestroyUi;
      finally
        SvcRebuilding := False;
      end;

      // 3. dựng lại
      BuildUI;
      for i := 0 to High(order) do
        if had[order[i]] then
          NeedView(order[i]);
      RefreshVerBtn;
    finally
      EnableAutoSizing;
      {$IFDEF WINDOWS}
      SendMessage(Handle, WM_SETREDRAW_, 1, 0);
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_FRAME or RDW_INVALIDATE or RDW_ALLCHILDREN);
      {$ENDIF}
    end;
    n := SvcDropAll;   // phần đã cất mà không chế độ nào nhận (không nên có) – giải phóng đúng cách
    if n > 0 then
      LblStatus.Caption := Format('relive: dropped %d', [n]);  {noi18n}

    // 4. khôi phục trạng thái
    snap.Restore(Self);
    if hasAct then
      OpenMode(act, '')
    else
      LayoutHeader;
    for m := Low(TMode) to High(TMode) do   // việc đang chạy trên thẻ màn hình chính (như ActTick)
      if (Cards[m] <> nil) and (Views[m] <> nil) then
      begin
        txt := Views[m].Activity(live);
        Cards[m].SetActivity(txt, live);
      end;
    if WindowState <> ws then
      WindowState := ws;
    Application.QueueAsyncCall(@ReliveRepaint, 0);
    Result := 2;
  finally
    snap.Free;
    FRebuilding := False;
    ActTimer.Enabled := True;
    UpdTimer.Enabled := updOn;
  end;
end;

{ GTK2: ô nhập / ô chữ nhiều dòng tạo trong lúc cửa sổ đang hiện thì khung bo tròn (TFieldFrame) có thể giữ cỡ mặc định
  và nằm trên ô – đặt lại sau khi bố cục đã xong }
procedure TMainForm.ReliveRepaint(Data: PtrInt);
begin
  if FRebuilding then
    Exit;
  SyncFieldFrames(Self);
end;

procedure TMainForm.SettingsRelive(Sender: TObject);
begin
  FReopenSettings := True;
  QueueRelive;
end;

procedure TMainForm.ReopenSettings(Data: PtrInt);
begin
  if not FRebuilding and (RebuildBlocker = '') then
    SettingsClick(nil);
end;

{ chạy thử (chỉ khi đặt biến môi trường): TDK_RELANG=en,vi,en · TDK_REZOOM=125,100 · TDK_RELIVE_EVERY=<ms> (mặc định
  2000) · TDK_RELIVE_LOG=<tệp> ghi mỗi lượt: thời gian dựng, RSS, số phần còn cất, khối trường giao diện ·
  TDK_RELIVE_QUIT=<ms> đóng app sau lượt cuối (đo rò bộ nhớ bằng bản -gh) }
procedure TMainForm.ReliveTestTick;
var
  ln, lg, zm, rss, live: string;
  p, k: Integer;
  t0: QWord;
  sl: TStringList;
  f: TextFile;
begin
  if FReliveSteps = nil then
  begin
    lg := GetEnvironmentVariable('TDK_RELANG');
    zm := GetEnvironmentVariable('TDK_REZOOM');
    FReliveSteps := TStringList.Create;
    if (lg = '') and (zm = '') then
      Exit;
    sl := TStringList.Create;
    try
      sl.CommaText := lg;
      for k := 0 to sl.Count - 1 do
        FReliveSteps.Add(sl[k] + '|');
      sl.CommaText := zm;
      for k := 0 to sl.Count - 1 do
        if k < FReliveSteps.Count then
          FReliveSteps[k] := FReliveSteps[k] + sl[k]
        else
          FReliveSteps.Add('|' + sl[k]);
    finally
      sl.Free;
    end;
    FReliveLog := GetEnvironmentVariable('TDK_RELIVE_LOG');
    if FReliveLog <> '' then   // khối trường giao diện sau BuildUI lần đầu
      with TStringList.Create do
        try
          Add('start uifields=' + IfThen(CheckUiFields = '', 'ok', CheckUiFields));  {noi18n}
          SaveToFile(FReliveLog);
        finally
          Free;
        end;
    FReliveAt := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('TDK_RELIVE_EVERY'), 2000)) + 3000;
    Exit;
  end;
  if (FReliveSteps.Count = 0) or (GetTickCount64 < FReliveAt) or FRelivePending then
  begin
    if (FReliveSteps.Count = 0) and (FReliveAt > 0) and (GetEnvironmentVariable('TDK_RELIVE_QUIT') <> '') and
      (GetTickCount64 > FReliveAt + QWord(StrToIntDef(GetEnvironmentVariable('TDK_RELIVE_QUIT'), 3000))) then
    begin
      FReliveAt := 0;
      Close;
    end;
    Exit;
  end;
  ln := FReliveSteps[0];
  FReliveSteps.Delete(0);
  p := Pos('|', ln);
  lg := Copy(ln, 1, p - 1);
  zm := Copy(ln, p + 1, MaxInt);
  if lg <> '' then
    SetCfgLang(lg);
  if zm <> '' then
    SetCfgZoom(StrToIntDef(zm, CfgZoom));
  t0 := GetTickCount64;
  ReliveAsync(0);
  rss := '';
  {$IFDEF LINUX}
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile('/proc/self/status');  {noi18n}
      for k := 0 to sl.Count - 1 do
        if Copy(sl[k], 1, 6) = 'VmRSS:' then  {noi18n}
          rss := Trim(Copy(sl[k], 7, MaxInt));
    except
    end;
  finally
    sl.Free;
  end;
  {$ENDIF}
  live := StringReplace(LiveWork(False), LineEnding, ' | ', [rfReplaceAll]);
  if FReliveLog <> '' then
  begin
    AssignFile(f, FReliveLog);
    try
      if FileExists(FReliveLog) then
        Append(f)
      else
        Rewrite(f);
      WriteLn(f, Format('step lang=%s zoom=%d ms=%d rss=%s pending=%s parked=%d comps=%d uifields=%s live=%s',  {noi18n}
        [CurLang, UiZoom, GetTickCount64 - t0, rss, BoolToStr(FRelivePending, True), SvcParkedCount, ComponentCount,
        IfThen(CheckUiFields = '', 'ok', CheckUiFields), live]));
      CloseFile(f);
    except
    end;
  end;
  FReliveAt := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('TDK_RELIVE_EVERY'), 2000));
end;

{ việc đang chạy ở MỌI chế độ (không chỉ chế độ đang mở): đang điều khiển / bị điều khiển, trình chiếu, quay, gửi sang TV…
  SkipOwnPrompt: bỏ tRecord / tTVKit (CanLeave của chúng tự hỏi) }
function TMainForm.LiveWork(SkipOwnPrompt: Boolean): string;
var
  m: TMode;
  t: string;
  live: Boolean;
begin
  Result := '';
  for m := Low(TMode) to High(TMode) do
    if (Views[m] <> nil) and not (SkipOwnPrompt and (m in [mdRecord, mdTv])) then
    begin
      t := Views[m].Activity(live);
      if live and (t <> '') then
        Result := Result + IfThen(Result <> '', LineEnding, '') + '• ' + t;   {noi18n}
    end;
end;

{ thoát / khởi động lại: hỏi từng chế độ có việc dở (tRecord: dừng và lưu; tTVKit: dừng việc đang gửi), rồi hỏi một lần nếu còn phiên }
function TMainForm.AllCanLeave(const Question: string): Boolean;
var
  m: TMode;
  lw: string;
begin
  Result := False;
  for m := Low(TMode) to High(TMode) do
    if (Views[m] <> nil) and not Views[m].CanLeave then
      Exit;
  lw := LiveWork(True);
  if (lw <> '') and (MessageDlg(AppName, lw + LineEnding + LineEnding + Question, mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  Result := True;
end;

procedure TMainForm.RelaunchApp(Sender: TObject);
begin
  if not AllCanLeave(_('Khởi động lại sẽ ngắt các việc trên. Vẫn khởi động lại?')) then
    Exit;
  StopPlay;
  RelaunchSelf;
  Application.Terminate;
end;

procedure TMainForm.HelpClick(Sender: TObject);
begin
  ShowGuide(gkUser);
end;

procedure TMainForm.AboutClick(Sender: TObject);
begin
  ShowAbout(Self, @CheckClick, @HelpClick);
  RefreshVerBtn;
end;

procedure TMainForm.SettingsClick(Sender: TObject);
begin
  ShowSettings(Self, SP_GENERAL, @CheckClick, @SettingsRelive);
  Promo.Visible := not CfgPromoHidden;
  LayoutStatus(nil);
  if FRelivePending and not FReliveQueued then   // đổi ngôn ngữ / cỡ chữ trong Cài đặt: hộp thoại vừa đóng → áp dụng luôn
    QueueRelive;
end;

{ lỗi chưa bắt: ghi DataDir/crash.log (lớp lỗi, nội dung, vị trí – có số dòng) rồi báo người dùng; không thoát app }
var
  GShowingCrash: Boolean = False;

procedure TMainForm.AppException(Sender: TObject; E: Exception);
var
  sl: TStringList;
  fn, txt: string;
  i: Integer;
  fr: PCodePointer;
begin
  txt := FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + AppName + ' ' + AppVersion + LineEnding +
    E.ClassName + ': ' + E.Message + LineEnding + BackTraceStrFunc(ExceptAddr) + LineEnding;
  fr := ExceptFrames;
  for i := 0 to ExceptFrameCount - 1 do
    txt := txt + BackTraceStrFunc(fr[i]) + LineEnding;
  fn := IncludeTrailingPathDelimiter(DataDir) + 'crash.log';
  sl := TStringList.Create;
  try
    try
      ForceDirectories(DataDir);
      if FileExists(fn) then
        sl.LoadFromFile(fn);
      sl.Add(txt);
      while sl.Count > 400 do
        sl.Delete(0);
      sl.SaveToFile(fn);
    except
    end;
  finally
    sl.Free;
  end;
  // lỗi lặp lại từ bộ đếm giờ (15 / 200 ms) trong lúc hộp báo đang mở: chỉ ghi log, không chồng thêm hộp báo
  if GShowingCrash then
    Exit;
  GShowingCrash := True;
  try
    MessageDlg(AppName, _('Có lỗi xảy ra: ') + E.Message + LineEnding + LineEnding +
      _('Chi tiết đã ghi vào: ') + fn + LineEnding + _('Gửi file này cho tinsoftware để sửa nhanh.'), mtError, [mbOK], 0);
  finally
    GShowingCrash := False;
  end;
end;

procedure TMainForm.PromoHide(Sender: TObject);
begin
  SetCfgPromoHidden(True);
  Promo.Visible := False;
  LayoutStatus(nil);
end;

procedure TMainForm.LayoutStatus(Sender: TObject);
var
  pw: Integer;
begin
  if (StatusBar = nil) or (LblStatus = nil) or (Promo = nil) then
    Exit;
  pw := 0;
  if Promo.Visible then
  begin
    pw := Promo.PreferredWidth(StatusBar.ClientWidth div 2);
    Promo.SetBounds(StatusBar.ClientWidth - pw, 0, pw, StatusBar.ClientHeight);
  end;
  LblStatus.SetBounds(S(12), (StatusBar.ClientHeight - LblStatus.Height) div 2, StatusBar.ClientWidth - pw - S(24),
    LblStatus.Height);
end;

procedure TMainForm.StartCheck(Silent: Boolean);
begin
  if UpdThread <> nil then
    Exit;
  UpdSilent := Silent;
  UpdThread := TUpdCheckThread.Create(False);
  UpdTimer.Enabled := True;
  if not Silent then
    Screen.Cursor := crAppStart;
end;

procedure TMainForm.CheckClick(Sender: TObject);
begin
  StartCheck(False);
end;

{ nút phiên bản (tGKIT mục 5 – Chuẩn tKit 12/2026): chữ, màu, gợi ý theo tình trạng cập nhật }
procedure TMainForm.RefreshVerBtn;
var
  lv, chk: string;
  st: TUpdState;
begin
  if BtnVer = nil then
    Exit;
  lv := UpdLatestKnown;
  chk := UpdLastChecked;
  st := UpdState;
  FVerShort := AppVersion;
  if UpdZip <> '' then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'rotate-cw';
    FVerFull := _('Khởi động lại để cập nhật');
    BtnVer.Hint := Format(_('Đã tải bản %s – bấm để khởi động lại và dùng bản mới (đang dùng %s).'), [UpdInfo.Version, AppVersion]);
  end
  else if UpdThread is TUpdDownloadThread then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'cloud-download';
    FVerFull := Format(_('Đang tải %s…'), [UpdInfo.Version]);
    BtnVer.Hint := Format(_('Đang tải bản %s ở nền (đang dùng %s).'), [UpdInfo.Version, AppVersion]);
  end
  else
    case st of
      usLatest:
        begin
          BtnVer.Kind := bkOk;
          BtnVer.Icon := 'check';
          FVerFull := AppVersion;
          BtnVer.Hint := Format(_('Đang dùng bản mới nhất (%s) · kiểm tra lúc %s – bấm để xem Giới thiệu.'), [AppVersion, chk]);
        end;
      usNew:
        begin
          BtnVer.Kind := bkWarn;
          BtnVer.Icon := 'cloud-download';
          FVerFull := Format(_('Có bản %s'), [lv]);
          FVerShort := lv;
          BtnVer.Hint := Format(_('Có bản mới %s (đang dùng %s) – bấm để xem có gì mới và cập nhật.'), [lv, AppVersion]);
        end;
      usOld:
        begin
          BtnVer.Kind := bkErr;
          BtnVer.Icon := 'triangle-alert';
          FVerFull := Format(_('%s · đã cũ'), [AppVersion]);
          BtnVer.Hint := UpdOldReason + ' ' + _('Bấm để cập nhật.');
        end;
    else
      begin
        BtnVer.Kind := bkGhost;
        BtnVer.Icon := 'refresh-cw';
        FVerFull := AppVersion;
        BtnVer.Hint := Format(_('Phiên bản %s · chưa kiểm tra bản mới – bấm để kiểm tra ngay.'), [AppVersion]);
      end;
    end;
  if Header <> nil then
    LayoutHeader;
  BtnVer.Invalidate;
end;

procedure TMainForm.UpdClick(Sender: TObject);
begin
  if UpdZip <> '' then
  begin
    ApplyDownloaded;
    Exit;
  end;
  if UpdThread <> nil then
    Exit;   // đang kiểm tra / đang tải
  case UpdState of
    usLatest:
      AboutClick(nil);
    usNew, usOld:
      if UpdInfo.Ok and UpdInfo.Newer then
        OfferUpdate
      else
        StartCheck(False);
  else
    StartCheck(False);
  end;
end;

procedure TMainForm.UpdTick(Sender: TObject);
var
  ok: Boolean;
begin
  if UpdThread = nil then
  begin
    UpdTimer.Enabled := False;
    Exit;
  end;
  if UpdThread is TUpdCheckThread then
  begin
    if not TUpdCheckThread(UpdThread).Done then
      Exit;
    UpdThread.WaitFor;
    UpdInfo := TUpdCheckThread(UpdThread).Info;
    FreeAndNil(UpdThread);
    UpdTimer.Enabled := False;
    Screen.Cursor := crDefault;
    if UpdInfo.Ok then
    begin
      MarkUpdateChecked;
      RememberLatest(UpdInfo);
    end;
    RefreshVerBtn;
    if not UpdInfo.Ok then
    begin
      if not UpdSilent then
        MessageDlg(AppName, _('Không kiểm tra được bản mới: ') + UpdInfo.Err, mtWarning, [mbOK], 0);
      Exit;
    end;
    if not UpdInfo.Newer then
    begin
      if not UpdSilent then
        MessageDlg(AppName, Format(_('Bạn đang dùng bản mới nhất (%s).'), [AppVersion]), mtInformation, [mbOK], 0);
      Exit;
    end;
    // tự kiểm tra: bản người dùng đã chọn "Bỏ qua" thì chỉ hiện nút, không bật hộp thoại
    if UpdSilent and (UpdInfo.Version = UpdateSkipped) then
      Exit;
    OfferUpdate;
  end
  else if UpdThread is TUpdDownloadThread then
  begin
    if not TUpdDownloadThread(UpdThread).Done then
      Exit;
    UpdThread.WaitFor;
    ok := TUpdDownloadThread(UpdThread).Ok;
    UpdZip := TUpdDownloadThread(UpdThread).Zip;
    if not ok then
      MessageDlg(AppName, _('Không tải được bản cập nhật: ') + TUpdDownloadThread(UpdThread).Err, mtError, [mbOK], 0);
    FreeAndNil(UpdThread);
    UpdTimer.Enabled := False;
    Screen.Cursor := crDefault;
    Caption := AppName + ' – ' + _(AppTagline);
    if not ok then
      UpdZip := '';
    RefreshVerBtn;
    if ok then
      ApplyDownloaded(True);
  end;
end;

procedure TMainForm.OfferUpdate;
var
  c: TUpdChoice;
  can: Boolean;
  th: TUpdDownloadThread;
begin
  if (UpdThread <> nil) or not UpdInfo.Newer then
    Exit;
  can := CanSelfUpdate and (UpdInfo.AssetUrl <> '');
  c := UpdateDialog(UpdInfo, can);
  case c of
    ucSkip:
      begin
        SkipUpdateVersion(UpdInfo.Version);
        Exit;
      end;
    ucLater:
      Exit;
  end;
  if not can then
  begin
    if UpdInfo.PageUrl <> '' then
      OpenInShell(UpdInfo.PageUrl)
    else
      OpenInShell(ReleasesUrl);
    Exit;
  end;
  th := TUpdDownloadThread.Create(True);
  th.Info := UpdInfo;
  UpdThread := th;
  th.Start;
  UpdTimer.Enabled := True;   // tải nền: nút phiên bản báo tiến độ – không đổi con trỏ cả app
  Caption := AppName + ' – ' + Format(_('Đang tải bản %s…'), [UpdInfo.Version]);
  RefreshVerBtn;
end;

{ đã tải xong: hỏi lưu việc đang làm, thay file app, mở lại }
procedure TMainForm.ApplyDownloaded(Auto: Boolean);
var
  err: string;
begin
  // tải xong tự động: đang có phiên / trình chiếu / quay ở bất kỳ chế độ nào thì KHÔNG tự khởi động lại – chờ người dùng bấm
  if Auto and (LiveWork(False) <> '') then
  begin
    RefreshVerBtn;   // nút phiên bản cam: "Khởi động lại để cập nhật" – người dùng bấm khi xong việc
    Exit;
  end;
  if not AllCanLeave(_('Cập nhật sẽ khởi động lại app và ngắt các việc trên. Vẫn cập nhật?')) then
  begin
    MessageDlg(AppName, _('Đã tải bản mới – bấm nút "Khởi động lại để cập nhật" trên thanh đầu khi sẵn sàng.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  StopPlay;
  if not ApplyUpdate(UpdZip, err) then
  begin
    MessageDlg(AppName, _('Không cài được bản cập nhật: ') + err, mtError, [mbOK], 0);
    Exit;
  end;
  RelaunchSelf;
  Application.Terminate;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := AllCanLeave(_('Thoát sẽ ngắt các việc trên. Vẫn thoát?'));
  if CanClose then
  begin
    StopPlay;
    CleanTemp;
    FreeAndNil(FReliveSteps);
  end;
end;

end.

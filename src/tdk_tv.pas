{ tDesKit – thẻ **tTVKit**: soạn màn hình chờ thương hiệu cho Android TV / Google TV (app tTVKit trên TV).
  - Trái: các mục cài đặt (thương hiệu, nền, giờ & thời tiết, thông báo, mã QR) – sửa tới đâu xem trước tới đó, bản nháp tự lưu
    trong DataDir/tv.
  - Phải: TTvPreview – khung 16:9 vẽ theo đúng bố cục SaverView.kt của tTVKit (tọa độ gốc 1920 × 1080) + khung Gửi sang TV
    (địa chỉ + mã PIN đang hiện trên TV).
  - Mở / Lưu hồ sơ .zip dùng chung với tTVKit. Gửi, lấy, thêm ảnh chạy nền qua RunWork; trong lúc đó khóa cột trái.
  Phần không giao diện: tdk_tvcore. }
unit tdk_tv;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, CheckLst, Menus, Forms, Dialogs, LCLType, LCLIntf, Types, GraphType, IntfGraphics, FPImage,
  tdk_ui, tdk_combo, tdk_field, tdk_modes, tdk_view, tdk_menu, tdk_tvwidget, tdk_tvcore, tdk_tvdecor;

type
  { đọc + cắt ảnh nền đúng cỡ khung xem trước, trong luồng nền }
  TBgLoad = class(TThread)
  private
    FFile: string;
    FW, FH: Integer;
    FFit: Boolean;
  protected
    procedure Execute; override;
  public
    Img: TRaster;
    Ok: Boolean;
    Err: string;
    constructor Create(const AFile: string; AW, AH: Integer; AFit: Boolean);
  end;

  { TTvPreview }

  TTvPreview = class(TCustomControl)
  private
    FCards: array of record Id: string; R: TRect; end;   // các widget đang hiện, theo khung 1920 × 1080
    FHot: Integer;             // widget dưới con trỏ, -1 = không
    FDrag: Integer;            // 0 không · 1 chờ kéo · 2 dời chỗ · 3 đổi cỡ
    FFrom: TPoint;
    FStartR, FGhost: TRect;
    FLineX, FLineY: Integer;   // đường gióng đang hiện, -1 = không
    FOnBoxes: TNotifyEvent;
    FProf: TTvProfile;
    FBmp, FMask: TBitmap;
    FSig, FBgKey, FWantKey: string;
    FBg: TRaster;
    FBgOk: Boolean;
    FLogo: TRaster;
    FLogoRev: Integer;
    FLoad: TBgLoad;
    FStart: QWord;
    FTick: TTimer;
    FDropped, FBgErr, FPatKey: string;
    FPat: TRaster;             // nền chuyển màu + họa tiết đã vẽ sẵn
    FRetryAt: QWord;           // ảnh nền đọc hỏng: thử lại sau (tệp có thể đang được chép)
    FTries: Integer;
    function CardAt(X, Y: Integer): Integer;
    function OnGrip(I, X, Y: Integer): Boolean;
    function ToView(const R: TRect): TRect;
    procedure Snap(var V: Integer; Size, Span: Integer; Vert: Boolean; out Line: Integer);
    procedure Tick(Sender: TObject);
    procedure Build(W, H: Integer; const ANotice: string);
    function ScreenRect: TRect;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure DblClick; override;
  public
    constructor Create(AOwner: TComponent; AProf: TTvProfile); reintroduce;
    { người dùng vừa kéo một widget tới chỗ khác / đổi cỡ }
    property OnBoxes: TNotifyEvent read FOnBoxes write FOnBoxes;
    destructor Destroy; override;
    { các widget không đủ chỗ hiện }
    property Dropped: string read FDropped;
    { vẽ một hình thu nhỏ W × H của hồ sơ V; ảnh nền lấy từ khung xem trước From }
    function Shot(V: TTvProfile; W, H: Integer; From: TTvPreview): TBitmap;
    { chiếu ngay ảnh thứ I }
    procedure ShowSlide(I: Integer);
  end;

  TRowKind = (rkAlways, rkGradient, rkMedia, rkQrLink, rkQrWifi, rkQrAny, rkQrBox, rkWeather, rkPlace, rkNotice, rkWid, rkNoWid, rkDrop, rkWelcome, rkQuotes, rkDates, rkWorld, rkClock, rkDate, rkLunar, rkApps,
    rkBack, rkSlide, rkGreet, rkGreetDate, rkVideo, rkVidFile, rkVidTube, rkSong, rkLogo, rkOrder, rkBoxes, rkWv, rkWvFile, rkWvTube,
    rkMenu, rkStaff, rkRooms, rkBank, rkRates, rkRule, rkNameOwn, rkSloOwn);

  { TThumbGrid – lưới hình thu nhỏ 16:9 có tên bên dưới, chọn bằng chuột hoặc phím mũi tên }

  TThumbGrid = class(TCustomControl)
  private
    FItems: array of record
      Cap, Tip: string;
      Bmp: TBitmap;
      Old: Boolean;            // cần vẽ lại
    end;
    FCols, FIndex, FHot, FPlay: Integer;
    FOnChange: TNotifyEvent;
    procedure SetIndex(V: Integer);
    function CellW: Integer;
    function CellH: Integer;
    function At(X, Y: Integer): Integer;
    procedure Pick(I: Integer);
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Add(const ACap: string; const ATip: string = '');
    { cỡ hình; chiều cao cả lưới với bề rộng đang có }
    function ThumbW: Integer;
    function ThumbH: Integer;
    function NeedHeight: Integer;
    procedure Outdate;
    function NextOld: Integer;                 // -1 = đủ hình rồi
    procedure SetBmp(I: Integer; B: TBitmap);  // B thuộc về lưới
    property Cols: Integer read FCols write FCols;
    property Index: Integer read FIndex write SetIndex;
    property Play: Integer read FPlay write FPlay;   // mục có dấu phát (video); -1 = không
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { TSecHead – một dòng tiêu đề: widget đang bật thì bấm để thu / mở phần tùy chỉnh, chưa bật thì chữ mờ, bấm để bật }

  TSecHead = class(TCustomControl)
  private
    FHot: Boolean;
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    Ids: TStringArray;
    On_, Closed, Always: Boolean;
    constructor Create(AOwner: TComponent); override;
  end;

  { TSideTabs – dãy thẻ dọc bên trái: biểu tượng trên, chữ dưới; cửa sổ thấp thì chỉ còn biểu tượng (rê chuột hiện tên) }

  TSideTabs = class(TCustomControl)
  private
    FCaps, FIcons: TStringArray;
    FIndex, FHot, FMark: Integer;
    FOnChange: TNotifyEvent;
    function ItemH: Integer;
    function TabAt(Y: Integer): Integer;
    procedure SetIndex(V: Integer);
    procedure SetMark(V: Integer);
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Resize; override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    function Add(const ACap, AIcon: string): Integer;
    { bề rộng hợp với chiều cao đang có }
    function NeedWidth(H: Integer): Integer;
    property Index: Integer read FIndex write SetIndex;
    property Mark: Integer read FMark write SetMark;   // thẻ có điều cần xem (chấm cam); -1 = không
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { TTvView }

  TTvView = class(TModeView)
  private
    P: TTvProfile;
    Link: TTvLink;
    Tabs: TSideTabs;
    FTab: Integer;             // thẻ đang dựng (BuildLeft)
    PL: TScrollBox;
    PR, PSend: TPanel;
    Preview: TTvPreview;
    FRows: array of record
      Box: TPanel;
      Kind: TRowKind;
      Tab, Sec: Integer;
      Dim: Boolean;
    end;
    FSecs: array of TSecHead;  // tiêu đề tùy chỉnh từng widget
    FSec: Integer;             // nhóm đang dựng, -1 = ngoài nhóm
    BLive: array[0..4] of TTdkButton;
    FBinds: array of record
      C: TControl;
      Key: string;
      Vals: TStringArray;
    end;
    FLock: Boolean;
    FFile, FTmp, FSrcErr: string;
    FAdd: TStringList;
    FSending, FNewMedia, FNewSong: Boolean;
    FOnCast: TNotifyEvent;
    FApk, FUpdMsg: string;     // tệp APK người dùng chọn ('' = tải bản mới nhất) · kết quả cập nhật
    FUpdPick: Boolean;         // không có bản mới để tải → hỏi chọn tệp APK
    LstMedia, LstNotice: TListBox;
    ENotice: TMemo;
    EFrom, ETo, EAddr, EPin: TEdit;
    CDays, CCity, CTheme: TTdkCombo;
    GPreset, GLayout, GOcc: TThumbGrid;
    FShot: TTvPreview;         // chỉ để vẽ hình thu nhỏ, không hiện
    FThumbTimer: TTimer;
    FThumbSig, FThumbWant: string;
    FThumbAt: QWord;
    FRuleIds: TStringArray;
    FKeepRule: Boolean;
    LstSong: TListBox;
    LVid, LTube: TLabel;
    BtnSongDel: TTdkButton;
    LstApps: TCheckListBox;
    FAppIds: TStringArray;     // tên gói theo từng dòng của LstApps
    BtnApps, BtnAppUp, BtnTvs: TTdkButton;
    MTv: TTdkPopup;
    FTvInfo: string;           // tên TV vừa nối
    FOldApp: string;           // bản app TV quá cũ cho các tùy chỉnh đang dùng
    CWid: array[0..High(TV_WIDGETS)] of TCheckBox;
    LstRule: TListBox;
    CRule, CRDays: TTdkCombo;
    ERFrom, ERTo, ER1, ER2: TEdit;
    BtnRuleDel, BtnRuleUp: TTdkButton;
    EMenu: TMemo;
    LDrop: TLabel;
    LLogo: TLabel;
    LstOrder: TListBox;
    CWvFile: TTdkCombo;
    FForWidget: Boolean;
    FOldMedia: TStringArray;
    BtnOrdUp, BtnOrdDown: TTdkButton;
    BtnLogoDel, BtnMediaDel, BtnNoticeDel, BtnSend, BtnFetch, BtnCast: TTdkButton;
    LProg, LSend, LAddr, LPin: TLabel;
    FProgTimer: TTimer;
    // TV đang chọn (đang gửi / lấy / chiếu tới): tên · địa chỉ · đã ghép, chấm xanh = TV đang trả lời
    LCurTv: TLabel;
    DotTv: TShape;
    FPing: TThread;
    FCurSig: string;
    FLowSend: Boolean;   // khung gửi thu nhỏ (cửa sổ thấp) → dòng TV dạng ngắn
    FCurIp, FCurName, FCurWant: string;   // bản nhớ cho dòng TV (đọc tệp / khóa khi đổi địa chỉ hoặc mỗi 5 giây)
    FCurAt: QWord;
    FCurPaired: Boolean;
    procedure CurTvTick;
    procedure CurTvClick(Sender: TObject);
    function Row(K: TRowKind; H: Integer): TPanel;
    procedure Bind(C: TControl; const Key: string);
    function Cap(B: TWinControl; const T: string; X, Y, W: Integer; Col: TColor): TLabel;
    procedure RowHead(const T, AIcon: string);
    procedure TabChange(Sender: TObject);
    procedure RowEdit(K: TRowKind; const T, Key: string; MaxLen: Integer);
    procedure RowCombo(K: TRowKind; const T, Key: string; const Vals, Names: array of string);
    procedure RowMemo(K: TRowKind; const T, Key: string; MaxLen, H: Integer);
    procedure PresetChange(Sender: TObject);
    procedure OccChange(Sender: TObject);
    procedure LoadSongs(Keep: Boolean);
    procedure SongAddClick(Sender: TObject);
    procedure SongDelClick(Sender: TObject);
    procedure SongPick(Sender: TObject);
    procedure ShowVid;
    procedure WidClick(Sender: TObject);
    procedure FillOrder(Sel: Integer);
    procedure BoxesMoved(Sender: TObject);
    procedure BoxesClear(Sender: TObject);
    procedure QrBoxClear(Sender: TObject);
    procedure FillWvFile;
    procedure WvFilePick(Sender: TObject);
    procedure WvAddClick(Sender: TObject);
    procedure OrderPick(Sender: TObject);
    procedure OrderClick(Sender: TObject);
    procedure LayoutPick(Sender: TObject);
    procedure ThumbTick(Sender: TObject);
    function AddGrid(ACols: Integer; Ev: TNotifyEvent): TThumbGrid;
    procedure FitGrid(G: TThumbGrid);
    procedure LoadPreset;
    procedure ThemeChange(Sender: TObject);
    procedure LoadTheme;
    procedure LoadApps;
    procedure AppsClick(Sender: TObject);
    procedure WorkApps;
    procedure AppsOffClick(Sender: TObject);
    procedure AppsDone(Ok: Boolean; const Err: string);
    function GrabApps(out Err: string): Boolean;
    procedure AppCheck(Sender: TObject);
    procedure AppPick(Sender: TObject);
    procedure AppUpClick(Sender: TObject);
    procedure TvsClick(Sender: TObject);
    procedure TvPickClick(Sender: TObject);
    procedure TvForgetClick(Sender: TObject);
    procedure AddrChange(Sender: TObject);
    procedure ShowPaired;
    procedure CellCombo(b: TPanel; const T, Key: string; const Vals, Names: array of string; X, W: Integer);
    procedure CellColor(b: TPanel; const T, Key: string; X: Integer);
    procedure RowOwn(K: TRowKind; const Key: string; const Names: array of string);
    procedure Section(const Ids: array of string; const T: string = ''; Always: Boolean = False);
    procedure SecClick(Sender: TObject);
    procedure LiveBtn(B: TPanel; I: Integer; const Id, T, AIcon: string; ATab, X, Y: Integer);
    procedure WifiClick(Sender: TObject);
    procedure RowSpin(K: TRowKind; const T, Key: string; Lo, Hi, Step: Integer);
    procedure RowCheck(K: TRowKind; const T1, K1, T2, K2: string);
    procedure RowText(K: TRowKind; const T, Key, TBold: string; const Vals, Names: array of string);
    procedure RowColor(K: TRowKind; const T1, K1, T2, K2: string);
    function MkBtn(B: TWinControl; const T, AIcon: string; Kind: TBtnKind; Ev: TNotifyEvent): TTdkButton;
    procedure BuildLeft;
    procedure BuildRight;
    procedure DimRow(I: Integer; ADim: Boolean);
    procedure Relayout(Sender: TObject);
    procedure SendResize(Sender: TObject);
    procedure LoadUi;
    procedure LoadMediaList(Keep: Boolean);
    procedure LoadNotices(Sel: Integer);
    function RuleBox(B: TWinControl; X, Y, W: Integer; const AHint: string): TEdit;
    procedure RuleItem(const Id, AName: string);
    procedure LoadNoticeFields;
    procedure LoadRules(Sel: Integer);
    procedure LoadRuleFields;
    procedure RuleAddClick(Sender: TObject);
    procedure RuleDelClick(Sender: TObject);
    procedure RuleUpClick(Sender: TObject);
    procedure RulePick(Sender: TObject);
    procedure RuleEdited(Sender: TObject);
    procedure SoldClick(Sender: TObject);
    procedure Edited(Sender: TObject);
    procedure SwatchPaint(Sender: TObject);
    procedure SwatchClick(Sender: TObject);
    procedure CityChange(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure LogoClick(Sender: TObject);
    procedure LogoDelClick(Sender: TObject);
    procedure MediaAddClick(Sender: TObject);
    procedure MediaDelClick(Sender: TObject);
    procedure MediaPick(Sender: TObject);
    procedure NoticeAddClick(Sender: TObject);
    procedure NoticeDelClick(Sender: TObject);
    procedure NoticePick(Sender: TObject);
    procedure NoticeEdited(Sender: TObject);
    procedure SendClick(Sender: TObject);
    procedure FetchClick(Sender: TObject);
    procedure ProgTick(Sender: TObject);
    procedure ShowDropped;
    procedure WorkAdd;
    procedure AddDone(Ok: Boolean; const Err: string);
    procedure WorkSend;
    procedure SendDone(Ok: Boolean; const Err: string);
    procedure WorkFetch;
    procedure FetchDone(Ok: Boolean; const Err: string);
    function StartJob(W: TWorkProc; const Msg: string; Done: TJobDone): Boolean;
    procedure EndJob;
    procedure AddFiles(L: TStrings);
    procedure OpenProfile(const FN: string);
    function ReplaceOk: Boolean;
    procedure CastClick(Sender: TObject);
    procedure UpdateClick(Sender: TObject);
    procedure InstallClick(Sender: TObject);
    procedure LiveClick(Sender: TObject);
    procedure FamilyClick(Sender: TObject);
    procedure WorkUpdate;
    procedure UpdateDone(Ok: Boolean; const Err: string);
    function Target: Boolean;
  public
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    destructor Destroy; override;
    procedure OpenFile(const FN: string); override;
    procedure OpenFiles(Files: TStrings); override;
    function Accepts(const FN: string): Boolean; override;
    function HandleKey(Key: Word; Shift: TShiftState): Boolean; override;
    function CanLeave: Boolean; override;
    function TvAddr: string;
    function TvPin: string;
    property OnCast: TNotifyEvent read FOnCast write FOnCast;
  end;

implementation

uses
  StrUtils, DateUtils, fpjson, LazUTF8, SyncObjs, tdk_brand, tdk_i18n, tdk_sys, tdk_tools, tdk_media, tdk_recent, tdk_tvoccasion, tdk_update, tdk_tvinstall, tdk_tvapps, tdk_tvfind, tdk_tvlive, tdk_tvfamily,
  tdk_services;

const
  PARK_TV = 'ttvkit';  {noi18n}

type
  { hồ sơ tTVKit đang soạn (kể cả thay đổi chưa lưu ra .zip), tệp đang mở, TV vừa nối, thẻ đang xem – giữ qua lần dựng lại
    giao diện (đổi ngôn ngữ / cỡ chữ) }
  TTvPark = class
    Prof: TTvProfile;
    FileName, TvInfo, OldApp: string;
    Tab, Scroll: Integer;
    destructor Destroy; override;
  end;

destructor TTvPark.Destroy;
begin
  FreeAndNil(Prof);
  inherited Destroy;
end;

{ ───────── TV đang kết nối ───────── }

type
  { hỏi TV đang chọn (/api/who) mỗi 10 giây ở luồng nền – giao diện chỉ đọc kết quả, không chờ mạng.
    Có WantId (= TvIdOf(khóa ghép đã lưu)) thì so: TV trả lời ở địa chỉ này mà id khác = TV khác (DHCP cấp lại IP) }
  TTvPing = class(TThread)
  private
    FLock: TCriticalSection;
    FTarget, FWant, FDoneFor, FName, FVer: string;
    FState: Integer;   // 0 đang kiểm tra · 1 TV đang trả lời · 2 không trả lời · 3 TV khác ở địa chỉ này
    FKick: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetTarget(const Ip, WantId: string);
    procedure Recheck;
    procedure Get(out Ip, Name, Ver: string; out State: Integer);
  end;

constructor TTvPing.Create;
begin
  FLock := TCriticalSection.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TTvPing.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

procedure TTvPing.SetTarget(const Ip, WantId: string);
begin
  FLock.Enter;
  try
    if (Ip <> FTarget) or (WantId <> FWant) then
    begin
      FTarget := Ip;
      FWant := WantId;
      FState := 0;
      FName := '';
      FVer := '';
      FDoneFor := '';
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TTvPing.Recheck;
begin
  FLock.Enter;
  FKick := True;
  FLock.Leave;
end;

procedure TTvPing.Get(out Ip, Name, Ver: string; out State: Integer);
begin
  FLock.Enter;
  try
    Ip := FDoneFor;
    Name := FName;
    Ver := FVer;
    State := FState;
    if FDoneFor <> FTarget then
      State := 0;
  finally
    FLock.Leave;
  end;
end;

procedure TTvPing.Execute;
var
  ip, want, last: string;
  f: TTvFound;
  ok, kick: Boolean;
  next: QWord;
  st: Integer;
begin
  last := '';
  next := 0;
  while not Terminated do
  begin
    FLock.Enter;
    ip := FTarget;
    want := FWant;
    kick := FKick;
    FKick := False;
    FLock.Leave;
    if (ip <> '') and (kick or (ip <> last) or (GetTickCount64 >= next)) then
    begin
      f := Default(TTvFound);
      ok := TvWho(ip, f);
      if Terminated then
        Break;
      if not ok then st := 2
      else if (want <> '') and (f.Id <> '') and (f.Id <> want) then st := 3
      else st := 1;
      FLock.Enter;
      try
        if ip = FTarget then
        begin
          FDoneFor := ip;
          FState := st;
          FName := f.Name;
          FVer := f.AppVer;
        end;
      finally
        FLock.Leave;
      end;
      last := ip;
      next := GetTickCount64 + 10000;
    end;
    Sleep(200);
  end;
end;

const
  TAB_LAYOUT = 0;
  TAB_OCC = 1;
  TAB_BACK = 4;
  TAB_WIDGET = 6;
  TAB_NOTICE = 8;
  DimText = TColor($00B8A394);  // chữ của phần chưa bật
  { cùng danh sách với trang tùy chỉnh trên TV; tên riêng – không dịch }
  CITY: array[0..19] of record N: string; La, Lo: Double; end = (
    (N: 'Hà Nội'; La: 21.03; Lo: 105.85), (N: 'TP. Hồ Chí Minh'; La: 10.78; Lo: 106.7),   {noi18n}
    (N: 'Đà Nẵng'; La: 16.05; Lo: 108.2), (N: 'Hải Phòng'; La: 20.86; Lo: 106.68),   {noi18n}
    (N: 'Cần Thơ'; La: 10.03; Lo: 105.78), (N: 'Huế'; La: 16.46; Lo: 107.59),   {noi18n}
    (N: 'Nha Trang'; La: 12.24; Lo: 109.19), (N: 'Đà Lạt'; La: 11.94; Lo: 108.44),   {noi18n}
    (N: 'Vũng Tàu'; La: 10.35; Lo: 107.08), (N: 'Biên Hòa'; La: 10.95; Lo: 106.82),   {noi18n}
    (N: 'Thủ Dầu Một'; La: 10.98; Lo: 106.65), (N: 'Quy Nhơn'; La: 13.77; Lo: 109.22),   {noi18n}
    (N: 'Buôn Ma Thuột'; La: 12.67; Lo: 108.04), (N: 'Vinh'; La: 18.68; Lo: 105.68),   {noi18n}
    (N: 'Thanh Hóa'; La: 19.81; Lo: 105.78), (N: 'Hạ Long'; La: 20.95; Lo: 107.08),   {noi18n}
    (N: 'Bắc Ninh'; La: 21.19; Lo: 106.07), (N: 'Thái Nguyên'; La: 21.59; Lo: 105.85),   {noi18n}
    (N: 'Phú Quốc'; La: 10.22; Lo: 103.96), (N: 'Cà Mau'; La: 9.18; Lo: 105.15));   {noi18n}
  DAYS: array[0..2] of string = ('all', 'work', 'weekend');

{ ───────── TBgLoad ───────── }

constructor TBgLoad.Create(const AFile: string; AW, AH: Integer; AFit: Boolean);
begin
  FFile := AFile;
  FFit := AFit;
  FW := AW;
  FH := AH;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TBgLoad.Execute;
var
  r: TRaster;
  e, t: string;
  k: Double;
begin
  e := '';
  try
    // video và WebP: nhờ ffmpeg lấy một khung hình (chưa có ffmpeg thì khung xem trước ghi tên tệp)
    Ok := (TvMediaKind(FFile) = 'i') and RasterLoad(FFile, FW, FH, r, e);
    if not Ok and FFmpegReady then
    begin
      t := TempName('.png');
      if GrabFrame(FFile, IfThen(TvMediaKind(FFile) = 'v', 1, 0), '', 1920, 1080, t, e) or
        GrabFrame(FFile, 0, '', 1920, 1080, t, e) then
        Ok := RasterLoad(t, 0, 0, r, e);
      SysUtils.DeleteFile(t);
    end;
    if Ok then
    begin
      k := r.W * FH / (r.H * FW);
      // bố cục video: khổ quá khác màn hình (video dọc) thì hiện trọn khung, như app TV
      if FFit and (TvMediaKind(FFile) = 'v') and ((k < 0.8) or (k > 1.25)) then
      begin
        k := Min(FW / r.W, FH / r.H);
        Img := RasterScale(r, EnsureRange(Round(r.W * k), 1, FW), EnsureRange(Round(r.H * k), 1, FH));
      end
      else
        Img := RasterCover(r, FW, FH);
    end;
  except
    on X: Exception do
    begin
      Ok := False;
      e := X.Message;
    end;
  end;
  Err := e;
end;

{ ───────── TTvPreview ───────── }

{ số liệu ví dụ cho các widget mà TV tự lấy hoặc chỉ có lúc diễn ra sự kiện }
function TvSample: TJSONObject;
begin
  Result := TJSONObject.Create(['fx', TJSONObject.Create(['USD', 26100, 'EUR', 27900, 'JPY', 161.5, 'GBP', 32600, 'KRW', 17.8, 'CNY', 3650, 'XAU', 113500000]),
    'timer', 754, 'a', 2, 'b', 1, 'guest', 'http://192.168.1.20:8765/g', 'queue', 'A015', 'counter', '2',   {noi18n}
    'tick', SecondOf(Now) div 15 + MinuteOf(Now) * 4]);
end;

constructor TTvPreview.Create(AOwner: TComponent; AProf: TTvProfile);
begin
  inherited Create(AOwner);
  FProf := AProf;
  FLogoRev := -1;
  FHot := -1;
  ControlStyle := ControlStyle + [csOpaque];
  FBmp := TBitmap.Create;
  FMask := TBitmap.Create;
  FStart := GetTickCount64;
  FTick := TTimer.Create(Self);
  FTick.Interval := 200;
  FTick.OnTimer := @Tick;
  FTick.Enabled := True;
end;

destructor TTvPreview.Destroy;
begin
  FTick.Enabled := False;
  if FLoad <> nil then
  begin
    FLoad.WaitFor;
    FLoad.Free;
  end;
  FBmp.Free;
  FMask.Free;
  inherited Destroy;
end;

procedure TTvPreview.ShowSlide(I: Integer);
var
  n: Integer;
  now64: QWord;
begin
  n := Length(FProf.BackFiles);
  now64 := GetTickCount64;
  if (I >= 0) and (I < n) then
    FStart := now64 - QWord(I) * QWord(FProf.Int('slideSec')) * 1000;
  FSig := '';
end;

{ phần màn hình 16:9 lớn nhất nằm giữa control, chừa viền TV }
function TTvPreview.ScreenRect: TRect;
var
  w, h: Integer;
begin
  w := Max(32, ClientWidth - S(24));
  h := Max(18, ClientHeight - S(24));
  if w * 9 > h * 16 then
    w := h * 16 div 9
  else
    h := w * 9 div 16;
  Result := Bounds((ClientWidth - w) div 2, (ClientHeight - h) div 2, w, h);
end;

procedure TTvPreview.Resize;
begin
  inherited Resize;
  FSig := '';
end;

procedure TTvPreview.Tick(Sender: TObject);
var
  r: TRect;
  m, n: TStringArray;
  sec, k: Integer;
  key, sg, nt: string;
begin
  if not IsVisible then
    Exit;
  r := ScreenRect;
  sec := (GetTickCount64 - FStart) div 1000;
  key := '';
  m := FProf.BackFiles;
  if Length(m) > 0 then
    key := m[(sec div Max(1, FProf.Int('slideSec'))) mod Length(m)];
  if key <> '' then
    key := Format('%s|%dx%d%s', [key, r.Width, r.Height, IfThen(FProf.Str('layout') = 'video', 'v')]);
  if (FLoad <> nil) and FLoad.Finished then
  begin
    FLoad.WaitFor;
    FBgKey := FWantKey;
    FBgOk := FLoad.Ok;
    FBg := FLoad.Img;
    FBgErr := StringReplace(FLoad.Err, LineEnding, ' ', [rfReplaceAll]);
    if FBgOk then
      FTries := 0
    else
    begin
      Inc(FTries);
      FRetryAt := GetTickCount64 + Min(5000, 1000 * FTries);
    end;
    FreeAndNil(FLoad);
  end;
  if key = '' then
    FBgKey := ''
  else if ((key <> FBgKey) or not FBgOk and (FTries < 40) and (GetTickCount64 >= FRetryAt)) and (FLoad = nil) then
  begin
    if key <> FWantKey then
      FTries := 0;
    FWantKey := key;
    FLoad := TBgLoad.Create(FProf.MediaDir + Copy(key, 1, Pos('|', key) - 1), r.Width, r.Height, FProf.Str('layout') = 'video');
  end;
  nt := '';
  n := FProf.ActiveNotices(Now);
  if FProf.Bool('ticker') then
    nt := StringReplace(string.Join('     •     ', n), #10, ' ', [rfReplaceAll])   {noi18n}
  else if Length(n) > 0 then
  begin
    k := ((GetTickCount64 div 1000) div Max(1, FProf.Int('noticeSec'))) mod Length(n);
    nt := n[k];
  end;
  sg := Format('%d|%dx%d|%s|%s|%d|%s', [FProf.Rev, r.Width, r.Height,
    FormatDateTime(IfThen(FProf.Bool('clockSec') and FProf.Bool('clock') or (FProf.Str('layout') = 'greet') and FProf.Bool('greetCount') and
      (Pos(':', TvCountdown(FProf.Str('occasion'), Now, False)) > 0), 'yymmddhhnnss', 'yymmddhhnn'), Now), FBgKey, Ord(FBgOk), nt]);
  if (sg <> FSig) and (FDrag < 2) then
  begin
    FSig := sg;
    Build(r.Width, r.Height, nt);
    Invalidate;
  end;
end;

procedure RasterToBmp(const R: TRaster; B: TBitmap);
var
  raw: TRawImage;
begin
  raw.Init;
  raw.Description.Init_BPP32_B8G8R8_BIO_TTB(R.W, R.H);
  raw.Data := @R.Px[0];
  raw.DataSize := R.W * R.H * 4;
  B.LoadFromRawImage(raw, False);
end;

{ làm nhòe một kênh – hai lượt trung bình trượt, gần giống bóng chữ của TV }
procedure BlurMask(var M: array of Byte; W, H, Rad: Integer);
var
  t: array of Byte;
  x, y, k, sum, pass: Integer;
begin
  if Rad < 1 then
    Exit;
  t := nil;
  SetLength(t, W * H);
  for pass := 1 to 2 do
  begin
    for y := 0 to H - 1 do
    begin
      sum := 0;
      for k := -Rad to Rad do
        sum := sum + M[y * W + EnsureRange(k, 0, W - 1)];
      for x := 0 to W - 1 do
      begin
        t[y * W + x] := sum div (2 * Rad + 1);
        sum := sum + M[y * W + Min(W - 1, x + Rad + 1)] - M[y * W + Max(0, x - Rad)];
      end;
    end;
    for x := 0 to W - 1 do
    begin
      sum := 0;
      for k := -Rad to Rad do
        sum := sum + t[EnsureRange(k, 0, H - 1) * W + x];
      for y := 0 to H - 1 do
      begin
        M[y * W + x] := sum div (2 * Rad + 1);
        sum := sum + t[Min(H - 1, y + Rad + 1) * W + x] - t[Max(0, y - Rad) * W + x];
      end;
    end;
  end;
end;

{ dựng một khung hình – mọi số đo theo màn hình 1920 × 1080 như SaverView.kt, nhân tỉ lệ F }
procedure TTvPreview.Build(W, H: Integer; const ANotice: string);
type
  TItem = record
    Kind: Char;                // 't' chữ, 'i' ảnh, 'w' biểu tượng thời tiết, 'd' đồng hồ vẽ bằng hình
    T: string;
    Head, Bold, Shade: Boolean;
    Fat, Slant: Boolean;       // tô đậm thêm, nghiêng
    Px, X, Y, IW: Integer;     // X, Y, IW theo điểm ảnh khung xem trước
    Col: TColor;
    Img: TRaster;
    Face: string;            // bộ phông riêng, '' = theo hồ sơ
  end;
var
  its: array of TItem;
  base, logo, qrImg: TRaster;
  F: Double;
  qrTop, qrW, qrS: Integer;  // ô trắng của mã QR: chỗ và cạnh theo điểm ảnh; qrS = 0: không có
  panel: Boolean;            // có cột widget bên phải
  Z: Double;                 // khối quá cao thì co lại cho vừa (như SaverView.onLayout)
  cInk, cSoft, cClock: TColor;
  txFat, txSlant: Boolean;   // kiểu của chữ sắp thêm bằng AddText
  cd: TTvDrawing;
  shapeClock: Boolean;
  lay: string;
  acc: LongWord;

  function U(V: Double): Integer;
  begin
    Result := Round(V * F);
  end;

  function V(N: Double): Integer;
  begin
    Result := Round(N * F * Z);
  end;

  function RgbCol(N: LongWord): TColor;
  begin
    Result := RGBToColor(N shr 16 and 255, N shr 8 and 255, N and 255);
  end;

  { phông của bộ đang chọn; '' = bộ mặc định (hoặc máy không có phông đó) }
  function SetFace(Head, Bold: Boolean; const ASet: string): string;
  begin
    case IfThen(ASet <> '', ASet, FProf.Str('font')) of
      'modern': Result := IfThen(Head or Bold, 'tDK Modern Bold', 'tDK Modern');   {noi18n}
      'serif': Result := IfThen(Head, 'tDK Serif', IfThen(Bold, 'tDK Modern Bold', 'tDK Modern'));   {noi18n}
      'round': Result := 'tDK Round';   {noi18n}
      'hand': Result := IfThen(Head, 'tDK Hand', IfThen(Bold, 'tDK Modern Bold', 'tDK Modern'));   {noi18n}
      'poster': Result := IfThen(Head, 'tDK Poster', IfThen(Bold, 'tDK Modern Bold', 'tDK Modern'));   {noi18n}
    else
      Result := '';
    end;
    {$IFNDEF WINDOWS}
    if (Result <> '') and (Screen.Fonts.IndexOf(Result) < 0) then
      Result := '';
    if Result <> '' then
      Result := Result + ',';
    {$ENDIF}
  end;

  procedure SetFont(C: TCanvas; const It: TItem);
  var
    fc: string;

    function Look(B: Boolean): TFontStyles;
    begin
      Result := [];
      if B then
        Include(Result, fsBold);
      if It.Slant then
        Include(Result, fsItalic);
    end;

  begin
    fc := SetFace(It.Head, It.Bold, It.Face);
    if fc <> '' then
    begin
      C.Font.Name := fc;
      C.Font.Height := -Max(4, Round(It.Px * F));
      C.Font.Style := Look(It.Fat);
      C.Font.Quality := fqAntialiased;
      Exit;
    end;
    // TV dùng bản SemiBold – trên Windows đó là một họ phông riêng
    if It.Head and BrandFontsOk then
      C.Font.Name := FontHead + ' SemiBold'   {noi18n}
    else if It.Head then
      C.Font.Name := UIFontHead
    else
      C.Font.Name := UIFontBody;
    C.Font.Height := -Max(4, Round(It.Px * F));
    C.Font.Style := Look(It.Bold or It.Fat);
    C.Font.Quality := fqAntialiased;
  end;

  { chiều cao dòng và đường chân chữ như TextView trên TV: theo bảng hhea của phông. Windows lấy số usWin – với Chakra Petch
    cao hơn 40% nên các dòng giãn ra và lệch xuống so với TV. Gọi sau SetFont }
  procedure TvLine(C: TCanvas; const It: TItem; out LineH, Up: Integer);
  var
    px, asc, desc: Integer;
    a, d: Double;
    tm: TLCLTextMetric;
    st: string;
  begin
    st := IfThen(It.Face <> '', It.Face, FProf.Str('font'));
    if st = 'round' then   {noi18n}
    begin a := 1; d := 0.25; end
    else if It.Head and (st = 'serif') then   {noi18n}
    begin a := 1.082; d := 0.251; end
    else if It.Head and (st = 'hand') then   {noi18n}
    begin a := 0.92; d := 0.28; end
    else if It.Head and (st = 'poster') then   {noi18n}
    begin a := 1.176; d := 0.329; end
    else if (st = 'modern') or (st = 'serif') or (st = 'hand') or (st = 'poster') then   {noi18n}
    begin a := 1; d := 0.265; end
    else if It.Head then
    begin a := 0.992; d := 0.308; end
    else
    begin a := 0.999; d := 0.201; end;
    px := Abs(C.Font.Height);
    asc := Round(a * px);
    desc := Round(d * px);
    LineH := asc + desc;
    Up := 0;
    if C.GetTextMetrics(tm) then
      Up := tm.Ascender - asc;
  end;

  procedure TextAt(C: TCanvas; const It: TItem; DY: Integer);
  var
    lh, up: Integer;
  begin
    TvLine(C, It, lh, up);
    C.TextOut(It.X, It.Y - up + DY, It.T);
  end;

  { thêm chữ trong ô rộng BW bắt đầu ở X; Al 0 trái, 1 giữa, 2 phải; tự xuống dòng, quá MaxL dòng thì "…". Trả về Y kế tiếp }
  function AddText(const T: string; Head, Bold: Boolean; Px: Integer; Col: TColor; Al, X, BW, Y, MaxL: Integer;
    Spacing: Double = 1; Shade: Boolean = True; const AFace: string = ''): Integer;
  var
    it: TItem;
    rest, ln, wd: string;
    n, q, tw, lh, up: Integer;
  begin
    it.Kind := 't';
    it.Face := AFace;
    it.Head := Head;
    it.Bold := Bold;
    it.Fat := txFat;
    it.Slant := txSlant;
    it.Shade := Shade;
    it.Px := Px;
    it.Col := Col;
    it.Img.Px := nil;
    SetFont(FBmp.Canvas, it);
    TvLine(FBmp.Canvas, it, lh, up);
    rest := Trim(StringReplace(StringReplace(T, #13, '', [rfReplaceAll]), #10, ' ', [rfReplaceAll]));
    n := 0;
    while (rest <> '') and (n < MaxL) do
    begin
      Inc(n);
      ln := rest;
      if FBmp.Canvas.TextWidth(ln) > BW then
      begin
        if n = MaxL then
        begin
          while (ln <> '') and (FBmp.Canvas.TextWidth(ln + '…') > BW) do   {noi18n}
            ln := UTF8Copy(ln, 1, UTF8Length(ln) - 1);
          ln := TrimRight(ln) + '…';   {noi18n}
          rest := '';
        end
        else
        begin
          ln := '';
          while True do
          begin
            q := PosEx(' ', rest, Length(ln) + 2);
            if q = 0 then
              q := Length(rest) + 1;
            wd := Copy(rest, 1, q - 1);
            if (FBmp.Canvas.TextWidth(wd) > BW) or (q > Length(rest)) then
              Break;
            ln := wd;
          end;
          if ln = '' then      // một từ dài hơn cả dòng – cắt theo chữ
          begin
            ln := wd;
            while (UTF8Length(ln) > 1) and (FBmp.Canvas.TextWidth(ln) > BW) do
              ln := UTF8Copy(ln, 1, UTF8Length(ln) - 1);
          end;
          rest := TrimLeft(Copy(rest, Length(ln) + 1, MaxInt));
        end;
      end
      else
        rest := '';
      tw := FBmp.Canvas.TextWidth(ln);
      it.T := ln;
      it.IW := tw;
      it.X := X + IfThen(Al = 0, 0, IfThen(Al = 1, (BW - tw) div 2, BW - tw));
      it.Y := Y;
      SetLength(its, Length(its) + 1);
      its[High(its)] := it;
      Y := Y + Round(lh * Spacing);
    end;
    Result := Y;
  end;

  { tên công ty (Key = 'name') / câu giới thiệu ('slogan') với cỡ, phông, màu riêng nếu có; Cap: cỡ % lớn nhất bố cục chứa được }
  function AddBrand(const Key: string; Head, Bold: Boolean; Px: Double; Col: TColor; Al, X, BW, Y, MaxL: Integer; Cap: Integer = 200): Integer;
  var
    t, fc: string;
  begin
    t := FProf.Str(IfThen(Key = 'name', 'company', Key));
    fc := '';
    if FProf.Bool(Key + 'Own') then
    begin
      Head := True;
      Bold := False;
      fc := FProf.Str(Key + 'Font');
      Col := HexToColor(FProf.Str(Key + 'Color'));
    end;
    txFat := FProf.Bool(Key + 'Bold');
    if txFat and (Key = 'slogan') and (fc = '') then
    begin
      Bold := True;
      txFat := FProf.Str('font') = 'round';   // bộ này chỉ có một nét
    end;
    txSlant := FProf.Bool(Key + 'Italic');
    Result := AddText(t, Head, Bold, Round(Px * Min(FProf.Int(Key + 'Size'), Cap) / 100), Col, Al, X, BW, Y, MaxL, 1, True, fc);
    txFat := False;
    txSlant := False;
  end;

  { phông, đậm, nghiêng của đồng hồ ('clock') hoặc ngày ('date', 'lunar') – khớp Ui.face trên TV }
  procedure StyleOf(const Key: string; var It: TItem);
  var
    b: Boolean;
  begin
    It.Face := FProf.Str(Key + 'Font');
    It.Slant := FProf.Bool(Key + 'Italic');
    b := FProf.Bool(Key + 'Bold');
    It.Head := (Key = 'clock') or (It.Face <> '') and (It.Face <> 'modern');
    It.Bold := not It.Head and b;
    It.Fat := b and (It.Head or (It.Face = '') and (FProf.Str('font') = 'round'));
  end;

  { bề rộng dành cho giờ và ngày; Grow: chữ đã phóng to, chừa chỗ cho mã QR cùng hàng (khớp room trong SaverView.kt) }
  function ClockRoom(Grow: Boolean): Integer;
  begin
    if (lay = 'board') or (lay = 'menu') or (lay = 'greet') or (lay = 'video') then
      Result := 620
    else if (lay = 'clock') and not panel then
      Result := 1640
    else if Grow and ((lay = 'corner') or (lay = 'right')) and panel and (FProf.QrText <> '') and not FProf.HasBox('qr') then
      Result := 760
    else
      Result := 1080;
  end;

  { cỡ chữ sau khi chỉnh, co lại nếu chữ dài nhất (Sample) không vừa chỗ – khớp Ui.style }
  function StyledPx(const Key, Sample: string; Base, Cap: Integer; var It: TItem): Integer;
  var
    tw: Integer;
  begin
    StyleOf(Key, It);
    Result := Base * Min(FProf.Int(Key + 'Size'), Cap) div 100;
    if (FProf.Int(Key + 'Size') <= 100) and (It.Face = '') and not ((Key = 'clock') and It.Fat) then
      Exit;
    It.Px := Result;
    SetFont(FBmp.Canvas, It);
    tw := FBmp.Canvas.TextWidth(Sample);
    if tw > ClockRoom(True) * F then
      Result := Trunc(Result * ClockRoom(True) * F / tw);
  end;

  { ngày dương / ngày âm }
  function AddWhen(const Key: string; Base, Al, X, BW, Y: Integer): Integer;
  var
    it: TItem;
    t, sm: string;
    en: Boolean;
    px: Integer;
  begin
    en := FProf.Str('lang') = 'en';
    if Key = 'date' then
    begin
      t := TvDateText(Now, FProf.Str('lang'));
      sm := IfThen(en, 'Wednesday, September 28, 2028', 'Chủ nhật, 28/08/2028');   {noi18n}
    end
    else
    begin
      t := TvLunarText(Now, FProf.Str('lang'));
      sm := IfThen(en, 'Lunar 28/12 (leap)', 'Âm lịch 28/12 nhuận · Giáp Thìn');   {noi18n}
    end;
    it := Default(TItem);
    px := StyledPx(Key, sm, Base, IfThen((Key = 'date') and ((lay = 'board') or (lay = 'menu') or (lay = 'video')) and FProf.Bool('clock'), 150, 200), it);
    txFat := it.Fat;
    txSlant := it.Slant;
    Result := AddText(t, it.Head, it.Bold, Round(px * Z), IfThen(Key = 'date', cInk, cSoft), Al, X, BW, Y, 1, 1, True, it.Face);
    txFat := False;
    txSlant := False;
  end;

  procedure AddImg(const R: TRaster; X, Y: Integer);
  begin
    SetLength(its, Length(its) + 1);
    with its[High(its)] do
    begin
      Kind := 'i';
      Img := R;
      IW := R.W;
    end;
    its[High(its)].X := X;
    its[High(its)].Y := Y;
  end;

  procedure Shift(From, DX, DY: Integer);
  var
    i: Integer;
  begin
    for i := From to High(its) do
    begin
      its[i].X := its[i].X + DX;
      its[i].Y := its[i].Y + DY;
    end;
  end;

  { tỉ lệ phóng logo theo cỡ đã chọn, không vượt chỗ của bố cục (khớp lw / lh trong SaverView.kt) }
  function LogoFit(BoxW, BoxH, CapH: Integer): Double;
  var
    p: Integer;
  begin
    p := FProf.Int('logoSize');
    Result := Min(Min(BoxW * p div 100, 1104) / FLogo.W, Min(BoxH * p div 100, CapH) / FLogo.H);
  end;

  function Brand(Al, X, BW, Y, LogoH, LogoW: Integer): Integer;
  var
    k: Double;
    m: Integer;
  begin
    // co lại: cả bề rộng khối cũng co theo, để chữ xuống dòng như cũ
    m := Round(BW * Z);
    if Al = 1 then
      X := X + (BW - m) div 2
    else if Al = 2 then
      X := X + BW - m;
    BW := m;
    if FLogo.W > 0 then
    begin
      k := LogoFit(LogoW, LogoH, 480) * F * Z;
      logo := RasterScale(FLogo, Max(1, Round(FLogo.W * k)), Max(1, Round(FLogo.H * k)));
      AddImg(logo, X + IfThen(Al = 0, 0, IfThen(Al = 1, (BW - logo.W) div 2, BW - logo.W)), Y);
      Y := Y + logo.H;
    end;
    if FProf.Str('company') <> '' then
      Y := AddBrand('name', True, False, IfThen(Al <> 1, 52, IfThen(lay = 'clock', 48, 76)) * Z, cInk, Al, X, BW, Y + V(22), 2);
    if FProf.Str('slogan') <> '' then
      Y := AddBrand('slogan', False, False, IfThen(Al <> 1, 32, IfThen(lay = 'clock', 30, 38)) * Z, cSoft, Al, X, BW, Y + V(12), 2);
    Result := Y;
  end;

  { chữ của hình (thẻ lật, đồng hồ kim) vẽ thẳng vào ảnh vì còn có nét nằm đè lên chữ }
  procedure ShapeText(const T: string; X, Y, W, H, Sz: Double; Argb: LongWord);
  var
    it: TItem;
    iw, ih, i, j, a: Integer;
    k: Double;
    li: TLazIntfImage;
    m: TRaster;
  begin
    iw := Max(1, Round(W));
    ih := Max(1, Round(H));
    it := Default(TItem);
    StyleOf('clock', it);   // chỉ mặt đồng hồ mới có chữ
    it.Px := Max(1, Round(Sz / F));
    FMask.PixelFormat := pf24bit;
    FMask.SetSize(iw, ih);
    FMask.Canvas.Brush.Color := clBlack;
    FMask.Canvas.FillRect(0, 0, iw, ih);
    FMask.Canvas.Brush.Style := bsClear;
    SetFont(FMask.Canvas, it);
    i := FMask.Canvas.TextWidth(T);
    k := IfThen(it.Slant, 0.8, 0.9);   // chữ nghiêng ngả thêm ra ngoài bề rộng của nó
    if i > iw * k then
      FMask.Canvas.Font.Height := Round(FMask.Canvas.Font.Height * iw * k / i);
    FMask.Canvas.Font.Color := clWhite;
    FMask.Canvas.TextOut((iw - FMask.Canvas.TextWidth(T)) div 2, 0, T);
    li := FMask.CreateIntfImage;
    try
      m := RasterNew(iw, ih);
      // căn theo phần mực của chữ: chữ số nằm giữa ô với mọi phông
      it.X := ih;
      it.Y := -1;
      for j := 0 to ih - 1 do
        for i := 0 to iw - 1 do
        begin
          a := li.Colors[i, j].green shr 8;
          m.Px[j * iw + i] := (Argb and $FFFFFF) or LongWord(a * Integer(Argb shr 24) div 255) shl 24;
          if a > 60 then
          begin
            it.X := Min(it.X, j);
            it.Y := Max(it.Y, j);
          end;
        end;
    finally
      li.Free;
    end;
    if it.Y >= 0 then
      RasterBlend(base, m, Round(X), Round(Y) + (ih - 1 - it.X - it.Y) div 2);
  end;

  procedure DrawShapes(const D: TTvDrawing; X, Y: Double; K: Double);
  var
    q: Integer;
  begin
    for q := 0 to High(D.S) do
      if D.S[q].T = '' then
        RasterPoly(base, D.S[q].P, X, Y, K, D.S[q].Color)
      else
        ShapeText(D.S[q].T, X + D.S[q].P[0][0] * K, Y + D.S[q].P[0][1] * K, (D.S[q].P[0][2] - D.S[q].P[0][0]) * K,
          (D.S[q].P[0][5] - D.S[q].P[0][1]) * K, D.S[q].Size * K, D.S[q].Color);
  end;

  { đồng hồ: số thì là chữ, kiểu khác thì để chỗ rồi vẽ hình sau khi xếp xong. Trả về Y kế tiếp }
  function ClockAt(Al, X, BW, Y, Px, ShapeH: Integer): Integer;
  var
    it: TItem;
    k: Double;
    cap: Integer;
  begin
    // dải trên cùng và dải đáy thấp (khớp clockCap trong SaverView.kt)
    cap := IfThen((lay = 'board') or (lay = 'menu') or (lay = 'video'), 150, 200);
    if not shapeClock then
    begin
      if FProf.Bool('clockSec') then
        Px := Px * IfThen(FProf.Bool('clock24'), 85, 66) div 100;
      it := Default(TItem);
      Px := StyledPx('clock', '00:00' + IfThen(FProf.Bool('clockSec'), ':00', '') + IfThen(FProf.Bool('clock24'), '', ' AM'), Px, cap, it);   {noi18n}
      txFat := it.Fat;
      txSlant := it.Slant;
      Result := AddText(TvClockText(Now, FProf.Bool('clock24'), FProf.Bool('clockSec')), True, False, Round(Px * Z), cClock, Al, X, BW, Y, 1, 1, True, it.Face);
      txFat := False;
      txSlant := False;
      Exit;
    end;
    ShapeH := ShapeH * Min(FProf.Int('clockSize'), cap) div 100;
    k := Min(ShapeH / cd.H, ClockRoom(FProf.Int('clockSize') > 100) / cd.W) * F * Z;
    it := Default(TItem);
    it.Kind := 'd';
    it.IW := Round(cd.W * k);
    it.X := X + IfThen(Al = 0, 0, IfThen(Al = 1, (BW - it.IW) div 2, BW - it.IW));
    it.Y := Y;
    SetLength(its, Length(its) + 1);
    its[High(its)] := it;
    Result := Y + Round(cd.H * k);
  end;

  function ClockBlock(Al, X, BW, Y, Px: Integer): Integer;
  var
    an: Boolean;
  begin
    an := FProf.Str('clockStyle') = 'analog';
    if FProf.Bool('clock') then
      Y := ClockAt(Al, X, BW, Y, Px, IfThen(lay = 'float', IfThen(an, 300, 200), IfThen(lay = 'clock', IfThen(an, 470, 340), IfThen(an, 330, 220))));
    if FProf.Bool('date') then
      Y := AddWhen('date', IfThen(lay = 'clock', 52, 40), Al, X, BW, Y + V(IfThen(shapeClock, 24, 14)));
    if FProf.Bool('lunar') then
      Y := AddWhen('lunar', IfThen(lay = 'clock', 38, 32), Al, X, BW, Y + V(10));
    Result := Y;
  end;

  { ô kéo thả được, theo khung 1920 × 1080 }
  procedure AddCard(const Id: string; const R: TRect);
  begin
    SetLength(FCards, Length(FCards) + 1);
    FCards[High(FCards)].Id := Id;
    FCards[High(FCards)].R := R;
  end;

  { khối mã QR, căn đáy ở Bottom, mép phải ở Right (cách bày góc phải: mép trái ở Left); trả về bề rộng.
    Người dùng đã tự đặt chỗ thì vẽ ở chỗ đó và trả về 0 (khớp placedQr trong SaverView.kt) }
  function QrBlock(Left, Right, Bottom: Integer): Integer;
  var
    m: TQrMatrix;
    n, i, j, side, pad, first, y, lw, lbW, k, x0, y0, sz: Integer;
    lb: string;
    bx: TJSONObject;
  begin
    Result := 0;
    if (FProf.QrText = '') or (lay = 'board') or (lay = 'menu') then
      Exit;
    m := QrEncode(FProf.QrText);
    n := Length(m);
    if n = 0 then
      Exit;
    lb := FProf.Str('qrLabel');
    if (lb = '') and (FProf.Str('qr') = 'wifi') then
      lb := 'Wi-Fi: ' + FProf.Str('ssid');   {noi18n}
    bx := FProf.Box('qr');
    if bx <> nil then
    begin
      k := bx.Integers['s'];
      sz := 28 * k div 100;
      lw := TV_QR * k div 100;
      x0 := Min(bx.Integers['x'], 1920 - lw);
      y0 := Min(bx.Integers['y'], 1080 - lw - IfThen(lb = '', 0, sz * 2));
      pad := Max(1, U(14 * k div 100));
      side := Max(8, U(lw) - 2 * pad);
    end
    else
    begin
      side := U(210);
      pad := Max(2, U(14));
    end;
    lbW := IfThen(panel, 300, 420);
    qrImg := RasterNew(n * 4, n * 4);
    for j := 0 to n * 4 - 1 do
      for i := 0 to n * 4 - 1 do
        if m[j div 4][i div 4] then
          qrImg.Px[j * n * 4 + i] := $FF000000
        else
          qrImg.Px[j * n * 4 + i] := $FFFFFFFF;
    qrImg := RasterScale(qrImg, side, side);
    first := Length(its);
    qrS := side + 2 * pad;
    if bx <> nil then
    begin
      qrW := U(x0);
      qrTop := U(y0);
      AddImg(qrImg, qrW + pad, qrTop + pad);
      i := x0 + lw div 2;
      lbW := Min(420 * k div 100, 2 * Min(i, 1920 - i));
      if lb <> '' then
        AddText(lb, False, True, sz, cInk, 1, U(i - lbW div 2), U(lbW), U(y0 + lw + 16 * k div 100), 2);
      AddCard('qr', Bounds(x0, y0, lw, lw));
      Exit;
    end;
    AddImg(qrImg, pad, pad);
    y := side + 2 * pad;
    lw := side + 2 * pad;
    if lb <> '' then
    begin
      y := AddText(lb, False, True, 28, cInk, 1, 0, U(lbW), y + U(16), IfThen(panel, 3, 2));
      for i := first + 1 to High(its) do
        lw := Max(lw, its[i].IW);
      for i := first + 1 to High(its) do
        its[i].X := its[i].X - (U(lbW) - lw) div 2;
      its[first].X := (lw - side) div 2;
    end;
    Shift(first, IfThen(lay = 'right', Left, Right - lw), Bottom - y);
    qrTop := its[first].Y - pad;
    qrW := its[first].X - pad;
    AddCard('qr', Bounds(Round(qrW / F), Round(qrTop / F), TV_QR, TV_QR));
    Result := lw;
  end;

  { Bottom > 0: đặt ở góc dưới bên trái }
  procedure Weather(MaxSky: Integer; Bottom: Integer = 0);
  var
    first, i, tw, h1: Integer;
    sk: string;
    it: TItem;
  begin
    if not FProf.Bool('weather') or panel then
      Exit;
    first := Length(its);
    // số liệu thật do TV tự lấy – ở đây chỉ minh họa vị trí và cỡ chữ
    h1 := AddText('29°', True, False, 60, cInk, 0, U(106), W, 0, 1);   {noi18n}
    sk := IfThen(FProf.Str('lang') = 'en', 'Partly cloudy', 'Ít mây');   {noi18n}
    if FProf.Str('place') <> '' then
      sk := FProf.Str('place') + ' · ' + sk;   {noi18n}
    h1 := AddText(sk, False, False, 30, cSoft, 0, U(106), MaxSky, h1 + U(6), 3);
    tw := 0;
    for i := first to High(its) do
      tw := Max(tw, its[i].X + its[i].IW);
    it := its[first];
    it.Kind := 'w';
    it.X := 0;
    it.Y := (h1 - U(84)) div 2;
    it.IW := U(84);
    SetLength(its, Length(its) + 1);
    its[High(its)] := it;
    Shift(first, IfThen((lay = 'right') or (Bottom > 0), U(96), W - U(96) - tw), IfThen(Bottom > 0, Bottom - h1, U(64)));
  end;

  { widget: nét vẽ do tdk_tvwidget tính, chỉ co theo khung }
  procedure Widgets;
  var
    o: TTvOp;
    n0, y1, i, sd: Integer;
    m: TQrMatrix;
    img: TRaster;
    yy, mm, dd: Word;
    it: TItem;
    ex: TJSONObject;
  begin
    DecodeDate(Now, yy, mm, dd);
    // số liệu thời tiết, tỷ giá, tỉ số… chỉ để minh họa
    ex := TvSample;
    try
    for o in TvWidgetsBuild(FProf.Json, yy, mm, dd, MinuteOfTheDay(Now), -GetLocalTimeOffset, '29°',   {noi18n}
      IfThen(FProf.Str('place') = '', '', FProf.Str('place') + ' · ') + IfThen(FProf.Str('lang') = 'en', 'Partly cloudy', 'Ít mây'), '', FDropped, ex) do   {noi18n}
      case o.Kind of
        'r', 'v':
          begin
            if (o.Kind = 'r') and (o.T <> '') then
              AddCard(o.T, Bounds(o.X, o.Y, o.W, o.H));
            RasterFill(base, U(o.X), U(o.Y), U(o.X + o.W) - U(o.X), U(o.Y + o.H) - U(o.Y), Max(1, U(o.Size)), o.Color);
          end;
        'i':
          begin
            it := Default(TItem);
            it.Kind := 'w';
            it.X := U(o.X);
            it.Y := U(o.Y);
            it.IW := U(o.W);
            SetLength(its, Length(its) + 1);
            its[High(its)] := it;
          end;
        'q':
          begin
            m := QrEncode(o.T);
            sd := U(o.W);
            if Length(m) > 0 then
            begin
              img := RasterNew(Length(m) * 4, Length(m) * 4);
              for i := 0 to High(img.Px) do
                img.Px[i] := IfThen(m[i div img.W div 4][i mod img.W div 4], $FF000000, $FFFFFFFF);
              AddImg(RasterScale(img, sd, sd), U(o.X), U(o.Y));
            end;
          end;
        't':
          if o.T <> '' then
          begin
            n0 := Length(its);
            y1 := AddText(o.T, o.Font = 'h', o.Font = 'b', o.Size, IfThen(o.Color = $FFFFFFFF, cInk, RgbCol(o.Color)),
              o.Align, U(o.X), U(o.W), 0, o.Lines, 1, False);
            for i := n0 to High(its) do
              its[i].Y := its[i].Y + U(o.Y) + (U(o.H) - y1) div 2;
          end;
      end;
    finally
      ex.Free;
    end;
  end;

  { bảng tin ba cột: dải thương hiệu bên trái, giờ bên phải }
  procedure BoardHead;
  var
    x, y, n0, i, tw, y1: Integer;
    k: Double;
  begin
    x := U(96);
    if FLogo.W > 0 then
    begin
      k := LogoFit(420, 130, 160) * F;
      logo := RasterScale(FLogo, Max(1, Round(FLogo.W * k)), Max(1, Round(FLogo.H * k)));
      AddImg(logo, x, U(64) + (U(160) - logo.H) div 2);
      x := x + logo.W + U(36);
    end;
    n0 := Length(its);
    // cao quá dải thì co đều giờ và ngày (khớp fitClock trong SaverView.kt)
    for i := 0 to 1 do
    begin
      SetLength(its, n0);
      y := 0;
      if FProf.Bool('clock') then
        y := ClockAt(2, U(96), W - 2 * U(96), 0, 96, IfThen(FProf.Str('clockStyle') = 'analog', 118, 108));
      if FProf.Bool('date') then
        y := AddWhen('date', 30, 2, U(96), W - 2 * U(96), y + U(4));
      if (i = 1) or (y <= U(160)) then
        Break;
      Z := U(156) / (y - U(4));
    end;
    Z := 1;
    Shift(n0, 0, U(64) + (U(160) - y) div 2);
    tw := 0;
    for i := n0 to High(its) do
      tw := Max(tw, its[i].IW);
    tw := W - U(96) - tw - U(36) - x;
    n0 := Length(its);
    y1 := 0;
    if FProf.Str('company') <> '' then
      y1 := AddBrand('name', True, False, 50, cInk, 0, x, tw, 0, 1, 145);
    if FProf.Str('slogan') <> '' then
      y1 := AddBrand('slogan', False, False, 30, cSoft, 0, x, tw, y1 + U(6), 1, 145);
    Shift(n0, 0, U(64) + (U(160) - y1) div 2);
  end;

  { nền chuyển màu + họa tiết, vẽ một lần rồi giữ lại }
  procedure Gradient(Pattern: Boolean);
  var
    x, y, c1, c2: Integer;
    t: Double;
    key, st: string;
  begin
    st := IfThen(Pattern, FProf.Str('bgStyle'), 'plain');
    key := Format('%dx%d %s %s %s %s', [W, H, FProf.Str('color1'), FProf.Str('color2'), FProf.Str('accent'), st]);
    if key <> FPatKey then
    begin
      base := RasterNew(W, H);
      c1 := HexRgb(FProf.Str('color1'), 0);
      c2 := HexRgb(FProf.Str('color2'), 0);
      for y := 0 to H - 1 do
        for x := 0 to W - 1 do
        begin
          t := (x * W + y * H) / (Int64(W) * W + Int64(H) * H);
          base.Px[y * W + x] := $FF000000 or
            LongWord(Round((c1 shr 16 and 255) * (1 - t) + (c2 shr 16 and 255) * t)) shl 16 or
            LongWord(Round((c1 shr 8 and 255) * (1 - t) + (c2 shr 8 and 255) * t)) shl 8 or
            LongWord(Round((c1 and 255) * (1 - t) + (c2 and 255) * t));
        end;
      if st <> 'plain' then
        DrawShapes(TvBackDraw(st, acc), 0, 0, W / 19200);
      FPat := base;
      FPatKey := key;
    end;
    base := FPat;
    base.Px := Copy(FPat.Px);
  end;

  procedure NoticeBar(X, Y, BW, BH: Integer);
  begin
    RasterFill(base, X, Y, BW, BH, U(18), $8C0B1220);
    RasterFill(base, X + U(28), Y + (BH - U(48)) div 2, Max(2, U(8)), U(48), Max(1, U(4)), acc);
  end;

  { giờ nhỏ của bố cục lời chúc và video, bắt đầu ở Y = 0; trả về chiều cao }
  function SmallClock(Al, X, BW: Integer): Integer;
  var
    vd: Boolean;
  begin
    vd := lay = 'video';
    Result := 0;
    if FProf.Bool('clock') then
      Result := ClockAt(Al, X, BW, 0, IfThen(vd, 56, 76), IfThen(vd, 74, IfThen(FProf.Str('clockStyle') = 'analog', 150, 100)));
    if FProf.Bool('date') then
      Result := AddWhen('date', 28, Al, X, BW, Result + U(4));
    if FProf.Bool('lunar') and not vd then
      Result := AddWhen('lunar', 24, Al, X, BW, Result + U(4));
  end;

  { lời chúc cỡ lớn giữa màn hình, bắt đầu ở Y = 0; trả về chiều cao }
  function Greet(X, BW: Integer): Integer;
  var
    g, a, b: string;
    sz, w, q, best: Integer;
    k: Double;
    it: TItem;

    function Wd(const T: string): Integer;
    begin
      Result := FBmp.Canvas.TextWidth(T);
    end;

  begin
    Result := 0;
    w := U(IfThen(panel, 1104, 1640));
    X := X + (BW - Round(w * Z)) div 2;
    BW := Round(w * Z);
    if FLogo.W > 0 then
    begin
      k := LogoFit(620, 170, 480) * F * Z;
      logo := RasterScale(FLogo, Max(1, Round(FLogo.W * k)), Max(1, Round(FLogo.H * k)));
      AddImg(logo, X + (BW - logo.W) div 2, 0);
      Result := logo.H;
    end
    else if FProf.Str('company') <> '' then
      Result := AddBrand('name', False, True, 44 * Z, cSoft, 1, X, BW, 0, 2);
    g := Trim(TvGreetFill(FProf.Str('greeting'), Now));
    if g <> '' then
    begin
      if Result > 0 then
        Result := Result + V(36);
      // cỡ lớn nhất mà lời chúc gọn trong một dòng, nhỏ hơn 136 thì hai dòng chia đều
      w := w - 2 * U(48);
      it := Default(TItem);
      it.Head := True;
      sz := 190;
      a := g;
      b := '';
      while True do
      begin
        it.Px := sz;
        SetFont(FBmp.Canvas, it);
        a := g;
        b := '';
        if Wd(g) <= w then
          Break;
        if sz <= 136 then
        begin
          best := MaxInt;
          q := Pos(' ', g);
          while q > 0 do
          begin
            if Max(Wd(Copy(g, 1, q - 1)), Wd(Copy(g, q + 1, MaxInt))) < best then
            begin
              a := Copy(g, 1, q - 1);
              b := Copy(g, q + 1, MaxInt);
              best := Max(Wd(a), Wd(b));
            end;
            q := PosEx(' ', g, q + 1);
          end;
          if best <= w then
            Break;
        end;
        if sz <= 60 then
        begin
          a := g;
          b := '';
          Break;
        end;
        sz := sz - 6;
      end;
      Result := AddText(a, True, False, Round(sz * Z), cInk, 1, X, BW, Result, 5);
      if b <> '' then
        Result := AddText(b, True, False, Round(sz * Z), cInk, 1, X, BW, Result, 2);
    end;
    g := TvGreetFill(FProf.Str('greetSub'), Now);
    if g <> '' then
      Result := AddText(g, False, False, Round(52 * Z), cSoft, 1, X, BW, Result + V(26), 2);
    if FProf.Bool('greetCount') then
      g := TvCountdown(FProf.Str('occasion'), Now, FProf.Str('lang') = 'en')
    else
      g := '';
    if g <> '' then
      Result := AddText(g, True, False, Round(72 * Z), RgbCol(acc and $FFFFFF), 1, X, BW, Result + V(34), 1);
  end;

  { video phủ kín, dưới đáy là một dải: logo, tên hoặc thông báo, giờ }
  procedure VideoStrip;
  var
    x, y, n0, i, tw, y0, h1, yt: Integer;
    k: Double;
  begin
    h1 := U(116);
    y0 := H - U(60) - h1;
    if FProf.YoutubeId <> '' then
    begin
      yt := U(1568);
      RasterFill(base, (W - yt) div 2, 0, yt, yt * 9 div 16, 1, $FF000000);
      n0 := AddText('YouTube', True, False, 72, clWhite, 1, (W - yt) div 2, yt, U(350), 1, 1, False);   {noi18n}
      AddText('youtu.be/' + FProf.YoutubeId, False, False, 34, $C8C8C8, 1, (W - yt) div 2, yt, n0 + U(10), 1, 1, False);   {noi18n}
    end;
    x := U(96);
    if FLogo.W > 0 then
    begin
      k := LogoFit(380, 92, 116) * F;
      logo := RasterScale(FLogo, Max(1, Round(FLogo.W * k)), Max(1, Round(FLogo.H * k)));
      AddImg(logo, x, y0 + (h1 - logo.H) div 2);
      x := x + logo.W + U(36);
    end;
    n0 := Length(its);
    for i := 0 to 1 do
    begin
      SetLength(its, n0);
      y := SmallClock(2, U(96), W - 2 * U(96));
      if (i = 1) or (y <= h1) then
        Break;
      Z := (h1 - U(4)) / (y - U(4));
    end;
    Z := 1;
    Shift(n0, 0, y0 + (h1 - y) div 2);
    tw := 0;
    for i := n0 to High(its) do
      tw := Max(tw, its[i].IW);
    tw := W - U(96) - tw - IfThen(tw > 0, U(36), 0) - x;
    n0 := Length(its);
    if ANotice <> '' then
    begin
      i := x + U(28) + U(8) + U(26);
      y := AddText(ANotice, False, True, 38, clWhite, 0, i, x + tw - U(32) - i, 0, IfThen(FProf.Bool('ticker'), 1, 2), 1.15, False);
      Shift(n0, 0, y0 + (h1 - y) div 2);
      i := Min(h1, Max(y, U(48)) + 2 * U(22));
      NoticeBar(x, y0 + (h1 - i) div 2, tw, i);
      Exit;
    end;
    y := 0;
    if FProf.Str('company') <> '' then
      y := AddBrand('name', True, False, 44, cInk, 0, x, tw, 0, 1, 120);
    if FProf.Str('slogan') <> '' then
      y := AddBrand('slogan', False, False, 28, cSoft, 0, x, tw, y + U(4), 1, 120);
    Shift(n0, 0, y0 + (h1 - y) div 2);
  end;

var
  i, j, x, y, a, edge, c1, first, i2, bot, nLines, nh, barH, qw, ll, rr, mw, room: Integer;
  mask: array of Byte;
  li: TLazIntfImage;
  lerr: string;
  qrTile: TRaster;
  bm: TBitmap;
begin
  F := W / 1920;
  Z := 1;
  txFat := False;
  txSlant := False;
  lay := FProf.Str('layout');
  cInk := HexToColor(FProf.Str('textColor'));
  cSoft := RgbCol(FProf.SoftColor);
  cClock := HexToColor(FProf.Str('clockColor'));
  acc := $FF000000 or HexRgb(FProf.Str('accent'), $3D9BFF);
  shapeClock := FProf.Str('clockStyle') <> 'digital';
  if shapeClock then
    cd := TvClockDraw(FProf.Str('clockStyle'), HourOf(Now), MinuteOf(Now), SecondOf(Now), FProf.Bool('clockSec'), FProf.Bool('clock24'),
      $FF000000 or HexRgb(FProf.Str('clockColor'), $FFFFFF), acc);
  FDropped := '';
  FCards := nil;
  qrS := 0;
  panel := TvWidgetsActive(FProf.Json) and (lay <> 'board') and (lay <> 'menu');
  its := nil;
  FBmp.SetSize(W, H);
  if FLogoRev <> FProf.Rev then
  begin
    FLogoRev := FProf.Rev;
    FLogo.W := 0;
    if FProf.HasLogo then
      if not RasterLoad(FProf.LogoFile, 0, 0, FLogo, lerr) then
        FLogo.W := 0;
    FLogo := RasterLogo(FLogo, FProf.Int('logoRound'), FProf.Int('logoFade'), FProf.Bool('logoPlate'));
  end;

  // nền
  if (FBgKey <> '') and FBgOk and (lay = 'video') and (FBg.W > 0) and (FBg.W <= W) and (FBg.H <= H) then
  begin
    Gradient(False);
    RasterBlend(base, FBg, (W - FBg.W) div 2, (H - FBg.H) div 2);
    // chỉ tối dần ở một phần ba dưới cho dải chữ
    for y := H * 2 div 3 to H - 1 do
    begin
      i := 255 - Round(204 * EnsureRange((3 * y / Max(1, H - 1)) - 2, 0, 1));
      for x := 0 to W - 1 do
      begin
        c1 := base.Px[y * W + x];
        base.Px[y * W + x] := $FF000000 or LongWord((c1 shr 16 and 255) * i div 255) shl 16 or
          LongWord((c1 shr 8 and 255) * i div 255) shl 8 or LongWord((c1 and 255) * i div 255);
      end;
    end;
  end
  else if (FBgKey <> '') and FBgOk and (FBg.W = W) and (FBg.H = H) then
  begin
    base := FBg;
    base.Px := Copy(FBg.Px);
    a := FProf.Int('dim') * 255 div 100;
    edge := Min(225, a + 90);
    for y := 0 to H - 1 do
    begin
      // tối ở hai mép trên dưới, giữa theo mức làm tối
      i := 255 - Round(a + (edge - a) * Abs(2 * y / Max(1, H - 1) - 1));
      for x := 0 to W - 1 do
      begin
        c1 := base.Px[y * W + x];
        base.Px[y * W + x] := $FF000000 or LongWord((c1 shr 16 and 255) * i div 255) shl 16 or
          LongWord((c1 shr 8 and 255) * i div 255) shl 8 or LongWord((c1 and 255) * i div 255);
      end;
    end;
  end
  else
  begin
    Gradient(True);
    if (FBgKey <> '') and not FBgOk then
      AddText(IfThen(FBgErr = '', Copy(FBgKey, 1, Pos('|', FBgKey) - 1), FBgErr), False, False, 26, cSoft, 1, 0, W, U(10), 2);
  end;

  if FProf.Str('effect') <> 'none' then
    DrawShapes(TvEffectDraw(FProf.Str('effect')), 0, 0, W / 19200);

  // bố cục; LL, RR: mép trái, phải của phần không có widget
  ll := U(96);
  rr := W - U(IfThen(panel, 96 + TV_COL + 64, 96));
  if lay = 'right' then
  begin
    ll := W - rr;
    rr := W - U(96);
  end;
  mw := U(IfThen(panel, 1104, 1240));
  if TvWidgetsActive(FProf.Json) then
    Widgets;
  if lay = 'video' then
    VideoStrip
  else if lay = 'float' then
  begin
    first := Length(its);
    i := Brand(1, U(96), W - 2 * U(96), 0, 170, 620);
    y := ClockBlock(1, U(96), W - 2 * U(96), i + U(30), 150);
    Shift(first, 0, (U(64) + H - U(60) - y) div 2);
  end
  else
  begin
    bot := H - U(60);
    if ANotice <> '' then
    begin
      first := Length(its);
      i := ll + U(28) + U(8) + U(26);
      nh := AddText(ANotice, False, True, 38, clWhite, 0, i, rr - U(32) - i, 0, IfThen(FProf.Bool('ticker'), 1, 2), 1.15, False);
      nLines := Length(its) - first;
      if nLines = 0 then
        nh := 0;
      barH := Max(nh, U(48)) + 2 * U(22);
      Shift(first, 0, bot - barH + (barH - nh) div 2);
      NoticeBar(ll, bot - barH, rr - ll, barH);
      bot := bot - barH - U(40);
    end;
    qw := QrBlock(ll, rr, bot);
    if (lay = 'board') or (lay = 'menu') then
      BoardHead
    else if lay = 'greet' then
    begin
      Weather(U(370));
      first := Length(its);
      y := SmallClock(0, U(96), rr - U(96) - qw);
      Shift(first, 0, bot - y);
      // phần giữa chừa lại khối đáy: giờ, mã QR, thông báo
      y := bot - Max(y, IfThen(qw > 0, bot - qrTop, 0));
      if (y < bot) or (ANotice <> '') then
        room := y - U(24) - U(64)
      else
        room := H - U(64) - U(60);
      first := Length(its);
      for i := 0 to 1 do
      begin
        SetLength(its, first);
        y := Greet(U(96), rr - U(96));
        if (i = 1) or (y <= room) then
          Break;
        Z := Max(0.3, room / y);
      end;
      Z := 1;
      Shift(first, 0, U(64) + (room - y) div 2);
    end
    else if (lay = 'center') or (lay = 'clock') then
    begin
      Weather(U(370), IfThen(lay = 'clock', bot, 0));
      first := Length(its);
      // vùng trong lề, trừ dải thông báo; cao quá thì co cả khối
      room := H - U(64) - U(60);
      if ANotice <> '' then
        room := room - barH - U(36);
      for i := 0 to 1 do
      begin
        SetLength(its, first);
        if lay = 'clock' then
        begin
          mw := U(IfThen(panel, 1104, 1640));
          y := ClockBlock(1, U(96) + (rr - U(96) - mw) div 2, mw, 0, IfThen(not panel, 320, IfThen(FProf.Bool('clock24'), 240, 200)));
          y := Brand(1, U(96) + (rr - U(96) - mw) div 2, mw, y + V(56), 130, 480);
        end
        else
        begin
          y := Brand(1, U(96) + (rr - U(96) - mw) div 2, mw, 0, 240, 680);
          y := ClockBlock(1, U(96) + (rr - U(96) - mw) div 2, mw, y + V(48), 170);
        end;
        if (i = 1) or (y <= room) then
          Break;
        Z := Max(0.3, room / y);
      end;
      Z := 1;
      Shift(first, 0, U(64) + (room - y) div 2);
    end
    else
    begin
      Weather(W);
      first := Length(its);
      y := ClockBlock(IfThen(lay = 'right', 2, 0), ll + IfThen(lay = 'right', qw, 0), rr - ll - qw, 0, 170);
      Shift(first, 0, bot - y);
      // phần cao nhất ở đáy: khối giờ hoặc mã QR
      room := bot - Max(y, IfThen(qw > 0, bot - qrTop, 0)) - U(30) - U(64);
      first := Length(its);
      for i := 0 to 1 do
      begin
        SetLength(its, first);
        i2 := U(IfThen(panel, 1104, 1150));
        y := Brand(IfThen(lay = 'right', 2, 0), IfThen(lay = 'right', rr - i2, ll), i2, U(64), 170, 620) - U(64);
        if (i = 1) or (y <= room) then
          Break;
        Z := Max(0.3, room / y);
      end;
      Z := 1;
    end;
    if qrS > 0 then
      RasterFill(base, qrW, qrTop, qrS, qrS, qrS * 16 div TV_QR, $FFFFFFFF);
  end;
  for i := 0 to High(its) do
    if its[i].Kind = 'i' then
      RasterBlend(base, its[i].Img, its[i].X, its[i].Y)
    else if its[i].Kind = 'd' then
      DrawShapes(cd, its[i].X, its[i].Y, its[i].IW / cd.W);

  // mã QR tự đặt chỗ nằm trên cùng như trên TV: giữ lại hình, vẽ lại sau khi có chữ của widget
  qrTile.W := 0;
  if (qrS > 0) and FProf.HasBox('qr') then
  begin
    qrTile := RasterNew(Min(qrS, W - qrW), Min(qrS, H - qrTop));
    for y := 0 to qrTile.H - 1 do
      Move(base.Px[(qrTop + y) * W + qrW], qrTile.Px[y * qrTile.W], qrTile.W * SizeOf(LongWord));
  end;

  // bóng chữ: vẽ chữ trắng lên nền đen, làm nhòe rồi tối nền theo đó
  FMask.PixelFormat := pf24bit;
  FMask.SetSize(W, H);
  FMask.Canvas.Brush.Color := clBlack;
  FMask.Canvas.FillRect(0, 0, W, H);
  FMask.Canvas.Brush.Style := bsClear;
  FMask.Canvas.Font.Color := clWhite;
  for i := 0 to High(its) do
    if (its[i].Kind = 't') and its[i].Shade then
    begin
      SetFont(FMask.Canvas, its[i]);
      TextAt(FMask.Canvas, its[i], Max(1, U(2)));
    end;
  mask := nil;
  SetLength(mask, W * H);
  li := FMask.CreateIntfImage;
  try
    for y := 0 to H - 1 do
      for x := 0 to W - 1 do
        mask[y * W + x] := li.Colors[x, y].green shr 8;
  finally
    li.Free;
  end;
  BlurMask(mask, W, H, Max(1, U(5)));
  for j := 0 to W * H - 1 do
    if mask[j] > 0 then
    begin
      i := 255 - mask[j] * 153 div 255;
      c1 := base.Px[j];
      base.Px[j] := $FF000000 or LongWord((c1 shr 16 and 255) * i div 255) shl 16 or
        LongWord((c1 shr 8 and 255) * i div 255) shl 8 or LongWord((c1 and 255) * i div 255);
    end;

  RasterToBmp(base, FBmp);
  FBmp.Canvas.Brush.Style := bsClear;
  for i := 0 to High(its) do
    if its[i].Kind = 't' then
    begin
      SetFont(FBmp.Canvas, its[i]);
      FBmp.Canvas.Font.Color := its[i].Col;
      TextAt(FBmp.Canvas, its[i], 0);
    end
    else if its[i].Kind = 'w' then
      DrawIcon(FBmp.Canvas, 'cloud-sun', 'W', its[i].X, its[i].Y, its[i].IW);
  if qrTile.W > 0 then
  begin
    bm := TBitmap.Create;
    try
      RasterToBmp(qrTile, bm);
      FBmp.Canvas.Draw(qrW, qrTop, bm);
    finally
      bm.Free;
    end;
  end;
end;

function TTvPreview.Shot(V: TTvProfile; W, H: Integer; From: TTvPreview): TBitmap;
const
  K = 2;                       // vẽ gấp đôi rồi thu lại cho nét
var
  r: TRaster;
  li: TLazIntfImage;
  x, y: Integer;
  c: TFPColor;
begin
  FTick.Enabled := False;
  FProf := V;
  FBgKey := '';
  if (Length(V.BackFiles) > 0) and From.FBgOk and (From.FBgKey <> '') and (From.FBg.W > 0) then
  begin
    FBg := RasterCover(From.FBg, W * K, H * K);
    FBgKey := From.FBgKey;
    FBgOk := True;
  end;
  try
    Build(W * K, H * K, '');
  finally
    FProf := nil;
  end;
  r := RasterNew(W * K, H * K);
  li := FBmp.CreateIntfImage;
  try
    for y := 0 to r.H - 1 do
      for x := 0 to r.W - 1 do
      begin
        c := li.Colors[x, y];
        r.Px[y * r.W + x] := $FF000000 or LongWord(c.Red shr 8) shl 16 or LongWord(c.Green shr 8) shl 8 or LongWord(c.Blue shr 8);
      end;
  finally
    li.Free;
  end;
  r := RasterScale(r, W, H);
  Result := TBitmap.Create;
  RasterToBmp(r, Result);
end;

procedure TTvPreview.Paint;
var
  r, b: TRect;
begin
  r := ScreenRect;
  Canvas.Brush.Color := ClrBg;
  Canvas.FillRect(ClientRect);
  b := r;
  InflateRect(b, S(8), S(8));
  Canvas.Brush.Color := ClrNavy;
  Canvas.Pen.Color := ClrNavy;
  Canvas.RoundRect(b.Left, b.Top, b.Right, b.Bottom, S(14), S(14));
  if (FBmp.Width = r.Width) and (FBmp.Height = r.Height) then
    Canvas.Draw(r.Left, r.Top, FBmp)
  else if FBmp.Width > 0 then
    Canvas.StretchDraw(r, FBmp);
  if FDrag >= 2 then
  begin
    b := ToView(FGhost);
    r := ToView(FStartR);
    OffsetRect(r, -ScreenRect.Left, -ScreenRect.Top);
    Canvas.CopyRect(b, FBmp.Canvas, r);
    r := ScreenRect;
    Canvas.Pen.Color := ClrWarn;
    Canvas.Pen.Width := Max(1, S(1));
    if FLineX >= 0 then
      Canvas.Line(ToView(Rect(FLineX, 0, FLineX, 0)).Left, r.Top, ToView(Rect(FLineX, 0, FLineX, 0)).Left, r.Bottom);
    if FLineY >= 0 then
      Canvas.Line(r.Left, ToView(Rect(0, FLineY, 0, FLineY)).Top, r.Right, ToView(Rect(0, FLineY, 0, FLineY)).Top);
  end
  else if (FHot >= 0) and (FHot <= High(FCards)) then
    b := ToView(FCards[FHot].R)
  else
    Exit;
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := clWhite;
  Canvas.Pen.Width := S(1);
  Canvas.Rectangle(b.Left - S(1), b.Top - S(1), b.Right + S(1), b.Bottom + S(1));
  Canvas.Pen.Color := ClrBlue;
  Canvas.Pen.Width := S(2);
  Canvas.Rectangle(b);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := clWhite;
  Canvas.Rectangle(b.Right - S(6), b.Bottom - S(6), b.Right + S(5), b.Bottom + S(5));
  Canvas.Pen.Width := 1;
end;

function TTvPreview.ToView(const R: TRect): TRect;
var
  q: TRect;
begin
  q := ScreenRect;
  Result := Rect(q.Left + R.Left * q.Width div 1920, q.Top + R.Top * q.Width div 1920, q.Left + R.Right * q.Width div 1920, q.Top + R.Bottom * q.Width div 1920);
end;

function TTvPreview.OnGrip(I, X, Y: Integer): Boolean;
var
  r: TRect;
begin
  r := ToView(FCards[I].R);
  Result := (Abs(X - r.Right) <= S(9)) and (Abs(Y - r.Bottom) <= S(9));
end;

function TTvPreview.CardAt(X, Y: Integer): Integer;
begin
  // nút kéo góc thò ra ngoài thẻ một chút
  for Result := High(FCards) downto 0 do
    if PtInRect(ToView(FCards[Result].R), Point(X, Y)) or OnGrip(Result, X, Y) then
      Exit;
  Result := -1;
end;

{ hít vào lề, giữa màn hình và mép widget khác. Size = 0: V là mép đang kéo khi đổi cỡ. Line: chỗ vẽ đường gióng, -1 = không hít }
procedure TTvPreview.Snap(var V: Integer; Size, Span: Integer; Vert: Boolean; out Line: Integer);
var
  best, src, i, a, b: Integer;

  { AEdge: vị trí đường gióng khi góc / mép đặt ở At }
  procedure Near(At, AEdge: Integer);
  begin
    if (At < 0) or (At + Size > Span) then
      Exit;
    if Abs(At - src) < Abs(best - src) then
    begin
      best := At;
      Line := AEdge;
    end;
  end;

begin
  src := V;
  Line := -1;
  best := V + 13;
  a := IfThen(Vert, 64, 96);
  b := Span - IfThen(Vert, 60, 96);
  Near(b - Size, b);
  if Size > 0 then
    Near(a, a);
  Near((Span - Size) div 2, Span div 2);
  for i := 0 to High(FCards) do
    if i <> FHot then
    begin
      a := IfThen(Vert, FCards[i].R.Top, FCards[i].R.Left);
      b := IfThen(Vert, FCards[i].R.Bottom, FCards[i].R.Right);
      Near(b - Size, b);
      Near(a - 24 - Size, a - 24);
      if Size > 0 then
      begin
        Near(a, a);
        Near(b + 24, b + 24);
      end;
    end;
  if Line >= 0 then
    V := best;
  V := EnsureRange(V, 0, Max(0, Span - Size));
end;

{ bề rộng của ô ở cỡ 100 % }
function CardW(const Id: string): Integer;
begin
  Result := IfThen(Id = 'qr', TV_QR, TV_COL);
end;

procedure TTvPreview.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or (ssDouble in Shift) then
    Exit;
  FHot := CardAt(X, Y);
  if FHot < 0 then
    Exit;
  FFrom := Point(X, Y);
  FStartR := FCards[FHot].R;
  FGhost := FStartR;
  FLineX := -1;
  FLineY := -1;
  FDrag := IfThen(OnGrip(FHot, X, Y), 3, 1);
  Invalidate;
end;

procedure TTvPreview.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  h, dx, dy, px, py, w, wy: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if FDrag = 0 then
  begin
    h := CardAt(X, Y);
    if h <> FHot then
    begin
      FHot := h;
      Invalidate;
    end;
    if h < 0 then
      Cursor := crDefault
    else if OnGrip(h, X, Y) then
      Cursor := crSizeNWSE
    else
      Cursor := crSizeAll;
    Exit;
  end;
  if (FDrag = 1) and (Max(Abs(X - FFrom.X), Abs(Y - FFrom.Y)) < S(4)) then
    Exit;
  if FDrag = 1 then
    FDrag := 2;
  dx := (X - FFrom.X) * 1920 div ScreenRect.Width;
  dy := (Y - FFrom.Y) * 1920 div ScreenRect.Width;
  if FDrag = 2 then
  begin
    px := FStartR.Left + dx;
    py := FStartR.Top + dy;
    Snap(px, FStartR.Width, 1920, False, FLineX);
    Snap(py, FStartR.Height, 1080, True, FLineY);
    FGhost := Bounds(px, py, FStartR.Width, FStartR.Height);
  end
  else
  begin
    // giữ tỉ lệ, không ra khỏi màn hình
    w := FStartR.Width + Max(dx, dy * FStartR.Width div Max(1, FStartR.Height));
    // hít mép phải trước, không có thì mép dưới
    px := FStartR.Left + w;
    py := FStartR.Top + w * FStartR.Height div Max(1, FStartR.Width);
    Snap(px, 0, 1920, False, FLineX);
    wy := py;
    Snap(py, 0, 1080, True, FLineY);
    if FLineX >= 0 then
    begin
      w := px - FStartR.Left;
      FLineY := -1;
    end
    else if FLineY >= 0 then
      w := w + (py - wy) * FStartR.Width div Max(1, FStartR.Height);
    w := Min(w, Min(1920 - FStartR.Left, (1080 - FStartR.Top) * FStartR.Width div Max(1, FStartR.Height)));
    w := EnsureRange(w, CardW(FCards[FHot].Id) * 40 div 100, CardW(FCards[FHot].Id) * 250 div 100);
    FGhost := Bounds(FStartR.Left, FStartR.Top, w, w * FStartR.Height div Max(1, FStartR.Width));
  end;
  Invalidate;
end;

procedure TTvPreview.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  moved: Boolean;
  id: string;
begin
  inherited MouseUp(Button, Shift, X, Y);
  moved := (FDrag >= 2) and (FGhost <> FStartR);
  FDrag := 0;
  Invalidate;
  if not moved or (FHot < 0) or (FHot > High(FCards)) then
    Exit;
  id := FCards[FHot].Id;
  FHot := -1;
  FProf.SetBox(id, FGhost.Left, FGhost.Top, (FGhost.Width * 100 + CardW(id) div 2) div CardW(id));
  Tick(nil);
  if Assigned(FOnBoxes) then
    FOnBoxes(Self);
end;

procedure TTvPreview.MouseLeave;
begin
  inherited MouseLeave;
  if (FDrag = 0) and (FHot >= 0) then
  begin
    FHot := -1;
    Invalidate;
  end;
end;

procedure TTvPreview.DblClick;
begin
  inherited DblClick;
  FDrag := 0;
  if (FHot < 0) or (FHot > High(FCards)) or not FProf.HasBox(FCards[FHot].Id) then
    Exit;
  FProf.DelBox(FCards[FHot].Id);
  FHot := -1;
  Tick(nil);
  if Assigned(FOnBoxes) then
    FOnBoxes(Self);
end;

{ ───────── TSecHead ───────── }

constructor TSecHead.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := True;
  Cursor := crHandPoint;
end;

procedure TSecHead.Paint;
var
  c: TCanvas;
  y: Integer;
  t: string;
begin
  c := Canvas;
  c.Font := Font;
  c.Font.Size := FS(9);
  c.Brush.Style := bsSolid;
  c.Brush.Color := IfThen(FHot or Focused, ClrSoft, clWhite);
  c.FillRect(ClientRect);
  c.Pen.Color := ClrLine;
  c.Line(0, 0, Width, 0);
  if Focused then
  begin
    c.Pen.Color := ClrPrimary;
    c.Brush.Style := bsClear;
    c.Rectangle(ClientRect);
  end;
  y := (Height - S(16)) div 2;
  if On_ then
    DrawIcon(c, IfThen(Closed, 'chevron-right', 'chevron-down'), 'D', S(2), y, S(16))
  else
    DrawIcon(c, 'plus', 'M', S(2), y, S(16));
  c.Brush.Style := bsClear;
  c.Font.Style := [];
  if On_ then
    c.Font.Style := [fsBold];
  c.Font.Color := IfThen(On_, ClrInk, DimText);
  c.TextOut(S(24), (Height - c.TextHeight('Ậg')) div 2, Caption);   {noi18n}
  if not On_ then
  begin
    t := IfThen(FHot or Focused, _('Bấm để bật'), _('Chưa bật'));
    c.TextOut(Width - S(6) - c.TextWidth(t), (Height - c.TextHeight('Ậg')) div 2, t);   {noi18n}
  end;
end;

procedure TSecHead.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  Invalidate;
end;

procedure TSecHead.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  Invalidate;
end;

procedure TSecHead.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) or (Key = VK_SPACE) then
  begin
    Key := 0;
    Click;
  end;
  inherited KeyDown(Key, Shift);
end;

procedure TSecHead.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TSecHead.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ ───────── TThumbGrid ───────── }

constructor TThumbGrid.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := True;
  FCols := 2;
  FIndex := -1;
  FHot := -1;
  FPlay := -1;
end;

destructor TThumbGrid.Destroy;
var
  i: Integer;
begin
  for i := 0 to High(FItems) do
    FItems[i].Bmp.Free;
  inherited Destroy;
end;

procedure TThumbGrid.Add(const ACap: string; const ATip: string);
begin
  SetLength(FItems, Length(FItems) + 1);
  FItems[High(FItems)].Cap := ACap;
  FItems[High(FItems)].Tip := ATip;
  FItems[High(FItems)].Old := True;
end;

function TThumbGrid.CellW: Integer;
begin
  Result := (Width + S(8)) div FCols;
end;

function TThumbGrid.ThumbW: Integer;
begin
  Result := Max(16, CellW - S(8) - 2 * S(3));
end;

function TThumbGrid.ThumbH: Integer;
begin
  Result := ThumbW * 9 div 16;
end;

function TThumbGrid.CellH: Integer;
begin
  Result := ThumbH + 2 * S(3) + S(24);
end;

function TThumbGrid.NeedHeight: Integer;
begin
  Result := ((Length(FItems) + FCols - 1) div FCols) * CellH;
end;

procedure TThumbGrid.Outdate;
var
  i: Integer;
begin
  for i := 0 to High(FItems) do
    FItems[i].Old := True;
end;

function TThumbGrid.NextOld: Integer;
var
  i: Integer;
begin
  for i := 0 to High(FItems) do
    if FItems[i].Old then
      Exit(i);
  Result := -1;
end;

procedure TThumbGrid.SetBmp(I: Integer; B: TBitmap);
begin
  FItems[I].Bmp.Free;
  FItems[I].Bmp := B;
  FItems[I].Old := False;
  Invalidate;
end;

function TThumbGrid.At(X, Y: Integer): Integer;
begin
  Result := -1;
  if (X < 0) or (Y < 0) or (X div CellW >= FCols) or (X mod CellW >= CellW - S(8)) then
    Exit;
  Result := (Y div CellH) * FCols + X div CellW;
  if Result > High(FItems) then
    Result := -1;
end;

procedure TThumbGrid.SetIndex(V: Integer);
begin
  if V = FIndex then
    Exit;
  FIndex := V;
  Invalidate;
end;

{ người dùng chọn; chọn lại mục đang chọn thì không làm gì }
procedure TThumbGrid.Pick(I: Integer);
begin
  if (I < 0) or (I > High(FItems)) or (I = FIndex) then
    Exit;
  Index := I;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TThumbGrid.Paint;
var
  i, x, y, w, h: Integer;
  c: TCanvas;
  t: string;
begin
  c := Canvas;
  c.Font := Font;
  c.Font.Size := FS(9);
  c.Brush.Style := bsSolid;
  c.Brush.Color := clWhite;
  c.FillRect(ClientRect);
  w := ThumbW;
  h := ThumbH;
  for i := 0 to High(FItems) do
  begin
    x := (i mod FCols) * CellW;
    y := (i div FCols) * CellH;
    if (i = FIndex) or (i = FHot) then
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := IfThen(i = FIndex, ClrPrimary, ClrLine);
      c.Pen.Color := c.Brush.Color;
      c.RoundRect(x, y, x + w + 2 * S(3), y + h + 2 * S(3), S(6), S(6));
    end;
    if (i = FIndex) and Focused then
    begin
      c.Pen.Color := clWhite;
      c.Brush.Style := bsClear;
      c.Rectangle(x + S(2), y + S(2), x + w + 2 * S(3) - S(2), y + h + 2 * S(3) - S(2));
    end;
    if FItems[i].Bmp <> nil then
      c.StretchDraw(Bounds(x + S(3), y + S(3), w, h), FItems[i].Bmp)
    else
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := ClrSoft;
      c.FillRect(Bounds(x + S(3), y + S(3), w, h));
    end;
    if i = FPlay then
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := ClrNavy;
      c.Pen.Color := clWhite;
      c.Ellipse(x + S(3) + w div 2 - S(14), y + S(3) + h div 2 - S(14), x + S(3) + w div 2 + S(14), y + S(3) + h div 2 + S(14));
      DrawIcon(c, 'play', 'W', x + S(3) + w div 2 - S(7), y + S(3) + h div 2 - S(8), S(16));
    end;
    c.Brush.Style := bsClear;
    c.Font.Color := IfThen(i = FIndex, ClrPrimary, ClrText);
    c.Font.Style := [];
    if i = FIndex then
      c.Font.Style := [fsBold];
    t := FItems[i].Cap;
    if c.TextWidth(t) > w then
    begin
      while (t <> '') and (c.TextWidth(t + '…') > w) do   {noi18n}
        t := UTF8Copy(t, 1, UTF8Length(t) - 1);
      t := TrimRight(t) + '…';   {noi18n}
    end;
    c.TextOut(x + S(3), y + h + 2 * S(3) + S(1), t);
  end;
end;

procedure TThumbGrid.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  k := At(X, Y);
  if k = FHot then
    Exit;
  FHot := k;
  ShowHint := False;
  if k >= 0 then
  begin
    Application.CancelHint;
    Hint := IfThen(FItems[k].Tip <> '', FItems[k].Tip, FItems[k].Cap);
    ShowHint := True;
  end;
  Cursor := IfThen(k >= 0, crHandPoint, crDefault);
  Invalidate;
end;

procedure TThumbGrid.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TThumbGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbLeft then
    Pick(At(X, Y));
end;

procedure TThumbGrid.KeyDown(var Key: Word; Shift: TShiftState);
var
  k: Integer;
begin
  k := Max(0, FIndex);
  case Key of
    VK_LEFT: Dec(k);
    VK_RIGHT: Inc(k);
    VK_UP: Dec(k, FCols);
    VK_DOWN: Inc(k, FCols);
  else
    inherited KeyDown(Key, Shift);
    Exit;
  end;
  Key := 0;
  Pick(k);
end;

procedure TThumbGrid.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TThumbGrid.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ ───────── TSideTabs ───────── }

constructor TSideTabs.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := True;
  FHot := -1;
  FMark := -1;
end;

function TSideTabs.Add(const ACap, AIcon: string): Integer;
begin
  Insert(ACap, FCaps, Length(FCaps));
  Insert(AIcon, FIcons, Length(FIcons));
  Result := High(FCaps);
end;

function TSideTabs.ItemH: Integer;
begin
  Result := Max(S(12), Min(S(60), (ClientHeight - S(8)) div Max(1, Length(FCaps))));
end;

function TSideTabs.NeedWidth(H: Integer): Integer;
begin
  Result := IfThen((H - S(8)) div Max(1, Length(FCaps)) >= S(42), S(100), S(46));
end;

function TSideTabs.TabAt(Y: Integer): Integer;
begin
  Result := -1;
  if Y >= S(4) then
    Result := (Y - S(4)) div ItemH;
  if Result > High(FCaps) then
    Result := -1;
end;

procedure TSideTabs.SetIndex(V: Integer);
begin
  V := EnsureRange(V, 0, High(FCaps));
  if V = FIndex then
    Exit;
  FIndex := V;
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TSideTabs.SetMark(V: Integer);
begin
  if V = FMark then
    Exit;
  FMark := V;
  Invalidate;
end;

procedure TSideTabs.Paint;
var
  i, y, h, ip, x, th: Integer;
  c: TCanvas;
  lab: Boolean;
begin
  c := Canvas;
  c.Font := Font;
  c.Brush.Style := bsSolid;
  c.Brush.Color := ClrSoft;
  c.FillRect(ClientRect);
  c.Pen.Color := ClrLine;
  c.Line(Width - 1, 0, Width - 1, Height);
  h := ItemH;
  lab := Width >= S(80);
  c.Font.Size := FS(8);
  th := c.TextHeight('Ậg');   {noi18n}
  for i := 0 to High(FCaps) do
  begin
    y := S(4) + i * h;
    if (i = FIndex) or (i = FHot) then
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := IfThen(i = FIndex, clWhite, ClrLine);
      c.Pen.Color := IfThen((i = FIndex) and Focused, ClrPrimary, ClrLine);
      c.RoundRect(S(4), y + S(1), Width - S(4), y + h - S(1), S(8), S(8));
    end;
    if i = FIndex then
    begin
      c.Brush.Color := ClrPrimary;
      c.FillRect(0, y + h div 4, S(3), y + h - h div 4);
    end;
    ip := Min(S(20), h - S(2));
    x := IfThen(lab, (h - ip - S(3) - th) div 2, (h - ip) div 2);
    DrawIcon(c, FIcons[i], IfThen(i = FIndex, 'B', 'D')[1], (Width - ip) div 2, y + x, ip);
    if i = FMark then
    begin
      c.Brush.Style := bsSolid;
      c.Brush.Color := ClrWarn;
      c.Pen.Color := ClrWarn;
      c.Ellipse((Width + ip) div 2, y + x - S(1), (Width + ip) div 2 + S(8), y + x + S(7));
    end;
    if lab then
    begin
      c.Brush.Style := bsClear;
      c.Font.Color := IfThen(i = FIndex, ClrPrimary, ClrText);
      c.Font.Style := [];
      if i = FIndex then
        c.Font.Style := [fsBold];
      c.TextOut((Width - c.TextWidth(FCaps[i])) div 2, y + x + ip + S(3), FCaps[i]);
    end;
  end;
end;

procedure TSideTabs.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  k := TabAt(Y);
  if k = FHot then
    Exit;
  FHot := k;
  if (k >= 0) and (Width < S(80)) then
  begin
    Hint := FCaps[k];
    ShowHint := True;
    Application.CancelHint;
  end
  else
    ShowHint := False;
  Cursor := IfThen(k >= 0, crHandPoint, crDefault);
  Invalidate;
end;

procedure TSideTabs.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TSideTabs.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and (TabAt(Y) >= 0) then
  begin
    if CanFocus then
      SetFocus;
    Index := TabAt(Y);
  end;
end;

procedure TSideTabs.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_UP) or (Key = VK_DOWN) then
  begin
    Index := FIndex + IfThen(Key = VK_UP, -1, 1);
    Key := 0;
  end;
  inherited KeyDown(Key, Shift);
end;

procedure TSideTabs.Resize;
begin
  inherited Resize;
  Invalidate;
end;

procedure TSideTabs.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TSideTabs.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ ───────── TTvView: dựng ───────── }

constructor TTvView.Create(AOwner: TComponent; AMode: TMode);
var
  pk: TTvPark;
begin
  inherited Create(AOwner, AMode);
  pk := TTvPark(SvcTake(PARK_TV));   // dựng lại giao diện: nhận lại hồ sơ đang soạn
  if (pk <> nil) and (pk.Prof <> nil) then
  begin
    P := pk.Prof;
    pk.Prof := nil;
  end
  else
    P := TTvProfile.Create(IncludeTrailingPathDelimiter(DataDir) + 'tv');
  Link := TTvLink.Create;
  FAdd := TStringList.Create;
  AddBtn(_('Tạo mới'), 'file-plus', bkLight, @NewClick);
  AddBtn(_('Mở hồ sơ'), 'folder-open', bkLight, @OpenClick);
  AddBtn(_('Lưu hồ sơ'), 'save', bkPrimary, @SaveClick);
  AddGap;
  AddBtn(_('Cài app lên TV'), 'tv', bkLight, @InstallClick);
  AddBtn(_('Cập nhật app TV'), 'cloud-download', bkLight, @UpdateClick);
  AddGap;
  AddBtn(_('Sự kiện'), 'sparkles', bkLight, @LiveClick);
  AddBtn(_('Gia đình'), 'users', bkLight, @FamilyClick);

  Tabs := TSideTabs.Create(Self);
  Tabs.Parent := Work;
  Tabs.Align := alLeft;
  PL := TScrollBox.Create(Self);
  PL.Parent := Work;
  PL.Align := alLeft;
  PL.Left := S(200);           // sau dãy thẻ
  PL.BorderStyle := bsNone;
  PL.Color := clWhite;
  PL.HorzScrollBar.Visible := False;
  PL.VertScrollBar.Tracking := True;
  PR := TPanel.Create(Self);
  PR.Parent := Work;
  PR.Align := alClient;
  PR.BevelOuter := bvNone;
  PR.Color := ClrBg;
  BuildLeft;
  BuildRight;
  Tabs.OnChange := @TabChange;
  Work.OnResize := @Relayout;
  LoadUi;
  FProgTimer := TTimer.Create(Self);
  FProgTimer.Interval := 200;
  FProgTimer.OnTimer := @ProgTick;
  FShot := TTvPreview.Create(nil, nil);
  FShot.FTick.Enabled := False;
  FThumbTimer := TTimer.Create(Self);
  FThumbTimer.Interval := 30;
  FThumbTimer.OnTimer := @ThumbTick;
  if pk <> nil then
  try
    FFile := pk.FileName;
    FTvInfo := pk.TvInfo;
    FOldApp := pk.OldApp;
    if (pk.Tab >= 0) and (pk.Tab <> Tabs.Index) then
      Tabs.Index := pk.Tab;
    Relayout(nil);
    PL.VertScrollBar.Position := pk.Scroll;
  finally
    pk.Free;
  end;
end;

destructor TTvView.Destroy;
var
  pk: TTvPark;
begin
  if FProgTimer <> nil then
    FProgTimer.Enabled := False;
  if FPing <> nil then
  begin
    // không chờ: lần hỏi TV đang dở có thể mất vài giây (TV tắt) – luồng tự giải phóng khi xong, không đụng tới cửa sổ
    FPing.FreeOnTerminate := True;
    FPing.Terminate;
    FPing := nil;
  end;
  if FThumbTimer <> nil then
    FThumbTimer.Enabled := False;
  FreeAndNil(FShot);
  if Link <> nil then
    Link.Cancel;
  CancelJob;
  FreeAndNil(Preview);         // luồng đọc ảnh nền xong trước khi bỏ hồ sơ
  FAdd.Free;
  Link.Free;
  if SvcRebuilding and (P <> nil) then
  begin
    // dựng lại giao diện: hồ sơ đang soạn (và thay đổi chưa lưu) sang chế độ mới
    pk := TTvPark.Create;
    pk.Prof := P;
    P := nil;
    pk.FileName := FFile;
    pk.TvInfo := FTvInfo;
    pk.OldApp := FOldApp;
    pk.Tab := -1;
    if Tabs <> nil then
      pk.Tab := Tabs.Index;
    if PL <> nil then
      pk.Scroll := PL.VertScrollBar.Position;
    SvcPark(PARK_TV, pk);
  end;
  P.Free;
  inherited Destroy;
end;

function TTvView.Row(K: TRowKind; H: Integer): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := PL;
  Result.BevelOuter := bvNone;
  Result.Color := clWhite;
  Result.SetBounds(S(16), 0, S(380), H);
  SetLength(FRows, Length(FRows) + 1);
  FRows[High(FRows)].Box := Result;
  FRows[High(FRows)].Kind := K;
  FRows[High(FRows)].Tab := FTab;
  FRows[High(FRows)].Sec := FSec;
end;

procedure TTvView.Bind(C: TControl; const Key: string);
begin
  SetLength(FBinds, Length(FBinds) + 1);
  FBinds[High(FBinds)].C := C;
  FBinds[High(FBinds)].Key := Key;
end;

function TTvView.Cap(B: TWinControl; const T: string; X, Y, W: Integer; Col: TColor): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := B;
  Result.ShowAccelChar := False;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := T;
  Result.Font.Color := Col;
  Result.SetBounds(X, Y, W, S(20));
end;

procedure TTvView.RowHead(const T, AIcon: string);
var
  b: TPanel;
  im: TImage;
  l: TLabel;
begin
  b := Row(rkAlways, S(46));
  im := TImage.Create(Self);
  im.Parent := b;
  im.SetBounds(0, S(16), S(20), S(20));
  im.Stretch := True;
  if LoadIcon(AIcon, 'B', S(20)) <> nil then
    im.Picture.Assign(LoadIcon(AIcon, 'B', S(20)));
  l := Cap(b, T, S(28), S(14), S(340), ClrInk);
  l.Font.Style := [fsBold];
  l.Font.Size := FS(12);
  l.Height := S(26);
end;

procedure TTvView.RowEdit(K: TRowKind; const T, Key: string; MaxLen: Integer);
var
  b: TPanel;
  e: TEdit;
begin
  b := Row(K, S(62));
  Cap(b, T, 0, 0, S(370), ClrText);
  e := TEdit.Create(Self);
  e.Parent := b;
  e.MaxLength := MaxLen;
  e.SetBounds(0, S(20), S(370), S(34));
  e.OnChange := @Edited;
  Bind(e, Key);
end;

procedure TTvView.RowMemo(K: TRowKind; const T, Key: string; MaxLen, H: Integer);
var
  b: TPanel;
  m: TMemo;
begin
  b := Row(K, S(H + 28));
  Cap(b, T, 0, 0, S(370), ClrText);
  m := TMemo.Create(Self);
  m.Parent := b;
  m.MaxLength := MaxLen;
  m.ScrollBars := ssAutoVertical;
  m.SetBounds(0, S(20), S(370), S(H));
  m.OnChange := @Edited;
  Bind(m, Key);
end;

procedure TTvView.PresetChange(Sender: TObject);
begin
  if FLock or (GPreset.Index < 0) then
    Exit;
  P.ApplyPreset(GPreset.Index);
  LoadUi;
end;

{ đã sửa khác mọi mẫu thì không mẫu nào được đánh dấu }
procedure TTvView.LoadPreset;
begin
  GPreset.Index := P.PresetIndex;
  GLayout.Index := AnsiIndexStr(P.Str('layout'), TV_LAYOUTS);
end;

procedure TTvView.LayoutPick(Sender: TObject);
begin
  if FLock or (GLayout.Index < 0) then
    Exit;
  P.SetStr('layout', TV_LAYOUTS[GLayout.Index]);
  LoadUi;
end;

function TTvView.AddGrid(ACols: Integer; Ev: TNotifyEvent): TThumbGrid;
begin
  Result := TThumbGrid.Create(Self);
  Result.Parent := Row(rkAlways, S(40));
  Result.Cols := ACols;
  Result.SetBounds(0, S(4), S(378), S(36));
  Result.OnChange := Ev;
end;

{ thêm đủ mục rồi: hàng cao vừa lưới }
procedure TTvView.FitGrid(G: TThumbGrid);
begin
  G.Height := G.NeedHeight;
  G.Parent.Height := G.Height + S(10);
end;

{ vẽ dần từng hình của thẻ đang mở, mỗi nhịp một hình; đang gõ / kéo thì đợi ngừng tay rồi mới vẽ lại }
procedure TTvView.ThumbTick(Sender: TObject);
var
  sg: string;
  g: TThumbGrid;
  i: Integer;
  v: TTvProfile;

  procedure Sample(const Key, AValue: string);
  begin
    if Trim(v.Str(Key)) = '' then
      v.SetStr(Key, AValue);
  end;

begin
  if not IsVisible or Busy then
    Exit;
  // không dùng FBgKey (tên ảnh nền đang hiện – trình chiếu ảnh đổi mỗi vài giây làm vẽ lại mọi hình thu nhỏ); chỉ cần biết có nền hay chưa
  sg := Format('%d|%d|%d', [P.Rev, Ord(Preview.FBgKey <> ''), Ord(Preview.FBgOk)]);
  if sg <> FThumbWant then
  begin
    FThumbWant := sg;
    FThumbAt := GetTickCount64;
  end;
  if FThumbSig <> FThumbWant then
  begin
    if (FThumbSig <> '') and (GetTickCount64 - FThumbAt < 400) then
      Exit;
    FThumbSig := FThumbWant;
    GPreset.Outdate;
    GLayout.Outdate;
    GOcc.Outdate;
  end;
  g := nil;
  if Tabs.Index = TAB_LAYOUT then
  begin
    g := GPreset;
    if g.NextOld < 0 then
      g := GLayout;
  end
  else if Tabs.Index = TAB_OCC then
    g := GOcc;
  if g = nil then
    Exit;
  i := g.NextOld;
  if i < 0 then
    Exit;
  v := TTvProfile.CreateView(P);
  try
    // chưa nhập nội dung thì các mẫu trông y như nhau – hình thu nhỏ điền ví dụ, hồ sơ thật không đổi
    if not v.HasLogo then
      Sample('company', _('Tên công ty'));
    Sample('menuTitle', IfThen(v.Str('menu') = '', _('Thực đơn'), ''));
    Sample('menu', _('Cà phê:') + #10 + _('Cà phê đen | 20.000') + #10 + _('Cà phê sữa | 25.000') + #10 + _('Trà:') + #10 + _('Trà đào | 35.000') + #10 +
      _('Trà vải | 35.000'));
    if g = GPreset then
    begin
      Sample('welcome', _('Kính chào quý khách'));
      Sample('quotes', _('Mỗi ngày một niềm vui'));
      Sample('dates', Format('1/1/%d %s', [CurrentYear + 1, _('Khai trương')]));   {noi18n}
      Sample('ssid', 'Wi-Fi');   {noi18n}
      v.ApplyPreset(i);
    end
    else if g = GLayout then
    begin
      v.SetStr('layout', TV_LAYOUTS[i]);
      if (TV_LAYOUTS[i] = 'greet') and (v.Str('greeting') = '') then
        v.SetStr('greeting', _('Lời chúc'));
    end
    else if i = 0 then
      v.SetOccasion('')
    else
      v.SetOccasion(TvOccasions[i - 1].Id);
    g.SetBmp(i, FShot.Shot(v, g.ThumbW, g.ThumbH, Preview));
  finally
    v.Free;
  end;
end;

procedure TTvView.ThemeChange(Sender: TObject);
begin
  if FLock or (CTheme.ItemIndex < 0) or (CTheme.ItemIndex > High(TvThemes)) then
    Exit;
  P.ApplyTheme(CTheme.ItemIndex);
  LoadUi;
end;

procedure TTvView.LoadTheme;
var
  k, n: Integer;
  old: Boolean;
begin
  k := P.ThemeIndex;
  n := Length(TvThemes);
  old := FLock;
  FLock := True;
  try
    if (k < 0) and (CTheme.Items.Count = n) then
      CTheme.Items.Add(_('Tự chỉnh'))
    else if (k >= 0) and (CTheme.Items.Count > n) then
      CTheme.Items.Delete(n);
    CTheme.ItemIndex := IfThen(k < 0, n, k);
  finally
    FLock := old;
  end;
end;

{ ───────── app trên TV ───────── }

function AppsFile(P: TTvProfile): string;
begin
  Result := IncludeTrailingPathDelimiter(P.Dir) + 'apps.txt';
end;

{ app đã chọn đứng trước, theo thứ tự hiện trên TV }
procedure TTvView.LoadApps;
var
  L: TStringList;
  sel: TStringArray;
  i, k: Integer;

  function Find(const Id: string): Integer;
  var
    n: Integer;
  begin
    for n := 0 to L.Count - 1 do
      if StartsStr(Id + #9, L[n]) then
        Exit(n);
    Result := -1;
  end;

  procedure Put(const Id, Name: string; Chk: Boolean);
  begin
    SetLength(FAppIds, Length(FAppIds) + 1);
    FAppIds[High(FAppIds)] := Id;
    LstApps.Items.Add(Name);
    LstApps.Checked[LstApps.Items.Count - 1] := Chk;
  end;

begin
  L := TStringList.Create;
  LstApps.Items.BeginUpdate;
  try
    if FileExists(AppsFile(P)) then
    try
      L.LoadFromFile(AppsFile(P));
    except
    end;
    LstApps.Items.Clear;
    FAppIds := nil;
    sel := P.Apps;
    for i := 0 to High(sel) do
    begin
      k := Find(sel[i]);
      if k < 0 then
        Put(sel[i], sel[i], True)
      else
      begin
        Put(sel[i], Copy(L[k], Pos(#9, L[k]) + 1, 200), True);
        L.Delete(k);
      end;
    end;
    for i := 0 to L.Count - 1 do
      if Pos(#9, L[i]) > 1 then
        Put(Copy(L[i], 1, Pos(#9, L[i]) - 1), Copy(L[i], Pos(#9, L[i]) + 1, 200), False);
  finally
    LstApps.Items.EndUpdate;
    L.Free;
  end;
  AppPick(nil);
end;

procedure TTvView.AppPick(Sender: TObject);
begin
  BtnAppUp.Enabled := (LstApps.ItemIndex > 0) and LstApps.Checked[LstApps.ItemIndex] and LstApps.Checked[LstApps.ItemIndex - 1];
end;

{ thứ tự = thứ tự đã có; app vừa đánh dấu xếp cuối }
procedure TTvView.AppCheck(Sender: TObject);
var
  a, n: TStringArray;
  i, j: Integer;
  has, on: Boolean;
begin
  a := P.Apps;
  n := nil;
  for i := 0 to High(a) do
  begin
    j := AnsiIndexStr(a[i], FAppIds);
    if (j >= 0) and LstApps.Checked[j] then
      Insert(a[i], n, Length(n));
  end;
  for i := 0 to High(FAppIds) do
  begin
    on := LstApps.Checked[i];
    has := AnsiIndexStr(FAppIds[i], n) >= 0;
    if on and not has then
      Insert(FAppIds[i], n, Length(n));
  end;
  P.SetApps(n);
  AppPick(nil);
end;

procedure TTvView.AppUpClick(Sender: TObject);
var
  a: TStringArray;
  k: Integer;
  t: string;
begin
  k := LstApps.ItemIndex;
  if k <= 0 then
    Exit;
  a := P.Apps;
  k := AnsiIndexStr(FAppIds[k], a);
  if k > 0 then
  begin
    t := a[k];
    a[k] := a[k - 1];
    a[k - 1] := t;
    P.SetApps(a);
    LoadApps;
    LstApps.ItemIndex := k - 1;
    AppPick(nil);
  end;
end;

function TTvView.GrabApps(out Err: string): Boolean;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    Result := Link.AppsOnTv(L, Err);
    if Result then
    try
      L.SaveToFile(AppsFile(P));
    except
      on E: Exception do
      begin
        Err := E.Message;
        Result := False;
      end;
    end;
  finally
    L.Free;
  end;
end;

procedure TTvView.AppsClick(Sender: TObject);
begin
  if Busy or not Target then
    Exit;
  StartJob(@WorkApps, _('Đang lấy danh sách app từ TV'), @AppsDone);
end;

procedure TTvView.AppsOffClick(Sender: TObject);
var
  L: TStringList;
  ip: string;
begin
  if Busy then
    Exit;
  ip := Trim(EAddr.Text);
  ip := Copy(ip, 1, Pos(':', ip + ':') - 1);
  if Length(ip.Split(['.'])) <> 4 then
  begin
    Fail(_('Nhập địa chỉ TV ở khung Gửi sang TV trước, VD 192.168.1.20.'));
    Exit;
  end;
  L := TStringList.Create;
  try
    if FileExists(AppsFile(P)) then
    try
      L.LoadFromFile(AppsFile(P));
    except
    end;
    TvAppsDialog(ip, L);
  finally
    L.Free;
  end;
end;

procedure TTvView.WorkApps;
var
  e: string;
begin
  if not GrabApps(e) then
    FSrcErr := e
  else
    FTvInfo := Link.TvName;
end;

procedure TTvView.AppsDone(Ok: Boolean; const Err: string);
begin
  EndJob;
  if Err + FSrcErr <> '' then
  begin
    SetStatus(_('Chưa lấy được danh sách app từ TV.'));
    Fail(Trim(Err + LineEnding + FSrcErr));
    Exit;
  end;
  SaveTvAddr(Copy(Link.Base, 8, 200), FTvInfo);
  ShowPaired;
  LoadApps;
  Relayout(nil);
  SetStatus(_('Đã lấy danh sách app – đánh dấu app muốn hiện rồi bấm Gửi sang TV.'));
end;

{ ───────── các TV đã dùng ───────── }

procedure TTvView.AddrChange(Sender: TObject);
begin
  ShowPaired;
end;

{ TV đã ghép thì nói rõ là không cần PIN }
procedure TTvView.ShowPaired;
begin
  if FSending then
    Exit;
  if Link.Paired(EAddr.Text) then
  begin
    EPin.TextHint := _('Đã ghép');
    LProg.Caption := _('TV này đã ghép với máy tính: không cần nhập PIN, chỉ cần mở app tDesKit trên TV rồi bấm Gửi sang TV.');
  end
  else
  begin
    EPin.TextHint := '123456';
    LProg.Caption := _('Mở app tDesKit trên TV: địa chỉ và mã PIN hiện ngay trên màn hình (TV đang chiếu tTVKit thì bấm OK trên remote). PIN chỉ cần nhập lần đầu. Máy tính và TV cần chung mạng.');
  end;
end;

procedure TTvView.TvsClick(Sender: TObject);
var
  L: TStringList;
  i: Integer;
  m: TMenuItem;
  a, n: string;
  pt: TPoint;

  procedure Put(const T: string; Ev: TNotifyEvent);
  begin
    m := TMenuItem.Create(MTv);
    m.Caption := StringReplace(T, '&', '&&', [rfReplaceAll]);
    m.OnClick := Ev;
    MTv.Items.Add(m);
  end;

begin
  L := TStringList.Create;
  try
    LoadTvList(L);
    MTv.Items.Clear;
    for i := 0 to L.Count - 1 do
    begin
      a := StringReplace(Copy(L[i], 1, Pos(#9, L[i] + #9) - 1), ':8765', '', []);
      n := Copy(L[i], Pos(#9, L[i] + #9) + 1, 60);
      Put(IfThen(n = '', a, n + ' · ' + a), @TvPickClick);   {noi18n}
      m.Hint := a;
      m.Checked := SameText(a, Trim(EAddr.Text));
    end;
    if L.Count = 0 then
    begin
      Put(_('Chưa có TV nào – gửi thành công lần đầu là TV được nhớ.'), nil);
      m.Enabled := False;
    end
    else if Trim(EAddr.Text) <> '' then
    begin
      Put('-', nil);
      Put(Format(_('Quên TV %s'), [Trim(EAddr.Text)]), @TvForgetClick);
    end;
  finally
    L.Free;
  end;
  pt := BtnTvs.ClientToScreen(Point(0, BtnTvs.Height));
  MTv.PopupComponent := BtnTvs;
  MTv.PopUp(pt.X, pt.Y);
end;

procedure TTvView.TvPickClick(Sender: TObject);
begin
  EAddr.Text := TMenuItem(Sender).Hint;
  EPin.Text := '';
  ShowPaired;
end;

procedure TTvView.TvForgetClick(Sender: TObject);
begin
  ForgetTv(EAddr.Text);
  EAddr.Text := LoadTvAddr;
  EPin.Text := '';
  ShowPaired;
end;

procedure TTvView.WidClick(Sender: TObject);
var
  i: Integer;
begin
  if FLock then
    Exit;
  for i := 0 to High(CWid) do
    if CWid[i] = Sender then
      P.SetWidget(TV_WIDGETS[i], CWid[i].Checked);
  FillOrder(LstOrder.ItemIndex);
  LoadPreset;
  Relayout(nil);
end;

{ mở nhóm tùy chỉnh của một (vài) widget; các dòng dựng sau đó thuộc nhóm này. Always: luôn mở kể cả chưa bật }
procedure TTvView.Section(const Ids: array of string; const T: string; Always: Boolean);
var
  h: TSecHead;
  b: TPanel;
  i: Integer;
begin
  FSec := Length(FSecs);
  b := Row(rkWid, S(36));
  h := TSecHead.Create(Self);
  h.Parent := b;
  h.SetBounds(0, 0, S(370), S(30));
  SetLength(h.Ids, Length(Ids));
  for i := 0 to High(Ids) do
    h.Ids[i] := Ids[i];
  h.Caption := IfThen(T <> '', T, TvWidgetName(Ids[0]));
  h.Always := Always;
  h.OnClick := @SecClick;
  Insert(h, FSecs, Length(FSecs));
end;

procedure TTvView.SecClick(Sender: TObject);
var
  h: TSecHead;
  i: Integer;
begin
  h := Sender as TSecHead;
  if h.On_ then
    h.Closed := not h.Closed
  else
  begin
    h.Closed := False;
    for i := 0 to High(TV_WIDGETS) do
      if TV_WIDGETS[i] = h.Ids[0] then
        CWid[i].Checked := True;   // WidClick lưu và xếp lại
  end;
  Relayout(nil);
end;

procedure TTvView.LiveBtn(B: TPanel; I: Integer; const Id, T, AIcon: string; ATab, X, Y: Integer);
begin
  BLive[I] := MkBtn(B, T, AIcon, bkLight, @LiveClick);
  BLive[I].SetBounds(X, Y, S(180), BLive[I].Height);
  BLive[I].Tag := ATab;
  BLive[I].Hint := Id;
  BLive[I].ShowHint := False;
end;

procedure TTvView.WifiClick(Sender: TObject);
begin
  Tabs.Index := TAB_NOTICE;
end;

procedure TTvView.FillOrder(Sel: Integer);
var
  id: string;
  n: Integer;
begin
  n := 0;
  LstOrder.Items.BeginUpdate;
  LstOrder.Items.Clear;
  for id in P.WidgetIds do
  begin
    Inc(n);
    LstOrder.Items.Add(IntToStr(n) + '. ' + TvWidgetName(id) + IfThen(P.HasBox(id), ' · ' + _('tự đặt chỗ')));
  end;
  LstOrder.Items.EndUpdate;
  LstOrder.ItemIndex := Min(Sel, n - 1);
  OrderPick(nil);
end;

procedure TTvView.BoxesMoved(Sender: TObject);
begin
  LoadPreset;
  FillOrder(LstOrder.ItemIndex);
  Relayout(nil);
end;

procedure TTvView.BoxesClear(Sender: TObject);
begin
  P.DelBox('');
  BoxesMoved(nil);
end;

procedure TTvView.QrBoxClear(Sender: TObject);
begin
  P.DelBox('qr');
  BoxesMoved(nil);
end;

procedure TTvView.FillWvFile;
var
  f: string;
  k: Integer;
begin
  k := 0;
  CWvFile.Items.Clear;
  CWvFile.Items.Add(_('Video đầu tiên trong hồ sơ'));
  for f in P.MediaFiles do
    if TvMediaKind(f) = 'v' then
    begin
      CWvFile.Items.Add(f);
      if f = P.Str('wvFile') then
        k := CWvFile.Items.Count - 1;
    end;
  CWvFile.ItemIndex := k;
  CWvFile.Invalidate;
end;

procedure TTvView.WvFilePick(Sender: TObject);
begin
  if not FLock then
    P.SetStr('wvFile', IfThen(CWvFile.ItemIndex > 0, CWvFile.Items[Max(0, CWvFile.ItemIndex)]));
end;

procedure TTvView.WvAddClick(Sender: TObject);
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(nil);
  try
    d.Filter := _('Video') + '|*.mp4;*.webm;*.mkv;*.mov;*.m4v';
    d.Options := d.Options + [ofFileMustExist];
    if not d.Execute or Busy then
      Exit;
    FOldMedia := P.MediaFiles;
    AddFiles(d.Files);
    FForWidget := True;
  finally
    d.Free;
  end;
end;

procedure TTvView.OrderPick(Sender: TObject);
begin
  BtnOrdUp.Enabled := LstOrder.ItemIndex > 0;
  BtnOrdDown.Enabled := (LstOrder.ItemIndex >= 0) and (LstOrder.ItemIndex < LstOrder.Items.Count - 1);
end;

procedure TTvView.OrderClick(Sender: TObject);
var
  k, d: Integer;
begin
  k := LstOrder.ItemIndex;
  d := (Sender as TControl).Tag;
  if k < 0 then
    Exit;
  P.MoveWidget(k, d);
  LoadPreset;
  FillOrder(k + d);
end;

procedure TTvView.RowCombo(K: TRowKind; const T, Key: string; const Vals, Names: array of string);
begin
  CellCombo(Row(K, S(62)), T, Key, Vals, Names, 0, S(370));
end;

procedure TTvView.CellCombo(b: TPanel; const T, Key: string; const Vals, Names: array of string; X, W: Integer);
var
  c: TTdkCombo;
  i: Integer;
begin
  Cap(b, T, X, 0, W, ClrText);
  c := TTdkCombo.Create(Self);
  c.Parent := b;
  c.SetBounds(X, S(20), W, S(34));
  Bind(c, Key);
  SetLength(FBinds[High(FBinds)].Vals, Length(Vals));
  for i := 0 to High(Vals) do
  begin
    FBinds[High(FBinds)].Vals[i] := Vals[i];
    c.Items.Add(Names[i]);
  end;
  c.OnChange := @Edited;
end;

procedure TTvView.RowSpin(K: TRowKind; const T, Key: string; Lo, Hi, Step: Integer);
var
  b: TPanel;
  c: TTdkSpin;
begin
  b := Row(K, S(42));
  Cap(b, T, 0, S(7), S(230), ClrText);
  c := TTdkSpin.Create(Self);
  c.Parent := b;
  c.MinValue := Lo;
  c.MaxValue := Hi;
  c.Increment := Step;
  c.SetBounds(S(240), 0, S(130), S(34));
  c.OnChange := @Edited;
  Bind(c, Key);
end;

procedure TTvView.RowCheck(K: TRowKind; const T1, K1, T2, K2: string);
var
  b: TPanel;

  procedure One(const T, Key: string; X: Integer);
  var
    c: TCheckBox;
  begin
    if Key = '' then
      Exit;
    c := TCheckBox.Create(Self);
    c.Parent := b;
    c.Caption := T;
    c.SetBounds(X, 0, IfThen(K2 = '', S(370), S(180)), S(26));
    c.OnChange := @Edited;
    Bind(c, Key);
  end;

begin
  b := Row(K, S(32));
  One(T1, K1, 0);
  One(T2, K2, S(190));
end;

procedure TTvView.CellColor(b: TPanel; const T, Key: string; X: Integer);
var
  c: TPaintBox;
begin
  Cap(b, T, X, 0, S(180), ClrText);
  c := TPaintBox.Create(Self);
  c.Parent := b;
  c.SetBounds(X, S(20), S(180), S(34));
  c.Cursor := crHandPoint;
  c.OnPaint := @SwatchPaint;
  c.OnClick := @SwatchClick;
  Bind(c, Key);
end;

procedure TTvView.RowColor(K: TRowKind; const T1, K1, T2, K2: string);
var
  b: TPanel;
begin
  b := Row(K, S(62));
  CellColor(b, T1, K1, 0);
  if K2 <> '' then
    CellColor(b, T2, K2, S(190));
end;

{ cỡ, phông, màu riêng của tên công ty / câu giới thiệu }
procedure TTvView.RowOwn(K: TRowKind; const Key: string; const Names: array of string);
var
  b: TPanel;
begin
  RowSpin(rkAlways, _('Cỡ chữ (%)'), Key + 'Size', 50, 200, 10);
  RowCheck(rkAlways, IfThen(Key = 'name', _('Đậm hơn'), _('Chữ đậm')), Key + 'Bold', _('Chữ nghiêng'), Key + 'Italic');
  RowCheck(rkAlways, _('Dùng phông, màu riêng'), Key + 'Own', '', '');
  b := Row(K, S(66));
  CellCombo(b, _('Phông chữ'), Key + 'Font', TV_FONTS, Names, 0, S(180));
  CellColor(b, _('Màu chữ'), Key + 'Color', S(190));
end;

{ phông, cỡ, đậm nghiêng của đồng hồ / ngày }
procedure TTvView.RowText(K: TRowKind; const T, Key, TBold: string; const Vals, Names: array of string);
var
  b: TPanel;
  c: TTdkSpin;
begin
  b := Row(K, S(62));
  CellCombo(b, T, Key + 'Font', Vals, Names, 0, S(230));
  Cap(b, _('Cỡ chữ (%)'), S(240), 0, S(130), ClrText);
  c := TTdkSpin.Create(Self);
  c.Parent := b;
  c.MinValue := 50;
  c.MaxValue := 200;
  c.Increment := 10;
  c.SetBounds(S(240), S(20), S(130), S(34));
  c.OnChange := @Edited;
  Bind(c, Key + 'Size');
  RowCheck(K, TBold, Key + 'Bold', _('Chữ nghiêng'), Key + 'Italic');
end;

function TTvView.MkBtn(B: TWinControl; const T, AIcon: string; Kind: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := B;
  Result.Kind := Kind;
  Result.Icon := AIcon;
  Result.Caption := T;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

function TTvView.RuleBox(B: TWinControl; X, Y, W: Integer; const AHint: string): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := B;
  Result.TextHint := AHint;
  Result.MaxLength := 10;
  Result.SetBounds(X, Y, W, S(34));
  Result.OnChange := @RuleEdited;
end;

procedure TTvView.RuleItem(const Id, AName: string);
begin
  SetLength(FRuleIds, Length(FRuleIds) + 1);
  FRuleIds[High(FRuleIds)] := Id;
  CRule.Items.Add(AName);
end;

procedure TTvView.BuildLeft;
var
  b: TPanel;
  bt: TTdkButton;
  i: Integer;
  vals, names: TStringArray;
begin
  FSec := -1;
  FTab := Tabs.Add(_('Bố cục'), 'wand-sparkles');
  if AboveUser then
  begin
    b := Row(rkAlways, S(84));
    Cap(b, _('App đang chạy bằng quyền quản trị nên Windows chặn bộ gõ tiếng Việt (Unikey, EVKey…). Đóng app rồi mở lại bằng cách bấm đúp bình thường, hoặc chạy bộ gõ bằng quyền quản trị.'),
      0, S(8), S(370), ClrWarn).Height := S(76);
  end;
  RowHead(_('Bố cục mẫu'), 'wand-sparkles');
  GPreset := AddGrid(3, @PresetChange);
  for i := 0 to High(TvPresets) do
    GPreset.Add(TvPresets[i].Name);
  FitGrid(GPreset);
  b := Row(rkAlways, S(42));
  Cap(b, _('Chỉ đổi cách bày và widget; logo, chữ, màu, ảnh giữ nguyên. Phần bạn chưa nhập thì hình điền ví dụ.'), 0, 0, S(370), ClrMuted).Height := S(38);

  RowHead(_('Cách bày'), 'layout-list');
  GLayout := AddGrid(3, @LayoutPick);
  GLayout.Add(_('Góc màn hình'), _('Góc màn hình – logo trên, giờ dưới'));
  GLayout.Add(_('Giữa màn hình'));
  GLayout.Add(_('Bảng tin ba cột'));
  GLayout.Add(_('Di chuyển'), _('Di chuyển – chống lưu ảnh trên TV OLED'));
  GLayout.Add(_('Lời chúc'), _('Lời chúc cỡ lớn'));
  GLayout.Add(_('Video'), _('Video kín màn hình, lặp lại'));
  GLayout.Add(_('Thực đơn'), _('Thực đơn, bảng giá'));
  GLayout.Add(_('Góc phải'), _('Góc phải – logo, giờ bên phải, widget bên trái'));
  GLayout.Add(_('Đồng hồ lớn'));
  GLayout.Play := 5;
  FitGrid(GLayout);
  b := Row(rkGreet, S(28));
  Cap(b, _('Sửa lời chúc ở thẻ Dịp lễ.'), 0, 0, S(370), ClrMuted);
  RowCombo(rkVideo, _('Video lấy từ'), 'videoSrc', ['file', 'youtube'], [_('Tệp trên máy này'), _('Link YouTube')]);
  b := Row(rkVidFile, S(66));
  bt := MkBtn(b, _('Thêm video…'), 'plus', bkLight, @MediaAddClick);
  bt.SetBounds(0, 0, bt.Width, bt.Height);
  LVid := Cap(b, '', 0, bt.Height + S(5), S(370), ClrMuted);
  RowEdit(rkVidTube, _('Link YouTube'), 'youtube', 300);
  b := Row(rkVidTube, S(62));
  LTube := Cap(b, '', 0, 0, S(370), ClrMuted);
  LTube.Height := S(58);
  RowCheck(rkVideo, _('Phát cả tiếng của video'), 'videoSound', '', '');
  b := Row(rkVideo, S(44));
  Cap(b, _('Bố cục này không hiện widget, thời tiết và mã QR.'), 0, 0, S(370), ClrMuted).Height := S(40);

  RowEdit(rkMenu, _('Tiêu đề thực đơn'), 'menuTitle', 80);
  RowMemo(rkMenu, _('Các món – mỗi dòng một món'), 'menu', 8000, 210);
  EMenu := FBinds[High(FBinds)].C as TMemo;
  b := Row(rkMenu, S(140));
  i := MkBtn(b, _('Hết món / còn món'), 'x', bkLight, @SoldClick).Height;
  Cap(b, _('VD: Cà phê sữa | 25.000. Dòng kết thúc bằng dấu : là tên nhóm. Chép hai cột Tên, Giá từ Excel rồi dán vào cũng được. Đặt con trỏ ở một món rồi bấm nút trên để báo hết.'),
    0, i + S(8), S(370), ClrMuted).Height := S(92);

  FTab := Tabs.Add(_('Dịp lễ'), 'sparkles');
  RowHead(_('Mẫu dịp lễ'), 'sparkles');
  GOcc := AddGrid(3, @OccChange);
  GOcc.Add(_('Không dùng'));
  for i := 0 to High(TvOccasions) do
    GOcc.Add(TvOccasions[i].Name);
  FitGrid(GOcc);
  b := Row(rkAlways, S(44));
  Cap(b, _('Đặt sẵn lời chúc, màu, họa tiết và hiệu ứng. Chọn "Không dùng" là về đúng màn hình trước đó.'), 0, 0, S(370), ClrMuted).Height := S(36);
  RowEdit(rkGreet, _('Lời chúc lớn'), 'greeting', 120);
  RowEdit(rkGreet, _('Dòng dưới lời chúc'), 'greetSub', 160);
  RowCheck(rkGreetDate, _('Đếm ngược'), 'greetCount', '', '');

  FTab := Tabs.Add(_('Thương hiệu'), 'badge-check');
  RowHead(_('Thương hiệu'), 'badge-check');
  b := Row(rkAlways, S(66));
  bt := MkBtn(b, _('Chọn logo…'), 'image', bkLight, @LogoClick);
  bt.SetBounds(0, 0, bt.Width, bt.Height);
  BtnLogoDel := MkBtn(b, _('Bỏ logo'), 'trash-2', bkLight, @LogoDelClick);
  BtnLogoDel.SetBounds(bt.Width + S(8), 0, BtnLogoDel.Width, BtnLogoDel.Height);
  LLogo := Cap(b, '', 0, bt.Height + S(5), S(370), ClrMuted);
  RowSpin(rkLogo, _('Cỡ logo (%)'), 'logoSize', 50, 200, 10);
  RowSpin(rkLogo, _('Bo tròn góc logo (%)'), 'logoRound', 0, 50, 5);
  RowSpin(rkLogo, _('Làm mờ logo (%)'), 'logoFade', 0, 90, 5);
  RowCheck(rkLogo, _('Nền trắng sau logo'), 'logoPlate', '', '');
  names := nil;
  SetLength(names, Length(TV_FONTS));
  for i := 0 to High(names) do
    names[i] := TvFontName(TV_FONTS[i]);
  RowEdit(rkAlways, _('Tên công ty / tên hiển thị'), 'company', 80);
  RowOwn(rkNameOwn, 'name', names);
  RowEdit(rkAlways, _('Câu giới thiệu'), 'slogan', 160);
  RowOwn(rkSloOwn, 'slogan', names);

  FTab := Tabs.Add(_('Chữ, màu'), 'type');
  RowHead(_('Phông chữ, màu sắc'), 'type');
  b := Row(rkAlways, S(62));
  Cap(b, _('Bộ màu'), 0, 0, S(370), ClrText);
  CTheme := TTdkCombo.Create(Self);
  CTheme.Parent := b;
  CTheme.SetBounds(0, S(20), S(370), S(34));
  for i := 0 to High(TvThemes) do
    CTheme.Items.Add(TvThemes[i].Name);
  CTheme.OnChange := @ThemeChange;
  RowCombo(rkAlways, _('Phông chữ'), 'font', TV_FONTS, names);
  RowColor(rkAlways, _('Màu chữ'), 'textColor', _('Màu đồng hồ'), 'clockColor');
  RowColor(rkAlways, _('Màu nhấn'), 'accent', '', '');

  FTab := Tabs.Add(_('Nền, nhạc'), 'palette');
  RowHead(_('Nền'), 'palette');
  RowCombo(rkBack, _('Loại nền'), 'bgMode', ['gradient', 'media'], [_('Màu chuyển'), _('Ảnh và video')]);
  RowColor(rkGradient, _('Màu trên trái'), 'color1', _('Màu dưới phải'), 'color2');
  SetLength(names, Length(TV_BACKS));
  for i := 0 to High(names) do
    names[i] := TvBackName(TV_BACKS[i]);
  RowCombo(rkGradient, _('Họa tiết'), 'bgStyle', TV_BACKS, names);
  b := Row(rkMedia, S(190));
  LstMedia := TListBox.Create(Self);
  LstMedia.Parent := b;
  LstMedia.SetBounds(0, 0, S(370), S(142));
  LstMedia.OnClick := @MediaPick;
  WrapBox(LstMedia);
  bt := MkBtn(b, _('Thêm ảnh, video…'), 'plus', bkLight, @MediaAddClick);
  bt.SetBounds(0, S(148), bt.Width, bt.Height);
  BtnMediaDel := MkBtn(b, _('Bỏ mục đang chọn'), 'trash-2', bkLight, @MediaDelClick);
  BtnMediaDel.SetBounds(bt.Width + S(8), S(148), BtnMediaDel.Width, BtnMediaDel.Height);
  RowSpin(rkSlide, _('Mỗi ảnh hiện (giây)'), 'slideSec', 5, 600, 1);
  RowSpin(rkSlide, _('Làm tối nền (%)'), 'dim', 0, 80, 5);
  RowCheck(rkSlide, _('Ảnh trôi chậm'), 'motion', _('Trộn thứ tự'), 'shuffle');
  SetLength(names, Length(TV_EFFECTS));
  for i := 0 to High(names) do
    names[i] := TvEffectName(TV_EFFECTS[i]);
  RowCombo(rkAlways, _('Hiệu ứng động'), 'effect', TV_EFFECTS, names);

  RowHead(_('Nhạc nền'), 'music');
  RowCheck(rkAlways, _('Phát nhạc nền'), 'music', '', '');
  RowSpin(rkSong, _('Âm lượng (%)'), 'musicVol', 0, 100, 5);
  b := Row(rkSong, S(196));
  LstSong := TListBox.Create(Self);
  LstSong.Parent := b;
  LstSong.SetBounds(0, 0, S(370), S(102));
  LstSong.OnClick := @SongPick;
  WrapBox(LstSong);
  bt := MkBtn(b, _('Thêm nhạc…'), 'plus', bkLight, @SongAddClick);
  bt.SetBounds(0, S(108), bt.Width, bt.Height);
  BtnSongDel := MkBtn(b, _('Bỏ bài đang chọn'), 'trash-2', bkLight, @SongDelClick);
  BtnSongDel.SetBounds(bt.Width + S(8), S(108), BtnSongDel.Width, BtnSongDel.Height);
  Cap(b, _('TV phát lần lượt rồi lặp lại. Chỉ dùng nhạc và video bạn có quyền phát, nhất là ở nơi công cộng.'), 0, S(152), S(370),
    ClrMuted).Height := S(40);

  FTab := Tabs.Add(_('Giờ, thời tiết'), 'clock');
  RowHead(_('Giờ, lịch, thời tiết'), 'clock');
  RowCheck(rkAlways, _('Đồng hồ'), 'clock', _('Kiểu 24 giờ'), 'clock24');
  SetLength(names, Length(TV_CLOCKS));
  for i := 0 to High(names) do
    names[i] := TvClockName(TV_CLOCKS[i]);
  RowCombo(rkClock, _('Kiểu đồng hồ'), 'clockStyle', TV_CLOCKS, names);
  RowCheck(rkClock, _('Hiện giây'), 'clockSec', '', '');
  SetLength(vals, Length(TV_FONTS) + 1);
  SetLength(names, Length(vals));
  vals[0] := '';
  names[0] := _('Theo phông chung');
  for i := 0 to High(TV_FONTS) do
  begin
    vals[i + 1] := TV_FONTS[i];
    names[i + 1] := TvFontName(TV_FONTS[i]);
  end;
  RowText(rkClock, _('Phông đồng hồ'), 'clock', _('Đậm hơn'), vals, names);
  RowCheck(rkAlways, _('Ngày dương lịch'), 'date', '', '');
  RowText(rkDate, _('Phông ngày dương lịch'), 'date', _('Chữ đậm'), vals, names);
  RowCheck(rkAlways, _('Ngày âm lịch'), 'lunar', '', '');
  RowText(rkLunar, _('Phông ngày âm lịch'), 'lunar', _('Chữ đậm'), vals, names);
  RowCheck(rkAlways, _('Thời tiết'), 'weather', '', '');
  b := Row(rkWeather, S(62));
  Cap(b, _('Địa điểm'), 0, 0, S(370), ClrText);
  CCity := TTdkCombo.Create(Self);
  CCity.Parent := b;
  CCity.SetBounds(0, S(20), S(370), S(34));
  for i := 0 to High(CITY) do
    CCity.Items.Add(CITY[i].N);
  CCity.Items.Add(_('Nơi khác…'));
  CCity.OnChange := @CityChange;
  RowEdit(rkWeather, _('Tên hiển thị của địa điểm'), 'place', 60);
  RowEdit(rkPlace, _('Vĩ độ (VD 10.78)'), 'lat', 10);
  RowEdit(rkPlace, _('Kinh độ (VD 106.70)'), 'lon', 10);
  b := Row(rkWeather, S(44));
  Cap(b, _('TV tự lấy thời tiết từ MET Norway; nhiệt độ trong khung xem trước chỉ để minh họa.'), 0, 0, S(370), ClrMuted).Height := S(40);
  RowCombo(rkAlways, _('Ngôn ngữ trên màn hình TV'), 'lang', ['vi', 'en'], ['Tiếng Việt', 'English']);   {noi18n}

  FTab := Tabs.Add(_('Widget'), 'grid-2x2');
  RowHead(_('Widget'), 'grid-2x2');
  for i := 0 to High(TV_WIDGETS) do
  begin
    if not Odd(i) then
      b := Row(rkWid, S(32));
    CWid[i] := TCheckBox.Create(Self);
    CWid[i].Parent := b;
    CWid[i].Caption := TvWidgetName(TV_WIDGETS[i]);
    CWid[i].SetBounds(IfThen(Odd(i), S(190), 0), 0, S(180), S(26));
    CWid[i].OnChange := @WidClick;
  end;
  b := Row(rkOrder, S(166));
  Cap(b, _('Thứ tự hiện trên TV'), 0, 0, S(370), ClrText);
  LstOrder := TListBox.Create(Self);
  LstOrder.Parent := b;
  LstOrder.SetBounds(0, S(20), S(370), S(98));
  LstOrder.OnClick := @OrderPick;
  WrapBox(LstOrder);
  BtnOrdUp := MkBtn(b, _('Lên'), 'arrow-up', bkLight, @OrderClick);
  BtnOrdUp.Tag := -1;
  BtnOrdUp.SetBounds(0, S(124), BtnOrdUp.Width, BtnOrdUp.Height);
  BtnOrdDown := MkBtn(b, _('Xuống'), 'arrow-down', bkLight, @OrderClick);
  BtnOrdDown.Tag := 1;
  BtnOrdDown.SetBounds(BtnOrdUp.Width + S(8), S(124), BtnOrdDown.Width, BtnOrdDown.Height);
  b := Row(rkWid, S(44));
  Cap(b, _('Kéo widget trong khung xem trước để đổi chỗ, kéo góc dưới bên phải để đổi cỡ.'), 0, 0, S(370), ClrMuted).Height := S(40);
  b := Row(rkBoxes, S(44));
  bt := MkBtn(b, _('Đưa về chỗ tự động'), 'rotate-ccw', bkLight, @BoxesClear);
  bt.SetBounds(0, 0, bt.Width, bt.Height);
  b := Row(rkNoWid, S(64));
  Cap(b, _('Bố cục đang chọn không hiện widget. Đổi sang bố cục khác ở thẻ Bố cục.'), 0, S(4), S(370), ClrMuted).Height := S(56);
  b := Row(rkDrop, S(44));
  LDrop := Cap(b, '', 0, 0, S(370), ClrDanger);
  LDrop.Height := S(40);
  Section(['queue', 'timer', 'score', 'guest'], _('Gọi số, đếm giờ, tỉ số, vòng quay'), True);
  b := Row(rkWid, S(124));
  LiveBtn(b, 4, '', _('Vòng quay'), 'sparkles', 0, 0, S(80));
  LiveBtn(b, 0, 'queue', _('Gọi số'), 'bell', 2, 0, 0);
  LiveBtn(b, 1, 'timer', _('Đếm giờ'), 'clock', 3, S(190), 0);
  LiveBtn(b, 2, 'score', _('Tỉ số'), 'gauge', 4, 0, S(40));
  LiveBtn(b, 3, 'guest', _('Khách gửi'), 'qr-code', 1, S(190), S(40));
  b := Row(rkWid, S(62));
  Cap(b, _('Bấm nút để chỉnh và điều khiển ngay trên TV đã nối. Các nút này cũng nằm trong Sự kiện trên thanh công cụ. Nút mờ là widget chưa bật.'), 0, 0, S(370), ClrMuted).Height := S(58);
  Section(['welcome']);
  RowEdit(rkWelcome, _('Lời chào (tên khách, đoàn khách)'), 'welcome', 120);
  Section(['quote']);
  RowMemo(rkQuotes, _('Trích dẫn – mỗi dòng một câu, thêm — Tác giả ở cuối'), 'quotes', 3000, 84);
  Section(['upcoming', 'countdown', 'month', 'week'], _('Ngày riêng trong lịch'));
  RowMemo(rkDates, _('Ngày riêng – mỗi dòng một ngày'), 'dates', 3000, 84);
  b := Row(rkDates, S(80));
  Cap(b, _('VD: 24/12/2026 Khai trương · 15/8 âm Giỗ ông. Có năm thì đếm ngược tới ngày đó, không có năm thì lặp hằng năm.'), 0, 0, S(370),
    ClrMuted).Height := S(76);
  vals := nil;
  names := nil;
  SetLength(vals, Length(TV_CITIES) + 1);
  SetLength(names, Length(TV_CITIES) + 1);
  vals[0] := '';
  names[0] := _('Không');
  for i := 0 to High(TV_CITIES) do
  begin
    vals[i + 1] := TV_CITIES[i].Id;
    names[i + 1] := IfThen(CurLang = 'vi', TV_CITIES[i].Vi, TV_CITIES[i].En);
  end;
  Section(['world']);
  for i := 1 to 4 do
  begin
    if Odd(i) then
      b := Row(rkWorld, S(62));
    CellCombo(b, Format(_('Thành phố %d'), [i]), 'world' + IntToStr(i), vals, names, IfThen(Odd(i), 0, S(190)), S(180));
  end;
  Section(['wifi']);
  b := Row(rkWid, S(44));
  bt := MkBtn(b, _('Nhập tên và mật khẩu Wi-Fi'), 'qr-code', bkLight, @WifiClick);
  bt.SetBounds(0, 0, bt.Width, bt.Height);

  Section(['birthday']);
  RowMemo(rkStaff, _('Sinh nhật nhân viên – mỗi dòng một người'), 'staff', 20000, 110);
  b := Row(rkStaff, S(62));
  Cap(b, _('VD: Nguyễn Văn An 15/08/1990. Chép hai cột Tên, Ngày sinh từ Excel rồi dán vào cũng được.'), 0, 0, S(370), ClrMuted).Height := S(56);
  Section(['rooms']);
  RowMemo(rkRooms, _('Lịch phòng họp – mỗi dòng một cuộc'), 'rooms', 5000, 110);
  b := Row(rkRooms, S(80));
  Cap(b, _('VD: 24/12 09:00-10:30 Phòng A | Họp giao ban. Thay ngày bằng T2…CN là lặp hằng tuần; không ghi ngày là ngày nào cũng có.'), 0, 0, S(370),
    ClrMuted).Height := S(74);
  vals := nil;
  names := nil;
  SetLength(vals, Length(TV_BANKS) + 1);
  SetLength(names, Length(TV_BANKS) + 1);
  vals[0] := '';
  names[0] := _('Chọn ngân hàng');
  for i := 0 to High(TV_BANKS) do
  begin
    vals[i + 1] := TV_BANKS[i].Bin;
    names[i + 1] := TV_BANKS[i].Name;
  end;
  Section(['bank']);
  RowCombo(rkBank, _('Ngân hàng nhận tiền'), 'bank', vals, names);
  RowEdit(rkBank, _('Số tài khoản'), 'bankAcc', 19);
  RowEdit(rkBank, _('Tên chủ tài khoản'), 'bankName', 60);
  RowEdit(rkBank, _('Nội dung chuyển khoản (không bắt buộc)'), 'bankNote', 50);
  RowEdit(rkBank, _('Số tiền (để trống thì khách tự nhập)'), 'bankSum', 12);
  b := Row(rkBank, S(44));
  Cap(b, _('Quét thử bằng app ngân hàng của bạn trước khi treo lên TV.'), 0, 0, S(370), ClrMuted).Height := S(40);
  Section(['rates']);
  RowMemo(rkRates, _('Tỷ giá, giá vàng – mỗi dòng một loại, tối đa 6'), 'rates', 1000, 110);
  b := Row(rkRates, S(98));
  Cap(b, _('Gõ mã USD, EUR, JPY… hoặc XAU (vàng thế giới) thì TV tự cập nhật mỗi ngày, chỉ để tham khảo. Giá của tiệm vàng, ngân hàng thì tự nhập: Vàng SJC | giá mua | giá bán.'),
    0, 0, S(370), ClrMuted).Height := S(92);
  Section(['video']);
  RowCombo(rkWv, _('Video của widget'), 'wvSrc', ['file', 'youtube'], [_('Tệp trên máy này'), _('Link YouTube')]);
  b := Row(rkWvFile, S(80));
  CWvFile := TTdkCombo.Create(Self);
  CWvFile.Parent := b;
  CWvFile.SetBounds(0, 0, S(370), S(34));
  CWvFile.OnChange := @WvFilePick;
  bt := MkBtn(b, _('Thêm video…'), 'plus', bkLight, @WvAddClick);
  bt.SetBounds(0, S(40), bt.Width, bt.Height);
  RowEdit(rkWvTube, _('Link YouTube'), 'wvLink', 300);
  b := Row(rkWvTube, S(44));
  Cap(b, _('TV cần có mạng, YouTube có thể chèn quảng cáo. Video bị chủ kênh chặn nhúng thì không phát được.'), 0, 0, S(370), ClrMuted).Height := S(40);
  RowCheck(rkWv, _('Phát cả tiếng của video'), 'wvSound', '', '');
  FSec := -1;

  FTab := Tabs.Add(_('Lịch phát'), 'calendar-clock');
  RowHead(_('Tự đổi màn hình theo lịch'), 'calendar-clock');
  RowCheck(rkAlways, _('Tới dịp lễ thì tự đổi mẫu'), 'autoOcc', '', '');
  b := Row(rkAlways, S(98));
  Cap(b, _('Tết 23 tháng Chạp – mùng 10, Giáng sinh 18–26/12, năm mới 28/12–3/1, Phụ nữ 6–8/3 và 18–20/10, Nhà giáo 18–20/11, Trung thu 10–15/8 âm. Hết dịp thì tự về màn hình cũ.'),
    0, 0, S(370), ClrMuted).Height := S(92);
  b := Row(rkAlways, S(166));
  Cap(b, _('Lịch riêng – dòng trên được ưu tiên'), 0, 0, S(370), ClrText);
  LstRule := TListBox.Create(Self);
  LstRule.Parent := b;
  LstRule.SetBounds(0, S(20), S(370), S(98));
  LstRule.OnClick := @RulePick;
  WrapBox(LstRule);
  bt := MkBtn(b, _('Thêm'), 'plus', bkLight, @RuleAddClick);
  bt.SetBounds(0, S(124), bt.Width, bt.Height);
  BtnRuleDel := MkBtn(b, _('Xóa'), 'trash-2', bkLight, @RuleDelClick);
  BtnRuleDel.SetBounds(bt.Width + S(8), S(124), BtnRuleDel.Width, BtnRuleDel.Height);
  BtnRuleUp := MkBtn(b, _('Đưa lên trước'), 'arrow-up', bkLight, @RuleUpClick);
  BtnRuleUp.SetBounds(BtnRuleDel.Left + BtnRuleDel.Width + S(8), S(124), BtnRuleUp.Width, BtnRuleUp.Height);
  b := Row(rkRule, S(186));
  Cap(b, _('Lúc đó hiện'), 0, 0, S(370), ClrText);
  CRule := TTdkCombo.Create(Self);
  CRule.Parent := b;
  CRule.SetBounds(0, S(20), S(370), S(34));
  FRuleIds := nil;
  RuleItem('lay:menu', _('Thực đơn, bảng giá'));
  RuleItem('lay:video', _('Video kín màn hình, lặp lại'));
  for i := 0 to High(TvPresets) do
    RuleItem('pre:' + TvPresets[i].Id, Format(_('Bố cục: %s'), [TvPresets[i].Name]));
  for i := 0 to High(TvOccasions) do
    RuleItem('occ:' + TvOccasions[i].Id, Format(_('Dịp lễ: %s'), [TvOccasions[i].Name]));
  CRule.OnChange := @RuleEdited;
  Cap(b, _('Từ giờ'), 0, S(62), S(80), ClrText);
  Cap(b, _('Đến giờ'), S(90), S(62), S(80), ClrText);
  Cap(b, _('Ngày hiện'), S(180), S(62), S(190), ClrText);
  ERFrom := RuleBox(b, 0, S(82), S(80), '08:00');
  ERTo := RuleBox(b, S(90), S(82), S(80), '17:00');
  CRDays := TTdkCombo.Create(Self);
  CRDays.Parent := b;
  CRDays.SetBounds(S(180), S(82), S(190), S(34));
  CRDays.Items.Add(_('Mọi ngày'));
  CRDays.Items.Add(_('Thứ Hai – Thứ Sáu'));
  CRDays.Items.Add(_('Thứ Bảy, Chủ nhật'));
  CRDays.OnChange := @RuleEdited;
  Cap(b, _('Từ ngày'), 0, S(122), S(170), ClrText);
  Cap(b, _('Đến ngày'), S(180), S(122), S(190), ClrText);
  ER1 := RuleBox(b, 0, S(142), S(170), '24/12');
  ER2 := RuleBox(b, S(180), S(142), S(190), '25/12');
  b := Row(rkRule, S(62));
  Cap(b, _('Để trống giờ hoặc ngày nghĩa là không giới hạn. Ghi thêm năm (24/12/2026) thì chỉ chạy năm đó.'), 0, 0, S(370), ClrMuted).Height := S(56);

  FTab := Tabs.Add(_('Thông báo, QR'), 'bell');
  RowHead(_('Thông báo'), 'bell');
  b := Row(rkAlways, S(150));
  LstNotice := TListBox.Create(Self);
  LstNotice.Parent := b;
  LstNotice.SetBounds(0, 0, S(370), S(102));
  LstNotice.OnClick := @NoticePick;
  WrapBox(LstNotice);
  bt := MkBtn(b, _('Thêm thông báo'), 'plus', bkLight, @NoticeAddClick);
  bt.SetBounds(0, S(108), bt.Width, bt.Height);
  BtnNoticeDel := MkBtn(b, _('Xóa thông báo'), 'trash-2', bkLight, @NoticeDelClick);
  BtnNoticeDel.SetBounds(bt.Width + S(8), S(108), BtnNoticeDel.Width, BtnNoticeDel.Height);
  b := Row(rkNotice, S(164));
  Cap(b, _('Nội dung'), 0, 0, S(370), ClrText);
  ENotice := TMemo.Create(Self);
  ENotice.Parent := b;
  ENotice.WantReturns := False;
  ENotice.MaxLength := 300;
  ENotice.ScrollBars := ssNone;
  ENotice.SetBounds(0, S(20), S(370), S(76));
  ENotice.OnChange := @NoticeEdited;
  Cap(b, _('Từ giờ'), 0, S(104), S(80), ClrText);
  Cap(b, _('Đến giờ'), S(90), S(104), S(80), ClrText);
  Cap(b, _('Ngày hiện'), S(180), S(104), S(190), ClrText);
  EFrom := TEdit.Create(Self);
  EFrom.Parent := b;
  EFrom.TextHint := '08:00';
  EFrom.SetBounds(0, S(124), S(80), S(34));
  EFrom.OnChange := @NoticeEdited;
  ETo := TEdit.Create(Self);
  ETo.Parent := b;
  ETo.TextHint := '17:00';
  ETo.SetBounds(S(90), S(124), S(80), S(34));
  ETo.OnChange := @NoticeEdited;
  CDays := TTdkCombo.Create(Self);
  CDays.Parent := b;
  CDays.SetBounds(S(180), S(124), S(190), S(34));
  CDays.Items.Add(_('Mọi ngày'));
  CDays.Items.Add(_('Thứ Hai – Thứ Sáu'));
  CDays.Items.Add(_('Thứ Bảy, Chủ nhật'));
  CDays.OnChange := @NoticeEdited;
  RowCheck(rkNotice, _('Chữ chạy'), 'ticker', '', '');
  RowSpin(rkNotice, _('Mỗi thông báo hiện (giây)'), 'noticeSec', 4, 120, 1);

  RowHead(_('Mã QR, Wi-Fi'), 'qr-code');
  RowCombo(rkAlways, _('Mã QR trên màn hình'), 'qr', ['none', 'link', 'wifi'], [_('Không'), _('Link'), _('Wi-Fi cho khách')]);
  RowEdit(rkQrLink, _('Link'), 'qrLink', 500);
  RowEdit(rkQrWifi, _('Tên Wi-Fi'), 'ssid', 64);
  RowEdit(rkQrWifi, _('Mật khẩu Wi-Fi'), 'wifiPass', 64);
  RowEdit(rkQrAny, _('Chữ dưới mã'), 'qrLabel', 60);
  b := Row(rkQrAny, S(44));
  Cap(b, _('Kéo mã trong khung xem trước để đổi chỗ, kéo góc dưới bên phải để đổi cỡ.'), 0, 0, S(370), ClrMuted).Height := S(40);
  b := Row(rkQrBox, S(44));
  bt := MkBtn(b, _('Đưa mã về góc màn hình'), 'rotate-ccw', bkLight, @QrBoxClear);
  bt.SetBounds(0, 0, bt.Width, bt.Height);
  b := Row(rkQrWifi, S(60));
  Cap(b, _('Mật khẩu này nằm trong hồ sơ .zip và ai đứng trước TV cũng quét được – chỉ dùng Wi-Fi dành cho khách.'), 0, 0, S(370),
    ClrMuted).Height := S(56);

  FTab := Tabs.Add(_('App trên TV'), 'monitor-play');
  RowHead(_('App trên TV'), 'monitor-play');
  b := Row(rkAlways, S(98));
  Cap(b, _('Đang xem tTVKit trên TV thì bấm mũi tên xuống để mở nhanh các app này. Không chọn app nào thì hiện tất cả.'), 0, 0, S(370),
    ClrMuted).Height := S(56);
  BtnApps := MkBtn(b, _('Lấy danh sách app từ TV'), 'refresh-cw', bkLight, @AppsClick);
  BtnApps.SetBounds(0, S(60), BtnApps.Width, BtnApps.Height);
  b := Row(rkApps, S(228));
  LstApps := TCheckListBox.Create(Self);
  LstApps.Parent := b;
  LstApps.BorderStyle := bsNone;
  LstApps.SetBounds(0, 0, S(370), S(180));
  LstApps.OnClickCheck := @AppCheck;
  LstApps.OnClick := @AppPick;
  WrapBox(LstApps);
  BtnAppUp := MkBtn(b, _('Đưa lên trước'), 'arrow-up', bkLight, @AppUpClick);
  BtnAppUp.SetBounds(0, S(186), BtnAppUp.Width, BtnAppUp.Height);
  RowHead(_('Dọn app trên TV'), 'list-checks');
  b := Row(rkAlways, S(118));
  Cap(b, _('Tắt app không dùng cho TV nhẹ và gọn hơn. Không xóa gì, bật lại lúc nào cũng được. TV cần đang bật Gỡ lỗi như lúc cài app.'), 0, 0, S(370),
    ClrMuted).Height := S(74);
  bt := MkBtn(b, _('Tắt app không dùng…'), 'power', bkLight, @AppsOffClick);
  bt.SetBounds(0, S(78), bt.Width, bt.Height);
end;

procedure TTvView.BuildRight;
var
  l: TLabel;
begin
  PSend := TPanel.Create(Self);
  PSend.Parent := PR;
  PSend.Align := alBottom;
  PSend.Height := S(150);
  PSend.BevelOuter := bvNone;
  PSend.Color := clWhite;
  l := Cap(PSend, _('Gửi sang TV'), S(16), S(10), S(300), ClrInk);
  LSend := l;
  l.Font.Style := [fsBold];
  l.Font.Size := FS(12);
  l.Height := S(26);
  LAddr := Cap(PSend, _('Địa chỉ TV'), S(16), S(40), S(200), ClrText);
  LPin := Cap(PSend, _('Mã PIN'), S(236), S(40), S(100), ClrText);
  EAddr := TEdit.Create(Self);
  EAddr.Parent := PSend;
  EAddr.TextHint := '192.168.1.20';
  EAddr.SetBounds(S(16), S(60), S(210), S(34));
  MTv := TTdkPopup.Create(Self);
  BtnTvs := MkBtn(PSend, '', 'chevron-down', bkLight, @TvsClick);
  BtnTvs.IconOnly := True;
  BtnTvs.FitWidth;
  BtnTvs.Hint := _('Các TV đã dùng');
  BtnTvs.ShowHint := True;
  EPin := TEdit.Create(Self);
  EPin.Parent := PSend;
  EPin.TextHint := '123456';
  EPin.SetBounds(S(236), S(60), S(100), S(34));
  BtnSend := MkBtn(PSend, _('Gửi sang TV'), 'send', bkPrimary, @SendClick);
  BtnSend.Hint := _('Gửi sang TV');
  BtnSend.ShowHint := True;
  BtnFetch := MkBtn(PSend, _('Lấy từ TV'), 'download', bkLight, @FetchClick);
  BtnFetch.Hint := _('Lấy từ TV: đưa hồ sơ đang dùng trên TV về đây để sửa');
  BtnFetch.ShowHint := True;
  BtnCast := MkBtn(PSend, _('Chiếu màn hình PC'), 'monitor-up', bkLight, @CastClick);
  BtnCast.Hint := _('Chiếu màn hình máy tính này lên TV (tShare)');
  BtnCast.ShowHint := True;
  LProg := Cap(PSend, _('Mở app tDesKit trên TV: địa chỉ và mã PIN hiện ngay trên màn hình (TV đang chiếu tTVKit thì bấm OK trên remote). PIN chỉ cần nhập lần đầu. Máy tính và TV cần chung mạng.'), S(16), S(100),
    S(600), ClrMuted);
  LProg.Height := S(44);
  DotTv := TShape.Create(Self);
  DotTv.Parent := PSend;
  DotTv.Shape := stCircle;
  DotTv.Pen.Style := psClear;
  DotTv.Brush.Color := ClrMuted;
  DotTv.SetBounds(0, 0, S(10), S(10));
  LCurTv := Cap(PSend, '', S(16), S(14), S(400), ClrInk);
  LCurTv.Font.Style := [fsBold];
  LCurTv.ShowHint := True;
  LCurTv.Cursor := crHandPoint;
  LCurTv.OnClick := @CurTvClick;
  FPing := TTvPing.Create;
  PR.OnResize := @SendResize;
  Preview := TTvPreview.Create(nil, P);
  Preview.OnBoxes := @BoxesMoved;
  Preview.Parent := PR;
  Preview.Align := alClient;
  EAddr.Text := LoadTvAddr;
  EAddr.OnChange := @AddrChange;
  ShowPaired;
end;

{ cửa sổ thấp: khung gửi chỉ còn nhãn + ô nhập, nhường chỗ cho khung xem trước }
procedure TTvView.SendResize(Sender: TObject);
var
  x, y, h, k, aw, pw: Integer;
  low: Boolean;
begin
  low := PR.ClientHeight < S(520);
  LSend.Visible := not low;
  LProg.Visible := not low;
  y := IfThen(low, S(6), S(40));
  h := IfThen(low, S(70), S(150));
  if PSend.Height <> h then
    PSend.Height := h;
  LAddr.Top := y;
  LPin.Top := y;
  // chật ngang: nút phụ rồi nút gửi thu còn biểu tượng, ô địa chỉ co lại – không để nút rơi ra ngoài
  for k := 0 to 2 do
  begin
    BtnFetch.IconOnly := k >= 1;
    BtnFetch.FitWidth;
    BtnCast.IconOnly := k >= 1;
    BtnCast.FitWidth;
    BtnSend.IconOnly := k = 2;
    BtnSend.FitWidth;
    pw := IfThen(k = 2, S(80), S(100));
    aw := PSend.ClientWidth - S(16) - BtnTvs.Width - S(4) - S(10) - pw - S(10) - BtnSend.Width - S(8) - BtnFetch.Width - S(8) - BtnCast.Width - S(16);
    if aw >= S(150) then
      Break;
  end;
  aw := EnsureRange(aw, S(80), S(210));
  EAddr.SetBounds(S(16), y + S(20), aw, S(34));
  LAddr.Width := aw;
  BtnTvs.SetBounds(S(16) + aw + S(4), y + S(20), BtnTvs.Width, S(34));
  x := BtnTvs.Left + BtnTvs.Width + S(10);
  LPin.Left := x;
  EPin.SetBounds(x, y + S(20), pw, S(34));
  x := x + pw + S(10);
  BtnSend.SetBounds(x, y + S(20), BtnSend.Width, BtnSend.Height);
  BtnFetch.SetBounds(x + BtnSend.Width + S(8), y + S(20), BtnFetch.Width, BtnFetch.Height);
  BtnCast.SetBounds(BtnFetch.Left + BtnFetch.Width + S(8), y + S(20), BtnCast.Width, BtnCast.Height);
  LProg.Width := Max(S(200), PSend.ClientWidth - S(32));
  // dòng "TV đang kết nối": cạnh tiêu đề Gửi sang TV; cửa sổ thấp (không còn tiêu đề) thì phía trên các nút
  if LCurTv <> nil then
  begin
    if FLowSend <> low then
    begin
      FLowSend := low;
      FCurSig := '';
    end;
    if low then
      x := BtnSend.Left
    else
      x := LSend.Left + LSend.Canvas.TextWidth(LSend.Caption) + S(24);
    DotTv.SetBounds(x, IfThen(low, y + S(4), S(18)), S(10), S(10));
    LCurTv.SetBounds(x + S(16), IfThen(low, y, S(13)), Max(S(80), PSend.ClientWidth - x - S(32)), S(20));
  end;
end;

procedure TTvView.TabChange(Sender: TObject);
begin
  PL.VertScrollBar.Position := 0;
  Relayout(nil);
end;

{ làm mờ / trả lại một dòng tùy chỉnh }
procedure TTvView.DimRow(I: Integer; ADim: Boolean);
var
  k: Integer;
  c: TControl;
begin
  if FRows[I].Dim = ADim then
    Exit;
  FRows[I].Dim := ADim;
  for k := 0 to FRows[I].Box.ControlCount - 1 do
  begin
    c := FRows[I].Box.Controls[k];
    if c is TLabel then
    begin
      if ADim then
        c.Tag := PtrInt(TLabel(c).Font.Color);
      TLabel(c).Font.Color := IfThen(ADim, DimText, TColor(c.Tag));
    end
    else
      c.Enabled := not ADim;
  end;
end;

procedure TTvView.Relayout(Sender: TObject);
var
  i, k, y, pos0: Integer;
  h: TSecHead;
  id: string;
  on, wid, vid: Boolean;
  q: string;
begin
  ShowVid;
  wid := (P.Str('layout') <> 'float') and (P.Str('layout') <> 'video') and (P.Str('layout') <> 'menu');
  vid := P.Str('layout') = 'video';
  PL.Width := S(420);
  Tabs.Width := Tabs.NeedWidth(Work.ClientHeight);
  Tabs.Mark := IfThen(wid and (LDrop.Caption <> ''), TAB_WIDGET, -1);
  pos0 := PL.VertScrollBar.Position;
  y := S(2) - pos0;
  q := P.Str('qr');
  for h in FSecs do
  begin
    h.On_ := False;
    for id in h.Ids do
      h.On_ := h.On_ or P.HasWidget(id);
    h.Invalidate;
  end;
  for i := 0 to High(BLive) do
    BLive[i].Enabled := (BLive[i].Hint = '') or P.HasWidget(BLive[i].Hint);
  for i := 0 to High(FRows) do
  begin
    case FRows[i].Kind of
      rkBack: on := not vid;
      rkLogo: on := P.HasLogo;
      rkNameOwn: on := P.Bool('nameOwn');
      rkSloOwn: on := P.Bool('sloganOwn');
      rkGradient: on := vid or (P.Str('bgMode') = 'gradient');
      rkMedia: on := vid and (P.Str('videoSrc') = 'file') or not vid and (P.Str('bgMode') = 'media');
      rkSlide: on := not vid and (P.Str('bgMode') = 'media');
      rkGreet: on := P.Str('layout') = 'greet';
      rkGreetDate: on := (P.Str('layout') = 'greet') and TvOccasionDated(P.Str('occasion'));
      rkVideo: on := vid;
      rkVidFile: on := vid and (P.Str('videoSrc') = 'file');
      rkVidTube: on := vid and (P.Str('videoSrc') = 'youtube');
      rkSong: on := P.Bool('music') or (LstSong.Items.Count > 0);
      rkQrLink: on := q = 'link';
      rkQrWifi: on := (q = 'wifi') or wid and P.HasWidget('wifi');
      rkQrAny: on := q <> 'none';
      rkQrBox: on := (q <> 'none') and P.HasBox('qr');
      rkWeather: on := P.Bool('weather');
      rkPlace: on := P.Bool('weather') and (CCity.ItemIndex = High(CITY) + 1);
      rkNotice: on := LstNotice.ItemIndex >= 0;
      rkWid: on := wid;
      rkNoWid: on := not wid;
      rkBoxes: on := wid and (P.BoxCount > 0);
      rkWv: on := P.WidgetVideo;
      rkWvFile: on := P.WidgetVideo and (P.Str('wvSrc') = 'file');
      rkWvTube: on := P.WidgetVideo and (P.Str('wvSrc') = 'youtube');
      rkOrder: on := wid and (Length(P.WidgetIds) > 1);
      rkDrop: on := LDrop.Caption <> '';
      rkWelcome: on := wid and P.HasWidget('welcome');
      rkQuotes: on := wid and P.HasWidget('quote');
      rkDates: on := wid and (P.HasWidget('countdown') or P.HasWidget('upcoming') or P.HasWidget('month') or P.HasWidget('week'));
      rkClock: on := P.Bool('clock');
      rkDate: on := P.Bool('date');
      rkLunar: on := P.Bool('lunar');
      rkApps: on := Length(FAppIds) > 0;
      rkWorld: on := wid and P.HasWidget('world');
      rkMenu: on := P.Str('layout') = 'menu';
      rkStaff: on := wid and P.HasWidget('birthday');
      rkRooms: on := wid and P.HasWidget('rooms');
      rkBank: on := wid and P.HasWidget('bank');
      rkRates: on := wid and P.HasWidget('rates');
      rkRule: on := LstRule.ItemIndex >= 0;
    else
      on := True;
    end;
    // phần phụ thuộc một lựa chọn trong cùng thẻ: vẫn hiện, chỉ làm mờ
    if FRows[i].Kind in [rkClock, rkDate, rkLunar, rkWeather, rkLogo, rkQrAny, rkQrBox, rkNameOwn, rkSloOwn] then
    begin
      DimRow(i, not on);
      on := True;
    end;
    k := FRows[i].Sec;
    if (k >= 0) and (FRows[i].Box <> FSecs[k].Parent) then
      on := on and (FSecs[k].On_ or FSecs[k].Always) and not FSecs[k].Closed;
    on := on and (FRows[i].Tab = Tabs.Index);
    FRows[i].Box.Visible := on;
    if on then
    begin
      FRows[i].Box.Top := y;
      y := y + FRows[i].Box.Height;
    end;
  end;
end;

{ ───────── nạp / ghi giá trị ───────── }

procedure TTvView.LoadUi;
var
  i, k: Integer;
  c: TControl;
  key: string;
begin
  FLock := True;
  try
    for i := 0 to High(FBinds) do
    begin
      c := FBinds[i].C;
      key := FBinds[i].Key;
      if (key = 'lat') or (key = 'lon') then
        TEdit(c).Text := FormatFloat('0.####', P.Num(key), DotFmt)
      else if c is TMemo then
        TMemo(c).Text := StringReplace(P.Str(key), #10, LineEnding, [rfReplaceAll])
      else if c is TEdit then
        TEdit(c).Text := P.Str(key)
      else if c is TTdkSpin then
        TTdkSpin(c).Value := P.Int(key)
      else if c is TCheckBox then
        TCheckBox(c).Checked := P.Bool(key)
      else if c is TTdkCombo then
        TTdkCombo(c).ItemIndex := Max(0, AnsiIndexStr(P.Str(key), FBinds[i].Vals))
      else
        c.Invalidate;
    end;
    k := High(CITY) + 1;
    for i := 0 to High(CITY) do
      if SameValue(CITY[i].La, P.Num('lat'), 0.001) and SameValue(CITY[i].Lo, P.Num('lon'), 0.001) then
        k := i;
    CCity.ItemIndex := k;
    for i := 0 to High(CWid) do
      CWid[i].Checked := P.HasWidget(TV_WIDGETS[i]);
    FillOrder(LstOrder.ItemIndex);
    FillWvFile;
  finally
    FLock := False;
  end;
  LoadPreset;
  LoadTheme;
  LoadApps;
  BtnLogoDel.Visible := P.HasLogo;
  LLogo.Caption := IfThen(P.HasLogo, _('Đã có logo.'), _('PNG nền trong suốt là đẹp nhất.'));
  GOcc.Index := TvOccasionIndex(P.Str('occasion')) + 1;
  LoadMediaList(False);
  LoadSongs(False);
  LoadNotices(IfThen(P.NoticeCount > 0, 0, -1));
  LoadRules(IfThen(P.RuleCount > 0, 0, -1));
  Relayout(nil);
end;

procedure TTvView.LoadMediaList(Keep: Boolean);
var
  m: TStringArray;
  i, k: Integer;
begin
  k := LstMedia.ItemIndex;
  m := P.MediaFiles;
  LstMedia.Items.BeginUpdate;
  try
    LstMedia.Items.Clear;
    for i := 0 to High(m) do
      LstMedia.Items.Add(m[i] + '   ·   ' + HumanBytes(FileSizeOf(P.MediaDir + m[i])));
  finally
    LstMedia.Items.EndUpdate;
  end;
  if Keep and (k >= 0) then
    LstMedia.ItemIndex := Min(k, LstMedia.Items.Count - 1);
  BtnMediaDel.Enabled := LstMedia.ItemIndex >= 0;
end;

procedure TTvView.OccChange(Sender: TObject);
var
  id: string;
begin
  if FLock or (GOcc.Index < 0) then
    Exit;
  id := '';
  if GOcc.Index > 0 then
    id := TvOccasions[GOcc.Index - 1].Id;
  if id = P.Str('occasion') then
    Exit;
  P.SetOccasion(id);
  LoadUi;
end;

{ dòng nhắc của bố cục video: có mấy video, link YouTube nhận ra chưa }
procedure TTvView.ShowVid;
var
  f: string;
  n: Integer;
begin
  n := 0;
  for f in P.MediaFiles do
    if TvMediaKind(f) = 'v' then
      Inc(n);
  if n = 0 then
    LVid.Caption := _('Chưa có video – TV sẽ chiếu ảnh hoặc nền màu.')
  else
    LVid.Caption := Format(_('Có %d video, phát lần lượt rồi lặp lại.'), [n]);
  LVid.Font.Color := IfThen(n = 0, ClrDanger, ClrMuted);
  if Trim(P.Str('youtube')) = '' then
    LTube.Caption := _('Dán link một video. TV cần có mạng, YouTube có thể chèn quảng cáo và phải phát kèm khung riêng.')
  else if TvYoutubeId(Trim(P.Str('youtube'))) = '' then
    LTube.Caption := _('Chưa nhận ra video trong link này. Cần link của một video, không phải kênh hay danh sách phát.')
  else
    LTube.Caption := _('Đã nhận ra video. TV cần có mạng; video bị chủ kênh chặn nhúng thì không phát được.');
  LTube.Font.Color := IfThen((Trim(P.Str('youtube')) <> '') and (TvYoutubeId(Trim(P.Str('youtube'))) = ''), ClrDanger, ClrMuted);
end;

procedure TTvView.LoadSongs(Keep: Boolean);
var
  m: TStringArray;
  i, k: Integer;
begin
  k := LstSong.ItemIndex;
  m := P.Songs;
  LstSong.Items.BeginUpdate;
  try
    LstSong.Items.Clear;
    for i := 0 to High(m) do
      LstSong.Items.Add(m[i] + '   ·   ' + HumanBytes(FileSizeOf(P.MusicDir + m[i])));
  finally
    LstSong.Items.EndUpdate;
  end;
  if Keep and (k >= 0) then
    LstSong.ItemIndex := Min(k, LstSong.Items.Count - 1);
  BtnSongDel.Enabled := LstSong.ItemIndex >= 0;
end;

procedure TTvView.SongPick(Sender: TObject);
begin
  BtnSongDel.Enabled := LstSong.ItemIndex >= 0;
end;

procedure TTvView.SongDelClick(Sender: TObject);
var
  m: TStringArray;
  k: Integer;
begin
  k := LstSong.ItemIndex;
  m := P.Songs;
  if (k < 0) or (k > High(m)) then
    Exit;
  P.DeleteSong(m[k]);
  LoadSongs(True);
  Relayout(nil);
end;

procedure TTvView.SongAddClick(Sender: TObject);
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(nil);
  try
    d.Filter := _('File nhạc') + '|*.mp3;*.m4a;*.aac;*.ogg;*.opus;*.flac;*.wav';
    d.Options := d.Options + [ofAllowMultiSelect, ofFileMustExist];
    if d.Execute then
      AddFiles(d.Files);
  finally
    d.Free;
  end;
end;

function NoticeTitle(P: TTvProfile; I: Integer): string;
begin
  Result := StringReplace(P.Notice(I).Get('text', ''), LineEnding, ' ', [rfReplaceAll]);
  if Trim(Result) = '' then
    Result := _('(chưa có nội dung)');
end;

procedure TTvView.LoadRules(Sel: Integer);
var
  i, k: Integer;
  t, a: string;
begin
  FLock := True;
  try
    LstRule.Items.BeginUpdate;
    LstRule.Items.Clear;
    for i := 0 to P.RuleCount - 1 do
    begin
      k := AnsiIndexStr(P.RuleStr(i, 'show'), FRuleIds);
      t := P.RuleStr(i, 'show');
      if k >= 0 then
        t := CRule.Items[k];
      a := '';
      if (P.RuleStr(i, 'from') <> '') or (P.RuleStr(i, 'to') <> '') then
        a := P.RuleStr(i, 'from') + '–' + P.RuleStr(i, 'to');   {noi18n}
      if P.RuleStr(i, 'd1') + P.RuleStr(i, 'd2') <> '' then
        a := a + IfThen(a = '', '', ' · ') + P.RuleStr(i, 'd1') + IfThen((P.RuleStr(i, 'd1') = '') or (P.RuleStr(i, 'd2') = ''), '', '–') + P.RuleStr(i, 'd2');   {noi18n}
      LstRule.Items.Add(IfThen(a = '', '', a + '  ') + t);
    end;
    LstRule.Items.EndUpdate;
    LstRule.ItemIndex := Min(Sel, P.RuleCount - 1);
  finally
    FLock := False;
  end;
  LoadRuleFields;
end;

procedure TTvView.LoadRuleFields;
var
  k: Integer;
begin
  k := LstRule.ItemIndex;
  BtnRuleDel.Enabled := k >= 0;
  BtnRuleUp.Enabled := k > 0;
  if FKeepRule or (k < 0) then
    Exit;
  FLock := True;
  try
    CRule.ItemIndex := AnsiIndexStr(P.RuleStr(k, 'show'), FRuleIds);
    CRDays.ItemIndex := Max(0, AnsiIndexStr(P.RuleStr(k, 'days'), ['all', 'work', 'weekend']));
    ERFrom.Text := P.RuleStr(k, 'from');
    ERTo.Text := P.RuleStr(k, 'to');
    ER1.Text := P.RuleStr(k, 'd1');
    ER2.Text := P.RuleStr(k, 'd2');
  finally
    FLock := False;
  end;
end;

procedure TTvView.RulePick(Sender: TObject);
begin
  LoadRuleFields;
  Relayout(nil);
end;

procedure TTvView.RuleAddClick(Sender: TObject);
begin
  if P.RuleCount >= 40 then
    Exit;
  P.AddRule('lay:menu');
  LoadRules(P.RuleCount - 1);
  Relayout(nil);
end;

procedure TTvView.RuleDelClick(Sender: TObject);
var
  k: Integer;
begin
  k := LstRule.ItemIndex;
  if k < 0 then
    Exit;
  P.DelRule(k);
  LoadRules(Min(k, P.RuleCount - 1));
  Relayout(nil);
end;

procedure TTvView.RuleUpClick(Sender: TObject);
var
  k: Integer;
begin
  k := LstRule.ItemIndex;
  if k <= 0 then
    Exit;
  P.MoveRule(k, -1);
  LoadRules(k - 1);
end;

{ giờ, ngày gõ dở hoặc sai thì tô đỏ và chưa ghi }
procedure TTvView.RuleEdited(Sender: TObject);
const
  DAYS: array[0..2] of string = ('all', 'work', 'weekend');
var
  k: Integer;

  procedure Put(E: TEdit; const Key: string; Good: Boolean; const V: string);
  begin
    E.Font.Color := IfThen(Good, ClrText, ClrDanger);
    if Good and (P.RuleStr(k, Key) <> V) then
      P.SetRule(k, Key, V);
  end;

  procedure PutTime(E: TEdit; const Key: string);
  var
    v: string;
    t: TDateTime;
  begin
    v := StringReplace(Trim(E.Text), 'h', ':', []);
    if (v <> '') and (v[Length(v)] = ':') then
      v := v + '00';
    if (v <> '') and TryStrToTime(v, t, DotFmt) and (Pos(':', v) > 0) then
      Put(E, Key, True, FormatDateTime('hh:nn', t, DotFmt))
    else
      Put(E, Key, v = '', '');
  end;

  procedure PutDay(E: TEdit; const Key: string);
  var
    a: TStringArray;
    v: string;
    d, m, y: Integer;
    ok: Boolean;
  begin
    v := Trim(E.Text);
    a := v.Split(['/', '-']);
    y := 2024;
    ok := (Length(a) in [2, 3]) and TryStrToInt(a[0], d) and TryStrToInt(a[1], m);
    if ok and (Length(a) = 3) then
      ok := (Length(a[2]) = 4) and TryStrToInt(a[2], y);
    ok := ok and IsValidDate(y, m, d);
    if ok then
      v := Format('%.2d/%.2d', [d, m]) + IfThen(Length(a) = 3, '/' + IntToStr(y), '');
    Put(E, Key, ok or (v = ''), v);
  end;

begin
  k := LstRule.ItemIndex;
  if FLock or (k < 0) then
    Exit;
  if CRule.ItemIndex >= 0 then
    P.SetRule(k, 'show', FRuleIds[CRule.ItemIndex]);
  P.SetRule(k, 'days', DAYS[Max(0, CRDays.ItemIndex)]);
  PutTime(ERFrom, 'from');
  PutTime(ERTo, 'to');
  PutDay(ER1, 'd1');
  PutDay(ER2, 'd2');
  // chỉ làm mới danh sách, không ghi đè ô đang gõ
  FKeepRule := True;
  try
    LoadRules(k);
  finally
    FKeepRule := False;
  end;
end;

{ thêm / bỏ "x " ở đầu dòng đang đặt con trỏ }
procedure TTvView.SoldClick(Sender: TObject);
var
  y: Integer;
  t: string;
begin
  y := EMenu.CaretPos.Y;
  if (y < 0) or (y >= EMenu.Lines.Count) then
    Exit;
  t := Trim(EMenu.Lines[y]);
  if (t = '') or (t[1] = '#') or (t[Length(t)] = ':') then
    Exit;
  if AnsiStartsText('x ', t) then
    t := Trim(Copy(t, 3, MaxInt))
  else
    t := 'x ' + t;
  EMenu.Lines[y] := t;
  EMenu.CaretPos := Point(0, y);
  Edited(EMenu);
  if EMenu.CanSetFocus then
    EMenu.SetFocus;
end;

procedure TTvView.LoadNotices(Sel: Integer);
var
  i: Integer;
begin
  LstNotice.Items.BeginUpdate;
  try
    LstNotice.Items.Clear;
    for i := 0 to P.NoticeCount - 1 do
      LstNotice.Items.Add(NoticeTitle(P, i));
  finally
    LstNotice.Items.EndUpdate;
  end;
  LstNotice.ItemIndex := Min(Sel, LstNotice.Items.Count - 1);
  LoadNoticeFields;
end;

procedure TTvView.LoadNoticeFields;
var
  k: Integer;
begin
  k := LstNotice.ItemIndex;
  BtnNoticeDel.Enabled := k >= 0;
  if k < 0 then
    Exit;
  FLock := True;
  try
    ENotice.Text := P.Notice(k).Get('text', '');
    EFrom.Text := P.Notice(k).Get('from', '');
    ETo.Text := P.Notice(k).Get('to', '');
    CDays.ItemIndex := Max(0, AnsiIndexStr(P.Notice(k).Get('days', 'all'), DAYS));
  finally
    FLock := False;
  end;
end;

procedure TTvView.Edited(Sender: TObject);
var
  i: Integer;
  v: Double;
  key, own: string;
begin
  if FLock then
    Exit;
  for i := 0 to High(FBinds) do
    if FBinds[i].C = Sender then
    begin
      key := FBinds[i].Key;
      if (key = 'lat') or (key = 'lon') then
      begin
        if TryStrToFloat(StringReplace(Trim(TEdit(Sender).Text), ',', '.', []), v, DotFmt) and
          (Abs(v) <= IfThen(key = 'lat', 90, 180)) then
          P.SetNum(key, v);
      end
      else if Sender is TMemo then
        P.SetStr(key, StringReplace(TMemo(Sender).Text, #13, '', [rfReplaceAll]))
      else if Sender is TEdit then
        P.SetStr(key, TEdit(Sender).Text)
      else if Sender is TTdkSpin then
        P.SetInt(key, TTdkSpin(Sender).Value)
      else if Sender is TCheckBox then
      begin
        P.SetBool(key, TCheckBox(Sender).Checked);
        // vừa bật chữ riêng mà chưa từng chọn: bắt đầu từ phông, màu chung
        own := Copy(key, 1, Length(key) - 3);
        if ((key = 'nameOwn') or (key = 'sloganOwn')) and P.Bool(key) and (P.Str(own + 'Font') = TV_FONTS[0]) and SameText(P.Str(own + 'Color'), '#FFFFFF') then
        begin
          P.SetStr(own + 'Font', P.Str('font'));
          P.SetStr(own + 'Color', P.Str('textColor'));
          LoadUi;
        end;
      end
      else if (Sender is TTdkCombo) and (TTdkCombo(Sender).ItemIndex >= 0) then
        P.SetStr(key, FBinds[i].Vals[TTdkCombo(Sender).ItemIndex]);
      LoadPreset;
      if (key = 'bgMode') or (key = 'clock') or (key = 'date') or (key = 'lunar') or (key = 'qr') or (key = 'weather') or (key = 'layout') or (key = 'videoSrc') or (key = 'music') or
        (key = 'nameOwn') or (key = 'sloganOwn') then
        Relayout(nil)
      else if key = 'youtube' then
        ShowVid;
      Exit;
    end;
end;

procedure TTvView.SwatchPaint(Sender: TObject);
var
  i: Integer;
  b: TPaintBox;
  h: string;
begin
  b := TPaintBox(Sender);
  h := '#000000';
  for i := 0 to High(FBinds) do
    if FBinds[i].C = Sender then
      h := P.Str(FBinds[i].Key);
  b.Canvas.Brush.Color := IfThen(b.Enabled, clWhite, ClrSoft);
  b.Canvas.Pen.Color := ClrLine;
  b.Canvas.RoundRect(0, 0, b.Width, b.Height, S(8), S(8));
  b.Canvas.Brush.Color := HexToColor(h);
  b.Canvas.Pen.Color := ClrLine;
  b.Canvas.RoundRect(S(6), S(6), S(46), b.Height - S(6), S(6), S(6));
  b.Canvas.Brush.Style := bsClear;
  b.Canvas.Font.Name := UIFontBody;
  b.Canvas.Font.Size := FS(9);
  b.Canvas.Font.Color := IfThen(b.Enabled, ClrText, DimText);
  b.Canvas.TextOut(S(56), (b.Height - b.Canvas.TextHeight('Ag')) div 2, UpperCase(h));
end;

procedure TTvView.SwatchClick(Sender: TObject);
var
  d: TColorDialog;
  i: Integer;
  c: LongInt;
begin
  for i := 0 to High(FBinds) do
    if FBinds[i].C = Sender then
    begin
      d := TColorDialog.Create(nil);
      try
        d.Title := _('Chọn màu');
        d.Color := HexToColor(P.Str(FBinds[i].Key));
        if d.Execute then
        begin
          c := ColorToRGB(d.Color);
          P.SetStr(FBinds[i].Key, Format('#%.2X%.2X%.2X', [Red(c), Green(c), Blue(c)]));
          TControl(Sender).Invalidate;
          LoadTheme;
        end;
      finally
        d.Free;
      end;
      Exit;
    end;
end;

procedure TTvView.CityChange(Sender: TObject);
var
  k: Integer;
begin
  k := CCity.ItemIndex;
  if FLock or (k < 0) then
    Exit;
  if k <= High(CITY) then
  begin
    P.SetStr('place', CITY[k].N);
    P.SetNum('lat', CITY[k].La);
    P.SetNum('lon', CITY[k].Lo);
    LoadUi;
  end
  else
    Relayout(nil);
end;

{ ───────── hồ sơ ───────── }

function TTvView.ReplaceOk: Boolean;
begin
  Result := P.Saved or
    (MessageDlg(AppName, _('Bản đang soạn chưa lưu ra hồ sơ. Thay bằng bản khác?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes);
end;

procedure TTvView.NewClick(Sender: TObject);
begin
  if Busy or not ReplaceOk then
    Exit;
  P.Clear;
  P.MarkSaved;
  FFile := '';
  LoadUi;
  SetStatus(_('Đã tạo hồ sơ mới.'));
end;

procedure TTvView.OpenProfile(const FN: string);
var
  e: string;
begin
  if Busy or not ReplaceOk then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    if not P.LoadZip(FN, e) then
    begin
      Screen.Cursor := crDefault;
      Fail(e);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  P.MarkSaved;
  FFile := FN;
  RecentAdd(mdTv, FN);
  LoadUi;
  Preview.ShowSlide(0);
  SetStatus(Format(_('Đã mở %s'), [FN]));
end;

procedure TTvView.OpenClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Hồ sơ tTVKit') + ' (*.zip)|*.zip', fn) then
    OpenProfile(fn);
end;

procedure TTvView.SaveClick(Sender: TObject);
var
  fn, e, d: string;
begin
  if Busy then
  begin
    Info(_('Đang có việc chạy – chờ xong rồi thử lại.'));
    Exit;
  end;
  d := FFile;
  if d = '' then
    d := SafeFileName(IfThen(P.Str('company') <> '', P.Str('company'), 'tTVKit')) + '.zip';
  if not AskSave(d, _('Hồ sơ tTVKit') + ' (*.zip)|*.zip', fn) then
    Exit;
  if LowerCase(ExtractFileExt(fn)) <> '.zip' then
    fn := fn + '.zip';
  Screen.Cursor := crHourGlass;
  try
    if not P.SaveZip(fn, e) then
    begin
      Screen.Cursor := crDefault;
      Fail(e);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  P.MarkSaved;
  FFile := fn;
  RecentAdd(mdTv, fn);
  SetStatus(Format(_('Đã lưu %s'), [fn]));
end;

procedure TTvView.LogoClick(Sender: TObject);
var
  fn, e: string;
begin
  if not AskOpen(_('Ảnh') + '|*.png;*.jpg;*.jpeg;*.bmp', fn) then
    Exit;
  if not P.SetLogo(fn, e) then
    Fail(e);
  LoadUi;
end;

procedure TTvView.LogoDelClick(Sender: TObject);
begin
  P.DeleteLogo;
  LoadUi;
end;

procedure TTvView.MediaAddClick(Sender: TObject);
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(nil);
  try
    d.Filter := _('Ảnh và video') + '|*.jpg;*.jpeg;*.png;*.webp;*.mp4;*.webm;*.mkv;*.mov;*.m4v';
    d.Options := d.Options + [ofAllowMultiSelect, ofFileMustExist];
    if d.Execute then
      AddFiles(d.Files);
  finally
    d.Free;
  end;
end;

procedure TTvView.MediaDelClick(Sender: TObject);
var
  m: TStringArray;
  k: Integer;
begin
  k := LstMedia.ItemIndex;
  m := P.MediaFiles;
  if (k < 0) or (k > High(m)) then
    Exit;
  P.DeleteMedia(m[k]);
  LoadMediaList(True);
  FillWvFile;
  ShowVid;
  Preview.ShowSlide(LstMedia.ItemIndex);
end;

procedure TTvView.MediaPick(Sender: TObject);
begin
  BtnMediaDel.Enabled := LstMedia.ItemIndex >= 0;
  Preview.ShowSlide(LstMedia.ItemIndex);
end;

procedure TTvView.NoticeAddClick(Sender: TObject);
begin
  if P.NoticeCount >= 50 then
  begin
    Info(_('Tối đa 50 thông báo.'));
    Exit;
  end;
  P.NoticeAdd('');
  LoadNotices(P.NoticeCount - 1);
  Relayout(nil);
  if ENotice.CanFocus then
    ENotice.SetFocus;
end;

procedure TTvView.NoticeDelClick(Sender: TObject);
var
  k: Integer;
begin
  k := LstNotice.ItemIndex;
  if k < 0 then
    Exit;
  P.NoticeDelete(k);
  LoadNotices(Min(k, P.NoticeCount - 1));
  Relayout(nil);
end;

procedure TTvView.NoticePick(Sender: TObject);
begin
  LoadNoticeFields;
  Relayout(nil);
end;

procedure TTvView.NoticeEdited(Sender: TObject);
var
  k: Integer;

  { "8:5", "8h30", "17" → "08:05", "08:30", "17:00"; sai → '' (không giới hạn) }
  function TimeOf(const T: string): string;
  var
    q, h, m: Integer;
    v: string;
  begin
    Result := '';
    v := StringReplace(LowerCase(Trim(T)), 'h', ':', []);
    q := Pos(':', v);
    m := 0;
    if q = 0 then
      q := Length(v) + 1;
    if not TryStrToInt(Copy(v, 1, q - 1), h) then
      Exit;
    if (Copy(v, q + 1, 9) <> '') and not TryStrToInt(Copy(v, q + 1, 9), m) then
      Exit;
    if (h >= 0) and (h < 24) and (m >= 0) and (m < 60) then
      Result := Format('%.2d:%.2d', [h, m]);
  end;

begin
  k := LstNotice.ItemIndex;
  if FLock or (k < 0) then
    Exit;
  P.NoticeSet(k, 'text', ENotice.Text);
  P.NoticeSet(k, 'from', TimeOf(EFrom.Text));
  P.NoticeSet(k, 'to', TimeOf(ETo.Text));
  P.NoticeSet(k, 'days', DAYS[Max(0, CDays.ItemIndex)]);
  if LstNotice.Items[k] <> NoticeTitle(P, k) then
  begin
    LstNotice.Items[k] := NoticeTitle(P, k);
    LstNotice.ItemIndex := k;
  end;
end;

{ ───────── việc nền ───────── }

function TTvView.StartJob(W: TWorkProc; const Msg: string; Done: TJobDone): Boolean;
begin
  FSrcErr := '';
  Result := RunWork(W, Msg, Done);
  if Result then
  begin
    Preview.FTick.Enabled := False;   // khung xem trước cũng đọc hồ sơ
    Preview.Enabled := False;  // không kéo / bấm đúp sửa ô trên hồ sơ đang được luồng nền đọc / thay (LoadZip, SaveZip)
    PL.Enabled := False;       // hồ sơ đang được đọc / ghi ở luồng khác
    BtnSend.Enabled := False;
    BtnFetch.Enabled := False;
  end;
end;

procedure TTvView.EndJob;
begin
  Preview.FTick.Enabled := True;
  Preview.Enabled := True;
  PL.Enabled := True;
  BtnSend.Enabled := True;
  BtnFetch.Enabled := True;
  FSending := False;
  if (Link.MovedTo <> '') and (EAddr.Text <> Link.MovedTo) then
    EAddr.Text := Link.MovedTo;
end;

procedure TTvView.AddFiles(L: TStrings);
begin
  if Busy then
  begin
    Info(_('Đang có việc chạy – chờ xong rồi thử lại.'));
    Exit;
  end;
  FAdd.Assign(L);
  FNewMedia := False;
  FNewSong := False;
  FForWidget := False;
  StartJob(@WorkAdd, _('Đang thêm file'), @AddDone);
end;

procedure TTvView.WorkAdd;
var
  i: Integer;
  e: string;
begin
  for i := 0 to FAdd.Count - 1 do
    if TvIsSong(FAdd[i]) then
    begin
      if P.AddSong(FAdd[i], e) then
        FNewSong := True
      else
        FSrcErr := FSrcErr + e + LineEnding;
    end
    else if P.AddMedia(FAdd[i], e) then
      FNewMedia := True
    else
      FSrcErr := FSrcErr + e + LineEnding;
end;

procedure TTvView.AddDone(Ok: Boolean; const Err: string);
var
  f: string;
begin
  EndJob;
  if FForWidget then
  begin
    // chỉ dùng cho widget: không đổi nền sang ảnh / video
    for f in P.MediaFiles do
      if (TvMediaKind(f) = 'v') and (AnsiIndexStr(f, FOldMedia) < 0) then
        P.SetStr('wvFile', f);
    FNewMedia := False;
  end;
  if FNewMedia and (P.Str('layout') <> 'video') then
    P.SetStr('bgMode', 'media');
  if FNewSong then
    P.SetBool('music', True);
  LoadUi;
  if FNewMedia and (P.Str('layout') = 'video') then
    Tabs.Index := TAB_LAYOUT
  else if FNewMedia or FNewSong then
    Tabs.Index := TAB_BACK;     // kéo thả vào thì thấy ngay chỗ vừa thêm
  if FNewMedia then
    Preview.ShowSlide(0);
  if Err + FSrcErr <> '' then
    Fail(Trim(Err + LineEnding + FSrcErr));
end;

{ kiểm địa chỉ + PIN (TV đã ghép thì để trống PIN); nhớ địa chỉ cho lần sau, không nhớ PIN }
function TTvView.Target: Boolean;
var
  e: string;
begin
  Result := Link.SetTarget(EAddr.Text, EPin.Text, e);
  if not Result then
    Fail(e);
end;

{ chuyển sang tShare và đưa màn hình máy này lên TV đang nhập ở đây }
procedure TTvView.CastClick(Sender: TObject);
begin
  if not Busy and Assigned(FOnCast) then
    FOnCast(Self);
end;

{ ── cập nhật app tDesKit trên TV ── }

procedure TTvView.UpdateClick(Sender: TObject);
begin
  if Busy or not Target then
    Exit;
  FApk := '';
  StartJob(@WorkUpdate, _('Đang cập nhật app trên TV'), @UpdateDone);
end;

{ bỏ dấu "x " (hết món) ở đầu các dòng }
function MenuPlain(const M: string): string;
var
  a: TStringArray;
  i: Integer;
begin
  a := StringReplace(M, #13, '', [rfReplaceAll]).Split([#10]);
  for i := 0 to High(a) do
  begin
    a[i] := Trim(a[i]);
    if AnsiStartsText('x ', a[i]) then
      a[i] := Trim(Copy(a[i], 3, MaxInt));
  end;
  Result := Trim(string.Join(#10, a));
end;

procedure TTvView.LiveClick(Sender: TObject);
var
  b: TTdkButton;
  i: Integer;
  sold: string;
begin
  if Busy or not Target then
    Exit;
  i := 0;
  for b in BLive do
    if b = Sender then
      i := b.Tag;
  TvLiveDialog(EAddr.Text, EPin.Text, sold, i);
  ShowPaired;
  // cùng một thực đơn thì giữ các món vừa báo hết, để lần gửi hồ sơ sau không đưa chúng trở lại
  if (sold <> '') and (sold <> P.Str('menu')) and (MenuPlain(sold) = MenuPlain(P.Str('menu'))) then
  begin
    P.SetStr('menu', sold);
    LoadUi;
  end;
end;

procedure TTvView.FamilyClick(Sender: TObject);
begin
  if Busy or not Target then
    Exit;
  TvFamilyDialog(EAddr.Text, EPin.Text);
  ShowPaired;
end;

{ cài app lần đầu bằng ADB: xong thì TV vừa cài thành địa chỉ đang chọn, đã ghép sẵn }
procedure TTvView.InstallClick(Sender: TObject);
var
  ok: Boolean;
begin
  if Busy then
    Exit;
  if not InstallTvDialog('', ok) then
    Exit;
  EAddr.Text := LoadTvAddr;
  EPin.Text := '';
  ShowPaired;
  if ok then
    SetStatus(_('Đã cài app và ghép với TV – bấm Gửi sang TV để hiện màn hình đang soạn.'))
  else
  begin
    SetStatus(_('Đã cài app – nhập mã PIN đang hiện trên TV rồi bấm Gửi sang TV.'));
    if EPin.CanFocus then
      EPin.SetFocus;
  end;
end;

procedure TTvView.WorkUpdate;
var
  cur, ver, apk, d, e: string;
  ask: Boolean;
begin
  FUpdMsg := '';
  FUpdPick := False;
  d := TempName('');
  ForceDirectories(d);
  try
    if not Link.AppVersionOnTv(cur, e) then
    begin
      FSrcErr := e;
      Exit;
    end;
    apk := FApk;
    if apk = '' then
    begin
      if not FetchTvApp(cur, d, ver, apk, e) then
      begin
        FUpdPick := True;
        FUpdMsg := e;
        Exit;
      end;
      if apk = '' then
      begin
        FUpdPick := True;
        FUpdMsg := Format(_('App trên TV đã là bản mới nhất (%s).'), [cur]);
        Exit;
      end;
    end;
    if Link.PushApp(apk, ver, ask, e) then
      FUpdMsg := TvUpdateResult(cur, ver, ask)
    else
      FSrcErr := e;
  finally
    TvRemoveDir(d);
  end;
end;

procedure TTvView.UpdateDone(Ok: Boolean; const Err: string);
var
  fn: string;
begin
  EndJob;
  if Err + FSrcErr <> '' then
  begin
    SetStatus(_('Chưa cập nhật được app trên TV.'));
    Fail(Trim(Err + LineEnding + FSrcErr));
    Exit;
  end;
  SetStatus(FUpdMsg);
  if not FUpdPick then
  begin
    Info(FUpdMsg);
    Exit;
  end;
  // máy không vào mạng được, hoặc muốn cài bản riêng: chọn tệp APK có sẵn
  if MessageDlg(AppName, FUpdMsg + LineEnding + LineEnding + _('Chọn tệp APK có sẵn trên máy này để gửi sang TV?'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  if AskOpen(_('App Android (*.apk)') + '|*.apk', fn) and Target then
  begin
    FApk := fn;
    StartJob(@WorkUpdate, _('Đang cập nhật app trên TV'), @UpdateDone);
  end;
end;

function TTvView.TvAddr: string;
begin
  Result := EAddr.Text;
end;

function TTvView.TvPin: string;
begin
  Result := EPin.Text;
end;

procedure TTvView.SendClick(Sender: TObject);
begin
  if Busy or not Target then
    Exit;
  FTmp := TempName('.zip');
  FSending := StartJob(@WorkSend, _('Đang gửi sang TV'), @SendDone);
end;

procedure TTvView.WorkSend;
var
  e, v: string;
begin
  try
    if not (P.SaveZip(FTmp, e) and Link.Send(FTmp, e)) then
    begin
      FSrcErr := e;
      Exit;
    end;
    // gửi xong thì cho TV chiếu thử luôn; bước này hỏng không ảnh hưởng hồ sơ đã nhận
    Link.ShowPreview(e);
    FTvInfo := Link.TvName;
    FOldApp := '';
    if (P.NeedVer <> '') and Link.AppVersionOnTv(v, e) and (CompareVersion(v, P.NeedVer) < 0) then
      FOldApp := v;
    GrabApps(e);
  finally
    SysUtils.DeleteFile(FTmp);
  end;
end;

procedure TTvView.SendDone(Ok: Boolean; const Err: string);
begin
  EndJob;
  if Err + FSrcErr <> '' then
  begin
    SetStatus(_('Chưa gửi được sang TV.'));
    LProg.Caption := _('Chưa gửi được sang TV.');
    Fail(Trim(Err + LineEnding + FSrcErr));
  end
  else
  begin
    SaveTvAddr(Copy(Link.Base, 8, 200), FTvInfo);
    EPin.Text := '';           // đã ghép – lần sau không cần
    ShowPaired;
    LoadApps;
    Relayout(nil);
    SetStatus(_('Đã gửi – TV đang chiếu thử màn hình mới.'));
    LProg.Caption := _('Đã gửi – TV đang chiếu thử màn hình mới.');
    if FOldApp <> '' then
      LProg.Caption := Format(_('Đã gửi, nhưng app trên TV là bản %s nên chưa hiện được hết các tùy chỉnh mới. Bấm "Cập nhật app TV" rồi gửi lại.'), [FOldApp]);
  end;
end;

procedure TTvView.FetchClick(Sender: TObject);
begin
  if Busy or not ReplaceOk or not Target then
    Exit;
  FTmp := TempName('.zip');
  StartJob(@WorkFetch, _('Đang lấy hồ sơ từ TV'), @FetchDone);
end;

procedure TTvView.WorkFetch;
var
  e: string;
begin
  try
    if not (Link.Fetch(FTmp, e) and P.LoadZip(FTmp, e)) then
      FSrcErr := e;
  finally
    SysUtils.DeleteFile(FTmp);
  end;
end;

procedure TTvView.FetchDone(Ok: Boolean; const Err: string);
begin
  EndJob;
  LoadUi;
  if Err + FSrcErr <> '' then
  begin
    SetStatus(_('Chưa lấy được hồ sơ từ TV.'));
    Fail(Trim(Err + LineEnding + FSrcErr));
    Exit;
  end;
  FFile := '';
  Preview.ShowSlide(0);
  SetStatus(_('Đã lấy hồ sơ từ TV – sửa xong bấm Gửi sang TV.'));
end;

{ widget bật rồi mà TV hết chỗ: nói rõ tên, để người dùng tắt bớt hoặc đổi bố cục }
procedure TTvView.ShowDropped;
var
  t, w: string;
begin
  t := '';
  for w in Preview.Dropped.Split([',']) do
    if w <> '' then
      t := t + IfThen(t = '', '', ', ') + TvWidgetName(w);
  if t <> '' then
    t := Format(IfThen(P.Str('layout') = 'board', _('Không đủ chỗ hiện: %s. Bỏ bớt widget khác.'),
      _('Không đủ chỗ hiện: %s. Bỏ bớt widget khác hoặc chọn bảng tin ba cột.')), [t]);
  if t = LDrop.Caption then
    Exit;
  LDrop.Caption := t;
  Relayout(nil);
end;

{ cập nhật dòng "TV đang kết nối" (bộ đếm giờ 200 ms – chỉ khi tTVKit đang hiện; đọc tệp / khóa khi đổi địa chỉ hoặc mỗi 5 giây) }
procedure TTvView.CurTvTick;
var
  host, pip, nm, ver, t, sig, ip: string;
  port, st: Integer;
  col: TColor;
  checkable: Boolean;
begin
  if (LCurTv = nil) or (FPing = nil) then
    Exit;
  if not IsVisible then
  begin
    TTvPing(FPing).SetTarget('', '');   // đang ở chế độ khác: không hỏi TV
    FCurSig := '';
    Exit;
  end;
  TvHostPort(EAddr.Text, host, port);
  ip := IfThen((host <> '') and (port <> TV_PORT), host + ':' + IntToStr(port), host);
  // chỉ địa chỉ IPv4 + cổng mặc định mới hỏi được /api/who – tên máy / cổng khác thì không đoán là "không trả lời"
  checkable := (host <> '') and (port = TV_PORT) and (Length(host.Split(['.'])) = 4);
  if (ip <> FCurIp) or (GetTickCount64 - FCurAt > 5000) then
  begin
    FCurIp := ip;
    FCurAt := GetTickCount64;
    FCurPaired := (ip <> '') and Link.Paired(ip);
    FCurName := TvNameOf(ip);
    if FCurPaired then FCurWant := TvPairedId(ip) else FCurWant := '';
  end;
  if checkable then
    TTvPing(FPing).SetTarget(host, FCurWant)
  else
    TTvPing(FPing).SetTarget('', '');
  TTvPing(FPing).Get(pip, nm, ver, st);
  if nm = '' then
    nm := FCurName;
  if ip = '' then
  begin
    t := _('Chưa chọn TV');
    col := ClrMuted;
  end
  else
  begin
    t := IfThen(nm <> '', nm + ' · ' + ip, ip);   {noi18n}
    if not checkable then
    begin
      if FCurPaired then
        t := t + ' · ' + _('đã ghép');
      col := ClrMuted;
    end
    else
      case st of
        1:
          if FCurPaired then
          begin
            t := Format(_('Đang kết nối: %s'), [t]) + ' · ' + _('đã ghép');
            col := ClrOk;
          end
          else
          begin
            t := Format(_('TV sẵn sàng: %s'), [t]) + ' · ' + _('chưa ghép – nhập mã PIN hiện trên TV');
            col := ClrWarn;
          end;
        2:
          begin
            t := Format(_('%s – TV không trả lời (chưa mở app tDesKit trên TV / khác mạng?)'), [t]);
            col := ClrDanger;
          end;
        3:
          begin
            t := Format(_('%s – đây là TV khác với TV đã ghép (địa chỉ đã đổi chủ) – nhập mã PIN để ghép TV này'), [t]);
            col := ClrDanger;
          end;
      else
        begin
          t := Format(_('%s – đang kiểm tra…'), [t]);
          col := ClrMuted;
        end;
      end;
  end;
  sig := t + '|' + IntToStr(col) + '|' + BoolToStr(FLowSend, True);
  if sig = FCurSig then
    Exit;
  FCurSig := sig;
  LCurTv.Hint := t + IfThen(ver <> '', LineEnding + _('App trên TV:') + ' ' + ver, '') + LineEnding + _('Bấm để kiểm tra lại ngay');
  // chật: tên + một chữ trạng thái (màu chấm nói phần còn lại; câu đầy đủ ở chú thích)
  if FLowSend and (ip <> '') then
  begin
    t := IfThen(nm <> '', nm, ip);   // địa chỉ đã có trong ô nhập ngay dưới
    if checkable then
      case st of
        1: if not FCurPaired then t := t + ' · ' + _('chưa ghép');
        2: t := t + ' · ' + _('không trả lời');
        3: t := t + ' · ' + _('TV khác');
      else
        t := t + ' …';   {noi18n}
      end;
  end;
  LCurTv.Caption := t;
  if checkable and (st in [2, 3]) then LCurTv.Font.Color := ClrDanger else LCurTv.Font.Color := ClrInk;
  DotTv.Brush.Color := col;
end;

procedure TTvView.CurTvClick(Sender: TObject);
begin
  FCurAt := 0;
  FCurSig := '';
  if FPing <> nil then
    TTvPing(FPing).Recheck;
end;

procedure TTvView.ProgTick(Sender: TObject);
begin
  CurTvTick;
  ShowDropped;
  if FSending and Busy then
    LProg.Caption := Format(_('Đang gửi sang TV: %d%%'), [Link.Percent]);
end;

{ ───────── TModeView ───────── }

function TTvView.Accepts(const FN: string): Boolean;
begin
  Result := (LowerCase(ExtractFileExt(FN)) = '.zip') or (TvMediaKind(FN) <> #0) or TvIsSong(FN);
end;

procedure TTvView.OpenFile(const FN: string);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    L.Add(FN);
    OpenFiles(L);
  finally
    L.Free;
  end;
end;

procedure TTvView.OpenFiles(Files: TStrings);
var
  i: Integer;
  L: TStringList;
begin
  for i := 0 to Files.Count - 1 do
    if LowerCase(ExtractFileExt(Files[i])) = '.zip' then
    begin
      OpenProfile(Files[i]);
      Exit;
    end;
  L := TStringList.Create;
  try
    for i := 0 to Files.Count - 1 do
      if (TvMediaKind(Files[i]) <> #0) or TvIsSong(Files[i]) then
        L.Add(Files[i]);
    if L.Count > 0 then
      AddFiles(L);
  finally
    L.Free;
  end;
end;

function TTvView.HandleKey(Key: Word; Shift: TShiftState): Boolean;
begin
  Result := True;
  if (Key = VK_S) and (Shift = [ssCtrl]) then
    SaveClick(nil)
  else if (Key = VK_O) and (Shift = [ssCtrl]) then
    OpenClick(nil)
  else
    Result := inherited HandleKey(Key, Shift);
end;

function TTvView.CanLeave: Boolean;
begin
  // bản nháp tự lưu – đóng app không mất gì, chỉ hỏi khi đang gửi / nhận dở
  if not Busy then
    Exit(True);
  Result := MessageDlg(AppName, _('Đang có việc chạy. Dừng việc đó và rời chế độ này?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes;
  if Result then
  begin
    Link.Cancel;
    CancelJob;
    EndJob;
  end;
end;

end.

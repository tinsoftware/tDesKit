{ tDesKit – lõi thẻ tTVKit: soạn màn hình chờ thương hiệu cho Android TV / Google TV chạy app tTVKit.
  - TTvProfile: hồ sơ .zip của tTVKit (config.json + logo.png + media/) – bản nháp nằm trong một thư mục, sửa tới đâu ghi tới đó.
    Khoá JSON, giá trị mặc định và giới hạn khớp Config.kt của tTVKit; khoá lạ (VD homeApps) giữ nguyên.
  - TRaster: ảnh BGRA trong bộ nhớ + thu nhỏ, đọc JPEG / PNG / BMP, xoay theo EXIF.
  - Âm lịch, khung giờ thông báo, mã QR (byte mode, mức M).
  - TTvLink: gọi trang tùy chỉnh của tTVKit trong mạng nội bộ (mã PIN → token). Chỉ http trong LAN, như tTVKit.
  Không phụ thuộc LCL. }
unit tdk_tvcore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, fpjson, tdk_tvdecor;

type
  TRaster = record
    W, H: Integer;
    Turned: Boolean;            // đã xoay theo EXIF lúc đọc
    Px: array of LongWord;      // $AARRGGBB (bộ nhớ B G R A)
  end;

  TLunarDay = record
    Day, Month, Year: Integer;
    Leap: Boolean;
  end;

  TQrMatrix = array of array of Boolean;

  { TTvProfile }

  TTvProfile = class
  private
    FDir: string;
    FJson: TJSONObject;
    FRev: Integer;
    FView: Boolean;            // bản sao chỉ để vẽ – không ghi đĩa
    procedure Normalize;
    procedure WriteJson;
    procedure Changed;
    procedure Touch;
  public
    constructor Create(const ADir: string);
    { bản sao trong bộ nhớ để vẽ hình thu nhỏ: dùng chung logo, ảnh với Src, sửa gì cũng không ghi ra đĩa }
    constructor CreateView(Src: TTvProfile);
    destructor Destroy; override;
    procedure Clear;
    { đọc hồ sơ .zip – hỏng thì giữ nguyên bản đang có, trả về lý do }
    function LoadZip(const FN: string; out Err: string): Boolean;
    function SaveZip(const FN: string; out Err: string): Boolean;
    function Str(const K: string): string;
    function Int(const K: string): Integer;
    function Num(const K: string): Double;
    function Bool(const K: string): Boolean;
    procedure SetStr(const K, V: string);
    procedure SetInt(const K: string; V: Integer);
    procedure SetNum(const K: string; V: Double);
    procedure SetBool(const K: string; V: Boolean);
    function NoticeCount: Integer;
    { lịch phát: mỗi dòng có show (occ: / pre: / lay:), from, to, days, d1, d2 }
    function RuleCount: Integer;
    function RuleStr(I: Integer; const K: string): string;
    procedure SetRule(I: Integer; const K, V: string);
    procedure AddRule(const AShow: string);
    procedure DelRule(I: Integer);
    procedure MoveRule(I, Dir: Integer);
    function Notice(I: Integer): TJSONObject;
    procedure NoticeAdd(const AText: string);
    procedure NoticeDelete(I: Integer);
    procedure NoticeSet(I: Integer; const K, V: string);
    { thông báo đang trong khung giờ lúc T }
    function ActiveNotices(T: TDateTime): TStringArray;
    function MediaDir: string;
    { bản nháp có khớp hồ sơ .zip đã mở / lưu gần nhất không – nhớ qua lần mở app sau }
    function Saved: Boolean;
    procedure MarkSaved;
    function LogoFile: string;
    function HasLogo: Boolean;
    { nhạc nền: tệp nhạc của người dùng, TV phát lần lượt rồi lặp lại }
    function MusicDir: string;
    function Songs: TStringArray;
    function AddSong(const Src: string; out Err: string): Boolean;
    procedure DeleteSong(const Name: string);
    { mẫu dịp lễ; Id rỗng = bỏ mẫu, về đúng màn hình trước khi dùng mẫu }
    procedure SetOccasion(const Id: string);
    { mã video YouTube đang dùng cho bố cục video; '' = phát tệp }
    function YoutubeId: string;
    { ảnh / video làm nền đúng như TV chọn }
    function BackFiles: TStringArray;
    function MediaFiles: TStringArray;        // tên tệp, theo thứ tự TV sẽ chiếu
    { thêm ảnh / video: ảnh quá 4K thì thu lại, xoay đúng chiều. Chạy được trong luồng nền. }
    function AddMedia(const Src: string; out Err: string): Boolean;
    procedure DeleteMedia(const Name: string);
    function SetLogo(const Src: string; out Err: string): Boolean;
    procedure DeleteLogo;
    { nội dung mã QR trên màn hình; '' = không hiện }
    function QrText: string;
    { widget đang bật, theo thứ tự hiện }
    function HasWidget(const Id: string): Boolean;
    procedure SetWidget(const Id: string; V: Boolean);
    function WidgetIds: TStringArray;           // theo thứ tự hiện
    procedure MoveWidget(I, Delta: Integer);
    { widget tự đặt chỗ: góc trái trên theo khung 1920 × 1080, cỡ theo % }
    function HasBox(const Id: string): Boolean;
    function BoxCount: Integer;
    procedure SetBox(const Id: string; X, Y, Pct: Integer);
    { chỗ tự đặt của một ô; nil = để tự động }
    function Box(const Id: string): TJSONObject;
    procedure DelBox(const Id: string);         // '' = tất cả
    function WidgetVideo: Boolean;              // widget Video đang hiện
    procedure ApplyPreset(I: Integer);
    { app hiện trên TV, theo thứ tự chọn (tên gói Android) }
    function Apps: TStringArray;
    procedure SetApps(const A: TStringArray);
    { bộ màu mẫu }
    procedure ApplyTheme(I: Integer);
    function ThemeIndex: Integer;
    function SoftColor: LongWord;
    { bản app TV thấp nhất hiện đủ các tùy chỉnh đang dùng; '' = bản nào cũng được }
    function NeedVer: string;
    { bố cục mẫu đang khớp; -1 = tự chỉnh }
    function PresetIndex: Integer;
    property Json: TJSONObject read FJson;    // chỉ đọc
    property Dir: string read FDir;
    property Rev: Integer read FRev;          // tăng mỗi lần đổi – khung xem trước dựa vào đây để vẽ lại
  end;

  { TTvLink }

  TTvLink = class
  private
    FBase, FPin, FToken: string;
    FFromStore: Boolean;       // FToken lấy từ khóa ghép đã lưu
    FStop, FMoved: Boolean;
    FMovedTo, FFam, FErrName: string;
    FSent, FTotal: Int64;
    FCur: TObject;             // yêu cầu HTTP đang chạy – Cancel dừng nó (dưới GLinkLock)
    FRespCap: Int64;           // nhận tối đa (thiết bị lạ trong mạng trả về vô tận không làm đầy RAM / đĩa)
    procedure OnRecv(Sender: TObject; const ContentLength, CurrentPos: Int64);
    function Stopped: Boolean;
    function Call(const Method, Path: string; Body, Resp: TStream; out Err: string): Integer;
    function PairKey: string;
    procedure DropToken;
    function EnsureLogin(out Err: string): Boolean;
    function Relocate: Boolean;
    function Ask(const Method, Path: string; Body, Resp: TStream; out Err: string): Boolean;
  public
    { Addr: IP, IP:cổng hoặc cả link trong mã QR (http://…:8765/#123456). False nếu sai dạng. }
    function SetTarget(const Addr, Pin: string; out Err: string): Boolean;
    function Send(const ZipFile: string; out Err: string): Boolean;
    function Fetch(const ZipFile: string; out Err: string): Boolean;
    function ShowPreview(out Err: string): Boolean;
    { hỏi / ra lệnh cho phần sự kiện trên TV; Code = 404: app TV bản cũ }
    function AskJson(const Method, Path, Body: string; out O: TJSONObject; out Code: Integer; out Err: string): Boolean;
    { như AskJson, gửi kèm tệp (ảnh của tin nhắn); Body = nil: không có tệp }
    function AskRaw(const Method, Path: string; Body: TStream; out O: TJSONObject; out Code: Integer; out Err: string): Boolean;
    { khóa của bố mẹ (phần Giờ xem TV), TV trả về khi nhập đúng mã 4 số; lưu cùng chỗ với khóa ghép }
    procedure SetFam(const Key: string);
    function Photo(Id: Integer; Resp: TStream; out Err: string): Boolean;
    { bảo TV vào xem trình chiếu của máy này. Host rỗng = TV nối ngược về địa chỉ nó thấy máy này gọi tới. Mã tham gia được
      mã hóa bằng khóa công khai của TV. Chờ tới khi TV lên hình; False nếu TV báo lỗi. }
    function CastShare(const Host: string; Port: Integer; const Code, Fp: string; out Err: string): Boolean;
    { cập nhật app trên TV: bản đang chạy; gửi tệp APK rồi chờ TV cài. Asking = TV đang hiện hộp hỏi, cần bấm trên TV. }
    function AppVersionOnTv(out Ver: string; out Err: string): Boolean;
    { tên TV (app TV từ 0.5.0) và các app cài trên TV: mỗi dòng "tên gói<Tab>tên app" }
    function TvName: string;
    function AppsOnTv(L: TStrings; out Err: string): Boolean;
    { TV ở địa chỉ này đã ghép – không cần PIN }
    function Paired(const Addr: string): Boolean;
    function PushApp(const Apk: string; out NewVer: string; out Asking: Boolean; out Err: string): Boolean;
    { dừng việc đang chạy (gọi từ luồng khác); SetTarget cho chạy lại }
    procedure Cancel;
    function Percent: Integer;
    property Base: string read FBase;
    property ErrName: string read FErrName;   // tên lỗi TV báo ở lần hỏi vừa rồi, VD overlay, nopin
    property MovedTo: string read FMovedTo;   // địa chỉ mới của TV vừa tìm lại được; '' = không đổi
  end;

const
  TV_PORT = 8765;
  TV_SONG_EXT = '.mp3 .m4a .aac .ogg .opus .flac .wav';
  TV_IMG_EXT = '.jpg .jpeg .png .webp';
  TV_CAN: array[0..9] of string = ('Giáp', 'Ất', 'Bính', 'Đinh', 'Mậu', 'Kỷ', 'Canh', 'Tân', 'Nhâm', 'Quý');   {noi18n}
  TV_CHI: array[0..11] of string = ('Tý', 'Sửu', 'Dần', 'Mão', 'Thìn', 'Tỵ', 'Ngọ', 'Mùi', 'Thân', 'Dậu', 'Tuất', 'Hợi');   {noi18n}
  TV_VID_EXT = '.mp4 .webm .mkv .mov .m4v';

function TvMediaKind(const FN: string): Char;      // 'i' ảnh, 'v' video, #0 không nhận
{ tên tệp an toàn, cùng quy tắc với tTVKit; '' nếu không phải ảnh / video }
function TvIsSong(const FN: string): Boolean;
function TvSafeName(const FN: string; Song: Boolean = False): string;
function HexRgb(const Hex: string; Def: LongWord): LongWord;

function RasterNew(W, H: Integer): TRaster;
{ đọc ảnh, đã xoay theo EXIF; MinW × MinH: cỡ tối thiểu cần có (JPEG lớn được giải nén thu nhỏ sẵn). WebP: không đọc được }
function RasterLoad(const FN: string; MinW, MinH: Integer; out R: TRaster; out Err: string): Boolean;
function RasterScale(const R: TRaster; W, H: Integer): TRaster;
{ phủ kín W × H, cắt phần thừa ở giữa }
function RasterCover(const R: TRaster; W, H: Integer): TRaster;
procedure RasterBlend(var D: TRaster; const Src: TRaster; X, Y: Integer);
{ logo: nền trắng phía sau, bo góc (% cạnh ngắn), làm mờ (%) – khớp Ui.logo của app TV }
function RasterLogo(const R: TRaster; Round_, Fade: Integer; Plate: Boolean): TRaster;
procedure RasterFill(var D: TRaster; X, Y, W, H, Radius: Integer; Argb: LongWord);
{ ảnh gửi kèm tin nhắn: thu còn tối đa 1920 điểm, lưu JPEG ở Dest }
function TvPhotoJpeg(const Src, Dest: string; out Err: string): Boolean;
{ tô đa giác khử răng cưa, chẵn lẻ khi có nhiều đường; tọa độ nhân K rồi cộng OX, OY }
procedure RasterPoly(var D: TRaster; const P: array of TTvPts; OX, OY, K: Double; Argb: LongWord);

{ số ngày Julius; tiết khí của ngày (0 = Xuân phân) }
function TvJulian(D, M, Y: Integer): Integer;
function TvTerm(Jd: Integer): Integer;
function LunarOf(D, M, Y: Integer): TLunarDay;
function TvDateText(T: TDateTime; const Lang: string): string;
function TvLunarText(T: TDateTime; const Lang: string): string;
function TvClockText(T: TDateTime; H24: Boolean; Sec: Boolean = False): string;
function NoticeActive(const AFrom, ATo, Days: string; Minute, Weekday: Integer): Boolean;
{ nội dung mã QR kết nối Wi-Fi; '' nếu chưa có tên mạng }
function TvWifiText(const Ssid, Pass: string): string;
function QrEncode(const S: string): TQrMatrix;       // rỗng nếu chữ quá dài

{ xóa thư mục nháp do TTvProfile tạo (chỉ các tệp bên trong nó) }
procedure TvRemoveDir(const D: string);

{ tải bản app TV mới nhất (Release của kho tTVKit) về Dir nếu mới hơn Cur. Ver = bản mới nhất; Apk = '' khi Cur đã mới nhất.
  False nếu không hỏi / tải được. }
function FetchTvApp(const Cur, Dir: string; out Ver, Apk, Err: string): Boolean;
function TvUpdateResult(const OldVer, NewVer: string; Asking: Boolean): string;
{ địa chỉ TV dùng gần nhất – chung cho thẻ tTVKit và tShare }
function LoadTvAddr: string;
{ tên đã nhớ của TV ở địa chỉ này ('' nếu chưa biết) – để hiện "TV phòng khách" thay vì chỉ địa chỉ IP }
function TvNameOf(const Addr: string): string;
{ ô địa chỉ TV như TTvLink.SetTarget hiểu: bỏ http://, #PIN, /đường dẫn; tách cổng (mặc định 8765) }
procedure TvHostPort(const Addr: string; out Host: string; out Port: Integer);
{ mã nhận diện (/api/who "id") của TV đã ghép ở địa chỉ này – '' nếu chưa ghép; để biết TV trả lời có đúng là TV đã ghép }
function TvPairedId(const Addr: string): string;
{ "TV phòng khách · 192.168.1.20" (chưa biết tên → chỉ địa chỉ) – tiêu đề cửa sổ làm việc với một TV }
function TvLabelOf(const Addr: string): string;
procedure SaveTvAddr(const Addr: string; const Name: string = '');
{ các TV đã dùng, mới nhất trước: mỗi dòng "địa chỉ<Tab>tên TV" }
procedure LoadTvList(L: TStrings);
{ địa chỉ IP các TV đã nhớ }
function SavedTvIps: TStringArray;
procedure ForgetTv(const Addr: string);
{ lưu khóa ghép lấy qua ADB lúc cài app }
procedure SaveTvPair(const Addr, Token: string);
{ '' nếu mọi phép thử đúng. Golden: tệp kết quả mẫu của widget (tests/tv-widgets.txt), '' = bỏ qua }
function TvSelfTest(const Golden: string = ''; const Decor: string = ''; const Occ: string = ''): string;

implementation

uses
  StrUtils, DateUtils, SyncObjs, jsonparser, zstream, zipper, fphttpclient, FPImage, FPReadJPEG, FPReadPNG, FPReadBMP, FPWriteJPEG, FPWritePNG,
  tdk_i18n, tdk_brand, tdk_sys, tdk_media, tdk_update, tdk_crypto, tdk_x25519, tdk_proto, tdk_tvwidget, tdk_tvoccasion, tdk_tvfind;

var
  GLinkLock: SyncObjs.TCriticalSection;   // bảo vệ TTvLink.FCur (Cancel gọi từ giao diện, yêu cầu chạy ở luồng nền)

function TvCleanName(const T: string): string; forward;
function TvTokenOk(const T: string): Boolean; forward;

const
  MAX_W = 3840;
  MAX_H = 2160;
  MAX_PROFILE = Int64(2000000000);

function InExt(const FN, List: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  Result := (e <> '') and (Pos(' ' + e + ' ', ' ' + List + ' ') > 0);
end;

function TvMediaKind(const FN: string): Char;
begin
  if InExt(FN, TV_IMG_EXT) then
    Result := 'i'
  else if InExt(FN, TV_VID_EXT) then
    Result := 'v'
  else
    Result := #0;
end;

function TvIsSong(const FN: string): Boolean;
begin
  Result := InExt(FN, TV_SONG_EXT);
end;

function TvSafeName(const FN: string; Song: Boolean): string;
var
  i, n: Integer;
  b, e: string;
begin
  b := FN;
  for i := Length(b) downto 1 do
    if b[i] in ['/', '\'] then
    begin
      b := Copy(b, i + 1, MaxInt);
      Break;
    end;
  for i := 1 to Length(b) do
    if (b[i] < #128) and not (b[i] in ['a'..'z', 'A'..'Z', '0'..'9', '.', '_', '-', ' ']) then
      b[i] := '_';
  while (b <> '') and (b[1] in ['.', ' ']) do
    Delete(b, 1, 1);
  e := ExtractFileExt(b);
  // cắt phần tên, không cắt giữa một chữ UTF-8 – tTVKit giữ tối đa 100 ký tự
  n := 90 - Length(e);
  if Length(b) - Length(e) > n then
  begin
    while (n > 1) and (Ord(b[n + 1]) and $C0 = $80) do
      Dec(n);
    b := Copy(b, 1, n) + e;
  end;
  if (Song and not TvIsSong(b)) or (not Song and (TvMediaKind(b) = #0)) or (Trim(ChangeFileExt(b, '')) = '') then
    b := '';
  Result := b;
end;

function HexRgb(const Hex: string; Def: LongWord): LongWord;
var
  v: LongInt;
begin
  Result := Def;
  if (Length(Hex) = 7) and (Hex[1] = '#') and TryStrToInt('$' + Copy(Hex, 2, 6), v) then
    Result := LongWord(v);
end;

{ ───────── ảnh ───────── }

function RasterNew(W, H: Integer): TRaster;
begin
  Result.W := Max(1, W);
  Result.H := Max(1, H);
  Result.Turned := False;
  Result.Px := nil;
  SetLength(Result.Px, Result.W * Result.H);
end;

function BE16(P: PByte): Integer; inline;
begin
  Result := P[0] shl 8 or P[1];
end;

{ hướng chụp trong EXIF (1..8) – ảnh điện thoại thường lưu nằm ngang kèm số này }
function ExifOrientation(St: TStream): Integer;
var
  b: array of Byte;
  n, i, len, tiff, ifd, cnt, k: Integer;
  le: Boolean;

  function R16(O: Integer): Integer;
  begin
    if (O < 0) or (O + 1 >= n) then
      Exit(0);
    if le then
      Result := b[O] or b[O + 1] shl 8
    else
      Result := b[O] shl 8 or b[O + 1];
  end;

begin
  Result := 1;
  b := nil;
  SetLength(b, Min(St.Size, 262144));
  St.Position := 0;
  n := St.Read(b[0], Length(b));
  St.Position := 0;
  i := 2;
  while (i + 4 < n) and (b[i] = $FF) and (b[i + 1] <> $DA) do
  begin
    len := BE16(@b[i + 2]);
    if (b[i + 1] = $E1) and (i + 18 < n) and (b[i + 4] = Ord('E')) and (b[i + 5] = Ord('x')) and (b[i + 6] = Ord('i')) then
    begin
      tiff := i + 10;
      le := b[tiff] = Ord('I');
      // độ dời của IFD0 – luôn nhỏ, chỉ cần 16 bit thấp
      ifd := tiff + IfThen(le, R16(tiff + 4), R16(tiff + 6));
      cnt := R16(ifd);
      for k := 0 to Min(cnt, 200) - 1 do
        if R16(ifd + 2 + k * 12) = $0112 then
        begin
          Result := R16(ifd + 2 + k * 12 + 8);
          if (Result < 1) or (Result > 8) then
            Result := 1;
          Exit;
        end;
      Exit;
    end;
    i := i + 2 + Max(2, len);
  end;
end;

function RasterOrient(const R: TRaster; O: Integer): TRaster;
var
  x, y, sx, sy: Integer;
begin
  if O <= 1 then
    Exit(R);
  if O >= 5 then
    Result := RasterNew(R.H, R.W)
  else
    Result := RasterNew(R.W, R.H);
  for y := 0 to Result.H - 1 do
    for x := 0 to Result.W - 1 do
    begin
      case O of
        2: begin sx := R.W - 1 - x; sy := y; end;
        3: begin sx := R.W - 1 - x; sy := R.H - 1 - y; end;
        4: begin sx := x; sy := R.H - 1 - y; end;
        5: begin sx := y; sy := x; end;
        6: begin sx := y; sy := R.H - 1 - x; end;
        7: begin sx := R.W - 1 - y; sy := R.H - 1 - x; end;
      else
        begin sx := R.W - 1 - y; sy := x; end;
      end;
      Result.Px[y * Result.W + x] := R.Px[sy * R.W + sx];
    end;
end;

function RasterLoad(const FN: string; MinW, MinH: Integer; out R: TRaster; out Err: string): Boolean;
var
  st: TMemoryStream;
  rd: TFPCustomImageReader;
  img: TFPMemoryImage;
  sz: TPoint;
  o, x, y, k: Integer;
  c: TFPColor;
  sig: array[0..3] of Byte;
begin
  Result := False;
  Err := '';
  R.W := 0;
  R.H := 0;
  R.Px := nil;
  st := TMemoryStream.Create;
  rd := nil;
  img := nil;
  try
    try
      st.LoadFromFile(FN);
      FillChar(sig, SizeOf(sig), 0);
      st.Read(sig, 4);
      st.Position := 0;
      o := 1;
      // theo nội dung, không theo đuôi: nhiều ảnh .png thật ra là JPEG
      if (sig[0] = $FF) and (sig[1] = $D8) then
      begin
        sz := TFPReaderJPEG.ImageSize(st);
        o := ExifOrientation(st);
        rd := TFPReaderJPEG.Create;
        if o >= 5 then
        begin
          k := MinW; MinW := MinH; MinH := k;
        end;
        k := 0;
        while (k < 3) and (MinW > 0) and (sz.X shr (k + 1) >= MinW) and (sz.Y shr (k + 1) >= MinH) do
          Inc(k);
        TFPReaderJPEG(rd).Scale := TJPEGScale(k);
        sz.X := sz.X shr k;
        sz.Y := sz.Y shr k;
      end
      else if (sig[0] = $89) and (sig[1] = $50) then
      begin
        sz := TFPReaderPNG.ImageSize(st);
        rd := TFPReaderPNG.Create;
      end
      else if (sig[0] = $42) and (sig[1] = $4D) then
      begin
        sz := TFPReaderBMP.ImageSize(st);
        rd := TFPReaderBMP.Create;
      end
      else
      begin
        Err := Format(_('Không đọc được ảnh %s – dùng JPG hoặc PNG.'), [ExtractFileName(FN)]);
        Exit;
      end;
      if Int64(sz.X) * sz.Y > 60000000 then
      begin
        Err := Format(_('Ảnh %s quá lớn – thu nhỏ dưới 60 triệu điểm ảnh rồi thêm lại.'), [ExtractFileName(FN)]);
        Exit;
      end;
      st.Position := 0;
      img := TFPMemoryImage.Create(0, 0);
      img.LoadFromStream(st, rd);
      R := RasterNew(img.Width, img.Height);
      for y := 0 to img.Height - 1 do
        for x := 0 to img.Width - 1 do
        begin
          c := img.Colors[x, y];
          R.Px[y * R.W + x] := LongWord(c.alpha shr 8) shl 24 or LongWord(c.red shr 8) shl 16 or
            LongWord(c.green shr 8) shl 8 or LongWord(c.blue shr 8);
        end;
      R := RasterOrient(R, o);
      R.Turned := o > 1;
      Result := True;
    except
      on E: Exception do
        Err := Format(_('Không đọc được ảnh %s – dùng JPG hoặc PNG.'), [ExtractFileName(FN)]) + LineEnding + E.Message;
    end;
  finally
    img.Free;
    rd.Free;
    st.Free;
  end;
end;

{ thu / phóng theo diện tích (trung bình có trọng số), tính cả độ trong suốt để viền logo không bị sẫm }
function RasterScale(const R: TRaster; W, H: Integer): TRaster;
type
  TSpan = record
    First: Integer;
    Wt: array of Single;
  end;
  TSpans = array of TSpan;

  function Spans(Src, Dst: Integer): TSpans;
  var
    i, k, a, b: Integer;
    f, x0, x1, t: Double;
  begin
    Result := nil;
    SetLength(Result, Dst);
    f := Src / Dst;
    for i := 0 to Dst - 1 do
    begin
      if f >= 1 then
      begin
        x0 := i * f;
        x1 := (i + 1) * f;
        a := Min(Src - 1, Trunc(x0));
        b := Min(Src - 1, Ceil(x1) - 1);
        if b < a then
          b := a;
        SetLength(Result[i].Wt, b - a + 1);
        t := 0;
        for k := a to b do
        begin
          Result[i].Wt[k - a] := Max(1e-6, Min(x1, k + 1) - Max(x0, k));
          t := t + Result[i].Wt[k - a];
        end;
        for k := 0 to b - a do
          Result[i].Wt[k] := Result[i].Wt[k] / t;
      end
      else
      begin
        x0 := EnsureRange((i + 0.5) * f - 0.5, 0, Src - 1);
        a := Min(Trunc(x0), Max(0, Src - 2));
        SetLength(Result[i].Wt, Min(2, Src));
        if Src = 1 then
          Result[i].Wt[0] := 1
        else
        begin
          Result[i].Wt[1] := x0 - a;
          Result[i].Wt[0] := 1 - (x0 - a);
        end;
      end;
      Result[i].First := a;
    end;
  end;

var
  sx, sy: TSpans;
  x, y, k, q: Integer;
  p: LongWord;
  t: array of Single;          // hàng trung gian: A, R*A, G*A, B*A
  a, wa, wt: Single;
  acc: array[0..3] of Single;
begin
  Result := RasterNew(W, H);
  if (R.W = Result.W) and (R.H = Result.H) then
  begin
    Result.Px := Copy(R.Px);
    Exit;
  end;
  if (R.W < 1) or (R.H < 1) then
    Exit;
  sx := Spans(R.W, Result.W);
  sy := Spans(R.H, Result.H);
  t := nil;
  SetLength(t, Result.W * R.H * 4);
  for y := 0 to R.H - 1 do
    for x := 0 to Result.W - 1 do
    begin
      acc[0] := 0; acc[1] := 0; acc[2] := 0; acc[3] := 0;
      for k := 0 to High(sx[x].Wt) do
      begin
        p := R.Px[y * R.W + sx[x].First + k];
        wt := sx[x].Wt[k];
        wa := wt * (p shr 24);
        acc[0] := acc[0] + wa;
        acc[1] := acc[1] + wa * (p shr 16 and 255);
        acc[2] := acc[2] + wa * (p shr 8 and 255);
        acc[3] := acc[3] + wa * (p and 255);
      end;
      q := (y * Result.W + x) * 4;
      t[q] := acc[0]; t[q + 1] := acc[1]; t[q + 2] := acc[2]; t[q + 3] := acc[3];
    end;
  for y := 0 to Result.H - 1 do
    for x := 0 to Result.W - 1 do
    begin
      acc[0] := 0; acc[1] := 0; acc[2] := 0; acc[3] := 0;
      for k := 0 to High(sy[y].Wt) do
      begin
        q := ((sy[y].First + k) * Result.W + x) * 4;
        wt := sy[y].Wt[k];
        acc[0] := acc[0] + wt * t[q];
        acc[1] := acc[1] + wt * t[q + 1];
        acc[2] := acc[2] + wt * t[q + 2];
        acc[3] := acc[3] + wt * t[q + 3];
      end;
      a := acc[0];
      if a > 0.01 then
        Result.Px[y * Result.W + x] := LongWord(EnsureRange(Round(a), 0, 255)) shl 24 or
          LongWord(EnsureRange(Round(acc[1] / a), 0, 255)) shl 16 or
          LongWord(EnsureRange(Round(acc[2] / a), 0, 255)) shl 8 or LongWord(EnsureRange(Round(acc[3] / a), 0, 255));
    end;
end;

function RasterCover(const R: TRaster; W, H: Integer): TRaster;
var
  f: Double;
  t: TRaster;
  y, ox, oy: Integer;
begin
  f := Max(W / R.W, H / R.H);
  t := RasterScale(R, Max(W, Round(R.W * f)), Max(H, Round(R.H * f)));
  Result := RasterNew(W, H);
  ox := (t.W - W) div 2;
  oy := (t.H - H) div 2;
  for y := 0 to H - 1 do
    Move(t.Px[(y + oy) * t.W + ox], Result.Px[y * W], W * 4);
end;

function Mix(D, S: LongWord): LongWord; inline;
var
  a, i: LongWord;
begin
  a := S shr 24;
  i := 255 - a;
  Result := $FF000000 or
    (((S shr 16 and 255) * a + (D shr 16 and 255) * i + 127) div 255) shl 16 or
    (((S shr 8 and 255) * a + (D shr 8 and 255) * i + 127) div 255) shl 8 or
    (((S and 255) * a + (D and 255) * i + 127) div 255);
end;

procedure RasterBlend(var D: TRaster; const Src: TRaster; X, Y: Integer);
var
  i, j: Integer;
begin
  for j := Max(0, -Y) to Min(Src.H, D.H - Y) - 1 do
    for i := Max(0, -X) to Min(Src.W, D.W - X) - 1 do
      D.Px[(Y + j) * D.W + X + i] := Mix(D.Px[(Y + j) * D.W + X + i], Src.Px[j * Src.W + i]);
end;

procedure RasterFill(var D: TRaster; X, Y, W, H, Radius: Integer; Argb: LongWord);
var
  i, j: Integer;
  dx, dy, e: Double;
  c: LongWord;
begin
  Radius := Min(Radius, Min(W, H) div 2);
  for j := Max(0, -Y) to Min(H, D.H - Y) - 1 do
    for i := Max(0, -X) to Min(W, D.W - X) - 1 do
    begin
      c := Argb;
      dx := Max(0, Max(Radius - i - 0.5, i + 0.5 - (W - Radius)));
      dy := Max(0, Max(Radius - j - 0.5, j + 0.5 - (H - Radius)));
      if (dx > 0) and (dy > 0) then
      begin
        e := Radius - Sqrt(dx * dx + dy * dy) + 0.5;
        if e <= 0 then
          Continue;
        if e < 1 then
          c := (c and $FFFFFF) or LongWord(Round((c shr 24) * e)) shl 24;
      end;
      D.Px[(Y + j) * D.W + X + i] := Mix(D.Px[(Y + j) * D.W + X + i], c);
    end;
end;

function RasterLogo(const R: TRaster; Round_, Fade: Integer; Plate: Boolean): TRaster;
var
  i, j, pad: Integer;
  rad, dx, dy, e: Double;
  c: LongWord;
begin
  Result := R;
  if (R.W <= 0) or (Round_ = 0) and (Fade = 0) and not Plate then
    Exit;
  pad := 0;
  if Plate then
    pad := Round(Min(R.W, R.H) * 0.14);
  Result := RasterNew(R.W + 2 * pad, R.H + 2 * pad);
  if Plate then
    RasterFill(Result, 0, 0, Result.W, Result.H, 0, $FFFFFFFF);
  for j := 0 to R.H - 1 do
    for i := 0 to R.W - 1 do
      if Plate then
        Result.Px[(j + pad) * Result.W + i + pad] := Mix($FFFFFFFF, R.Px[j * R.W + i])
      else
        Result.Px[j * R.W + i] := R.Px[j * R.W + i];
  rad := Min(Result.W, Result.H) * Round_ / 100;
  for j := 0 to Result.H - 1 do
    for i := 0 to Result.W - 1 do
    begin
      e := 1;
      dx := Max(0, Max(rad - i - 0.5, i + 0.5 - (Result.W - rad)));
      dy := Max(0, Max(rad - j - 0.5, j + 0.5 - (Result.H - rad)));
      if (dx > 0) and (dy > 0) then
        e := EnsureRange(rad - Sqrt(dx * dx + dy * dy) + 0.5, 0, 1);
      c := Result.Px[j * Result.W + i];
      Result.Px[j * Result.W + i] := (c and $FFFFFF) or LongWord(Round((c shr 24) * e * (100 - Fade) / 100)) shl 24;
    end;
end;

procedure RasterPoly(var D: TRaster; const P: array of TTvPts; OX, OY, K: Double; Argb: LongWord);
const
  SUB = 4;
var
  y, y0, y1, sy, i, j, n, m, x, xa, xb, a: Integer;
  lo, hi, yy, ax, ay, bx, by, xl, xr, t: Double;
  xs: array of Double;
  cov: array of Double;
begin
  lo := 1e9;
  hi := -1e9;
  m := 0;
  for i := 0 to High(P) do
  begin
    m := m + Length(P[i]) div 2;
    for j := 0 to Length(P[i]) div 2 - 1 do
    begin
      lo := Min(lo, P[i][j * 2 + 1] * K + OY);
      hi := Max(hi, P[i][j * 2 + 1] * K + OY);
    end;
  end;
  y0 := Max(0, Floor(lo));
  y1 := Min(D.H - 1, Floor(hi));
  xs := nil;
  cov := nil;
  SetLength(xs, m);
  SetLength(cov, D.W + 1);
  a := Argb shr 24;
  for y := y0 to y1 do
  begin
    FillChar(cov[0], Length(cov) * SizeOf(Double), 0);
    for sy := 0 to SUB - 1 do
    begin
      yy := y + (sy + 0.5) / SUB;
      n := 0;
      for i := 0 to High(P) do
      begin
        m := Length(P[i]) div 2;
        for j := 0 to m - 1 do
        begin
          ay := P[i][j * 2 + 1] * K + OY;
          by := P[i][(j + 1) mod m * 2 + 1] * K + OY;
          if (ay <= yy) = (by <= yy) then
            Continue;
          ax := P[i][j * 2] * K + OX;
          bx := P[i][(j + 1) mod m * 2] * K + OX;
          t := ax + (yy - ay) / (by - ay) * (bx - ax);
          x := n;
          while (x > 0) and (xs[x - 1] > t) do
          begin
            xs[x] := xs[x - 1];
            Dec(x);
          end;
          xs[x] := t;
          Inc(n);
        end;
      end;
      for i := 0 to n div 2 - 1 do
      begin
        xl := Max(0, xs[i * 2]);
        xr := Min(D.W, xs[i * 2 + 1]);
        if xr <= xl then
          Continue;
        xa := Floor(xl);
        xb := Min(D.W - 1, Floor(xr));
        if xa = xb then
          cov[xa] := cov[xa] + xr - xl
        else
        begin
          cov[xa] := cov[xa] + xa + 1 - xl;
          for x := xa + 1 to xb - 1 do
            cov[x] := cov[x] + 1;
          cov[xb] := cov[xb] + xr - xb;
        end;
      end;
    end;
    for x := 0 to D.W - 1 do
      if cov[x] > 0 then
      begin
        i := Round(a * Min(1, cov[x] / SUB));
        if i > 0 then
          D.Px[y * D.W + x] := Mix(D.Px[y * D.W + x], (Argb and $FFFFFF) or LongWord(i) shl 24);
      end;
  end;
end;

procedure RasterSave(const R: TRaster; const FN: string; Png: Boolean);
var
  img: TFPMemoryImage;
  wr: TFPCustomImageWriter;
  x, y: Integer;
  p: LongWord;
begin
  img := TFPMemoryImage.Create(R.W, R.H);
  if Png then
  begin
    wr := TFPWriterPNG.Create;
    TFPWriterPNG(wr).UseAlpha := True;
    TFPWriterPNG(wr).WordSized := False;
  end
  else
  begin
    wr := TFPWriterJPEG.Create;
    TFPWriterJPEG(wr).CompressionQuality := 90;
  end;
  try
    for y := 0 to R.H - 1 do
      for x := 0 to R.W - 1 do
      begin
        p := R.Px[y * R.W + x];
        img.Colors[x, y] := FPColor((p shr 16 and 255) * 257, (p shr 8 and 255) * 257, (p and 255) * 257, (p shr 24) * 257);
      end;
    img.SaveToFile(FN, wr);
  finally
    wr.Free;
    img.Free;
  end;
end;

function TvPhotoJpeg(const Src, Dest: string; out Err: string): Boolean;
var
  r, d: TRaster;
  k: Double;
begin
  Result := RasterLoad(Src, 1920, 1920, r, Err);
  if not Result then
    Exit;
  k := Min(1, 1920 / Max(1, Max(r.W, r.H)));
  if k < 1 then
    r := RasterScale(r, Max(1, Round(r.W * k)), Max(1, Round(r.H * k)));
  // PNG trong suốt: đặt trên nền trắng
  d := RasterNew(r.W, r.H);
  RasterFill(d, 0, 0, r.W, r.H, 0, $FFFFFFFF);
  RasterBlend(d, r, 0, 0);
  RasterSave(d, Dest, False);
end;

{ ───────── ngày giờ, âm lịch (thuật toán Hồ Ngọc Đức, như Lunar.kt) ───────── }

function JulianDay(D, M, Y: Integer): Integer;
var
  a, yy, mm: Integer;
begin
  a := (14 - M) div 12;
  yy := Y + 4800 - a;
  mm := M + 12 * a - 3;
  Result := D + (153 * mm + 2) div 5 + 365 * yy + yy div 4 - yy div 100 + yy div 400 - 32045;
end;

function NewMoon(K: Integer): Integer;
var
  t, t2, t3, dr, j, m, mp, f, c, dt: Double;
begin
  t := K / 1236.85;
  t2 := t * t;
  t3 := t2 * t;
  dr := Pi / 180;
  j := 2415020.75933 + 29.53058868 * K + 0.0001178 * t2 - 0.000000155 * t3 + 0.00033 * Sin((166.56 + 132.87 * t - 0.009173 * t2) * dr);
  m := 359.2242 + 29.10535608 * K - 0.0000333 * t2 - 0.00000347 * t3;
  mp := 306.0253 + 385.81691806 * K + 0.0107306 * t2 + 0.00001236 * t3;
  f := 21.2964 + 390.67050646 * K - 0.0016528 * t2 - 0.00000239 * t3;
  c := (0.1734 - 0.000393 * t) * Sin(m * dr) + 0.0021 * Sin(2 * dr * m) - 0.4068 * Sin(mp * dr) + 0.0161 * Sin(dr * 2 * mp)
    - 0.0004 * Sin(dr * 3 * mp) + 0.0104 * Sin(dr * 2 * f) - 0.0051 * Sin(dr * (m + mp)) - 0.0074 * Sin(dr * (m - mp))
    + 0.0004 * Sin(dr * (2 * f + m)) - 0.0004 * Sin(dr * (2 * f - m)) - 0.0006 * Sin(dr * (2 * f + mp))
    + 0.0010 * Sin(dr * (2 * f - mp)) + 0.0005 * Sin(dr * (2 * mp + m));
  if t < -11 then
    dt := 0.001 + 0.000839 * t + 0.0002261 * t2 - 0.00000845 * t3 - 0.000000081 * t * t3
  else
    dt := -0.000278 + 0.000265 * t + 0.000262 * t2;
  Result := Floor(j + c - dt + 0.5 + 7 / 24);
end;

function SunPart(Jdn, Half: Integer): Integer;
var
  t, t2, dr, m, l: Double;
begin
  t := (Jdn - 2451545.5 - 7 / 24) / 36525;
  t2 := t * t;
  dr := Pi / 180;
  m := 357.52910 + 35999.05030 * t - 0.0001559 * t2 - 0.00000048 * t * t2;
  l := 280.46645 + 36000.76983 * t + 0.0003032 * t2 + (1.914600 - 0.004817 * t - 0.000014 * t2) * Sin(dr * m)
    + (0.019993 - 0.000101 * t) * Sin(dr * 2 * m) + 0.000290 * Sin(dr * 3 * m);
  l := l * dr;
  l := l - 2 * Pi * Floor(l / (2 * Pi));
  Result := Floor(l / Pi * Half);
end;

function SunLong(Jdn: Integer): Integer;
begin
  Result := SunPart(Jdn, 6);
end;

function TvJulian(D, M, Y: Integer): Integer;
begin
  Result := JulianDay(D, M, Y);
end;

function TvTerm(Jd: Integer): Integer;
begin
  Result := SunPart(Jd + 1, 12);
end;

function Month11(Y: Integer): Integer;
var
  k: Integer;
begin
  k := Floor((JulianDay(31, 12, Y) - 2415021) / 29.530588853);
  Result := NewMoon(k);
  if SunLong(Result) >= 9 then
    Result := NewMoon(k - 1);
end;

function LeapOffset(A11: Integer): Integer;
var
  k, i, last, arc: Integer;
begin
  k := Floor((A11 - 2415021.076998695) / 29.530588853 + 0.5);
  i := 1;
  arc := SunLong(NewMoon(k + i));
  repeat
    last := arc;
    Inc(i);
    arc := SunLong(NewMoon(k + i));
  until (arc = last) or (i >= 14);
  Result := i - 1;
end;

function LunarOf(D, M, Y: Integer): TLunarDay;
var
  dn, k, start, a11, b11, ly, diff, off: Integer;
begin
  dn := JulianDay(D, M, Y);
  k := Floor((dn - 2415021.076998695) / 29.530588853);
  start := NewMoon(k + 1);
  if start > dn then
    start := NewMoon(k);
  a11 := Month11(Y);
  b11 := a11;
  if a11 >= start then
  begin
    ly := Y;
    a11 := Month11(Y - 1);
  end
  else
  begin
    ly := Y + 1;
    b11 := Month11(Y + 1);
  end;
  diff := Floor((start - a11) / 29);
  Result.Leap := False;
  Result.Month := diff + 11;
  if b11 - a11 > 365 then
  begin
    off := LeapOffset(a11);
    if diff >= off then
    begin
      Result.Month := diff + 10;
      Result.Leap := diff = off;
    end;
  end;
  if Result.Month > 12 then
    Dec(Result.Month, 12);
  if (Result.Month >= 11) and (diff < 4) then
    Dec(ly);
  Result.Day := dn - start + 1;
  Result.Year := ly;
end;

{ chữ trên màn hình TV theo ngôn ngữ của hồ sơ, không theo ngôn ngữ tDesKit – nên không qua _() }
const
  VI_DAYS: array[1..7] of string = ('Chủ nhật', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy');   {noi18n}
  EN_DAYS: array[1..7] of string = ('Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday');
  EN_MONTHS: array[1..12] of string = ('January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September',
    'October', 'November', 'December');

function TvDateText(T: TDateTime; const Lang: string): string;
var
  y, m, d: Word;
begin
  DecodeDate(T, y, m, d);
  if Lang = 'en' then
    Result := Format('%s, %s %d, %d', [EN_DAYS[DayOfWeek(T)], EN_MONTHS[m], d, y])
  else
    Result := Format('%s, %.2d/%.2d/%d', [VI_DAYS[DayOfWeek(T)], d, m, y]);
end;

function TvLunarText(T: TDateTime; const Lang: string): string;
var
  y, m, d: Word;
  l: TLunarDay;
begin
  DecodeDate(T, y, m, d);
  l := LunarOf(d, m, y);
  if Lang = 'en' then
    Result := Format('Lunar %d/%d', [l.Day, l.Month]) + IfThen(l.Leap, ' (leap)', '')
  else
    Result := Format('Âm lịch %d/%d', [l.Day, l.Month]) + IfThen(l.Leap, ' nhuận', '') + ' · ' +   {noi18n}
      TV_CAN[(l.Year + 6) mod 10] + ' ' + TV_CHI[(l.Year + 8) mod 12];
end;

function TvClockText(T: TDateTime; H24: Boolean; Sec: Boolean): string;
var
  h, m, s, z: Word;
  t2: string;
begin
  DecodeTime(T, h, m, s, z);
  t2 := '';
  if Sec then
    t2 := Format(':%.2d', [s]);
  if H24 then
    Result := Format('%.2d:%.2d', [h, m]) + t2
  else
    Result := Format('%d:%.2d%s %s', [IfThen(h mod 12 = 0, 12, h mod 12), m, t2, IfThen(h < 12, 'AM', 'PM')]);
end;

function MinOfDay(const S: string): Integer;
var
  p, h, m: Integer;
begin
  Result := -1;
  p := Pos(':', S);
  if (p in [2, 3]) and (Length(S) = p + 2) and TryStrToInt(Copy(S, 1, p - 1), h) and TryStrToInt(Copy(S, p + 1, 2), m) and
    (h in [0..23]) and (m in [0..59]) then
    Result := h * 60 + m;
end;

function NoticeActive(const AFrom, ATo, Days: string; Minute, Weekday: Integer): Boolean;
var
  a, b, d: Integer;
  night: Boolean;
begin
  a := MinOfDay(AFrom);
  b := MinOfDay(ATo);
  night := (a >= 0) and (b >= 0) and (a > b);
  d := Weekday;
  if night and (Minute < b) then
    d := (Weekday + 5) mod 7 + 1;
  if (Days = 'work') and (d > 5) then
    Exit(False);
  if (Days = 'weekend') and (d < 6) then
    Exit(False);
  if night then
    Exit((Minute >= a) or (Minute < b));
  Result := (Minute >= Max(a, 0)) and (Minute < IfThen(b >= 0, b, 1440));
end;

{ ───────── mã QR (ISO 18004, byte mode, mức sửa lỗi M, mặt nạ 0) ───────── }

const
  QR_EC: array[1..40] of Byte = (10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28);
  QR_BLK: array[1..40] of Byte = (1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28,
    29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49);

function QrRaw(V: Integer): Integer;
var
  n: Integer;
begin
  Result := (16 * V + 128) * V + 64;
  if V >= 2 then
  begin
    n := V div 7 + 2;
    Result := Result - ((25 * n - 10) * n - 55);
    if V >= 7 then
      Result := Result - 36;
  end;
end;

function GfMul(X, Y: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 7 downto 0 do
  begin
    Result := (Result shl 1) xor ((Result shr 7) * $11D);
    Result := Result xor ((Y shr i and 1) * X);
  end;
end;

function QrEncode(const S: string): TQrMatrix;
var
  v, n, cap, i, j, k, x, y, r, c, bitN, blk, ec, shortLen, shortBlk, step, cnt, vert, right: Integer;
  bits: array of Byte;
  data, outp, gen: array of Integer;
  dat, ecc: array of array of Integer;
  m, fn: TQrMatrix;
  al: array of Integer;
  w: LongInt;
  dark: Boolean;

  procedure Put(Val, Len: Integer);
  var
    q: Integer;
  begin
    for q := Len - 1 downto 0 do
    begin
      bits[bitN] := Val shr q and 1;
      Inc(bitN);
    end;
  end;

  procedure SetF(XX, YY: Integer; D: Boolean);
  begin
    if (XX < 0) or (YY < 0) or (XX >= n) or (YY >= n) then
      Exit;
    m[YY][XX] := D;
    fn[YY][XX] := True;
  end;

begin
  Result := nil;
  v := 1;
  while True do
  begin
    cap := QrRaw(v) div 8 - QR_EC[v] * QR_BLK[v];
    if 4 + IfThen(v < 10, 8, 16) + Length(S) * 8 <= cap * 8 then
      Break;
    Inc(v);
    if v > 40 then
      Exit;
  end;
  bits := nil;
  SetLength(bits, cap * 8 + 16);
  bitN := 0;
  Put(4, 4);
  Put(Length(S), IfThen(v < 10, 8, 16));
  for i := 1 to Length(S) do
    Put(Ord(S[i]), 8);
  bitN := Min(bitN + 4, cap * 8);
  bitN := (bitN + 7) div 8 * 8;
  data := nil;
  SetLength(data, cap);
  for i := 0 to cap - 1 do
    if i * 8 < bitN then
      for j := 0 to 7 do
        data[i] := data[i] shl 1 or bits[i * 8 + j]
    else
      data[i] := IfThen((i - bitN div 8) mod 2 = 0, $EC, $11);

  // Reed–Solomon theo từng khối rồi xen kẽ
  blk := QR_BLK[v];
  ec := QR_EC[v];
  gen := nil;
  SetLength(gen, ec);
  gen[ec - 1] := 1;
  r := 1;
  for i := 1 to ec do
  begin
    for j := 0 to ec - 1 do
    begin
      gen[j] := GfMul(gen[j], r);
      if j + 1 < ec then
        gen[j] := gen[j] xor gen[j + 1];
    end;
    r := GfMul(r, 2);
  end;
  cnt := QrRaw(v) div 8;
  shortBlk := blk - cnt mod blk;
  shortLen := cnt div blk - ec;
  dat := nil;
  ecc := nil;
  SetLength(dat, blk);
  SetLength(ecc, blk);
  k := 0;
  for i := 0 to blk - 1 do
  begin
    SetLength(dat[i], shortLen + IfThen(i < shortBlk, 0, 1));
    SetLength(ecc[i], ec);
    for j := 0 to High(dat[i]) do
    begin
      dat[i][j] := data[k];
      Inc(k);
      r := dat[i][j] xor ecc[i][0];
      for c := 0 to ec - 2 do
        ecc[i][c] := ecc[i][c + 1];
      ecc[i][ec - 1] := 0;
      for c := 0 to ec - 1 do
        ecc[i][c] := ecc[i][c] xor GfMul(gen[c], r);
    end;
  end;
  outp := nil;
  SetLength(outp, cnt);
  k := 0;
  for j := 0 to shortLen do
    for i := 0 to blk - 1 do
      if j <= High(dat[i]) then
      begin
        outp[k] := dat[i][j];
        Inc(k);
      end;
  for j := 0 to ec - 1 do
    for i := 0 to blk - 1 do
    begin
      outp[k] := ecc[i][j];
      Inc(k);
    end;

  // khung cố định
  n := v * 4 + 17;
  m := nil;
  fn := nil;
  SetLength(m, n, n);
  SetLength(fn, n, n);
  for i := 0 to n - 1 do
  begin
    SetF(6, i, i mod 2 = 0);
    SetF(i, 6, i mod 2 = 0);
  end;
  for k := 0 to 2 do
  begin
    x := IfThen(k = 1, n - 4, 3);
    y := IfThen(k = 2, n - 4, 3);
    for i := -4 to 4 do
      for j := -4 to 4 do
      begin
        r := Max(Abs(i), Abs(j));
        SetF(x + j, y + i, (r <> 2) and (r <> 4));
      end;
  end;
  if v >= 2 then
  begin
    cnt := v div 7 + 2;
    al := nil;
    SetLength(al, cnt);
    step := IfThen(v = 32, 26, (v * 4 + cnt * 2 + 1) div (cnt * 2 - 2) * 2);
    al[0] := 6;
    for i := cnt - 1 downto 1 do
      al[i] := n - 7 - (cnt - 1 - i) * step;
    for i := 0 to cnt - 1 do
      for j := 0 to cnt - 1 do
        if not (((i = 0) and (j = 0)) or ((i = 0) and (j = cnt - 1)) or ((i = cnt - 1) and (j = 0))) then
          for y := -2 to 2 do
            for x := -2 to 2 do
              SetF(al[j] + x, al[i] + y, Max(Abs(x), Abs(y)) <> 1);
  end;
  if v >= 7 then
  begin
    w := v;
    for i := 1 to 12 do
      w := (w shl 1) xor ((w shr 11) * $1F25);
    w := v shl 12 or w;
    for i := 0 to 17 do
    begin
      SetF(n - 11 + i mod 3, i div 3, w shr i and 1 = 1);
      SetF(i div 3, n - 11 + i mod 3, w shr i and 1 = 1);
    end;
  end;
  // thông tin định dạng: mức M (00) + mặt nạ 0 = 0 → chỉ còn phần XOR cố định
  w := $5412;
  for i := 0 to 5 do
    SetF(8, i, w shr i and 1 = 1);
  SetF(8, 7, w shr 6 and 1 = 1);
  SetF(8, 8, w shr 7 and 1 = 1);
  SetF(7, 8, w shr 8 and 1 = 1);
  for i := 9 to 14 do
    SetF(14 - i, 8, w shr i and 1 = 1);
  for i := 0 to 7 do
    SetF(n - 1 - i, 8, w shr i and 1 = 1);
  for i := 8 to 14 do
    SetF(8, n - 15 + i, w shr i and 1 = 1);
  SetF(8, n - 8, True);

  // dữ liệu theo đường chữ chi
  k := 0;
  right := n - 1;
  while right >= 1 do
  begin
    if right = 6 then
      right := 5;
    for vert := 0 to n - 1 do
      for j := 0 to 1 do
      begin
        x := right - j;
        if (right + 1) and 2 = 0 then
          y := n - 1 - vert
        else
          y := vert;
        if not fn[y][x] then
        begin
          dark := (k < Length(outp) * 8) and (outp[k shr 3] shr (7 - k and 7) and 1 = 1);
          m[y][x] := dark xor ((x + y) mod 2 = 0);
          Inc(k);
        end;
      end;
    Dec(right, 2);
  end;
  Result := m;
end;

{ ───────── TTvProfile ───────── }

constructor TTvProfile.Create(const ADir: string);
var
  sl: TStringList;
  d: TJSONData;
begin
  FDir := IncludeTrailingPathDelimiter(ADir);
  ForceDirectories(MediaDir);
  ForceDirectories(MusicDir);
  d := nil;
  if not FileExists(FDir + 'config.json') and FileExists(FDir + 'config.tmp') then
    RenameFile(FDir + 'config.tmp', FDir + 'config.json');   // lần trước dừng đúng lúc đang thay tệp
  if FileExists(FDir + 'config.json') then
  begin
    sl := TStringList.Create;
    try
      try
        sl.LoadFromFile(FDir + 'config.json');
        d := GetJSON(sl.Text);
      except
        d := nil;                // bản nháp hỏng → bắt đầu lại từ mặc định
      end;
    finally
      sl.Free;
    end;
  end;
  if d is TJSONObject then
    FJson := TJSONObject(d)
  else
  begin
    d.Free;
    FJson := TJSONObject.Create;
  end;
  Normalize;
  if not FileExists(FDir + 'config.json') then
    MarkSaved;                 // lần đầu: chưa có gì để mất
end;

constructor TTvProfile.CreateView(Src: TTvProfile);
begin
  FView := True;
  FDir := Src.FDir;
  FRev := Src.FRev;
  FJson := TJSONObject(Src.FJson.Clone);
end;

destructor TTvProfile.Destroy;
begin
  FJson.Free;
  inherited Destroy;
end;

function TTvProfile.MediaDir: string;
begin
  Result := FDir + 'media' + PathDelim;
end;

function TTvProfile.MusicDir: string;
begin
  Result := FDir + 'music' + PathDelim;
end;

function TTvProfile.LogoFile: string;
begin
  Result := FDir + 'logo.png';
end;

function TTvProfile.HasLogo: Boolean;
begin
  Result := FileExists(LogoFile);
end;

{ như Config.from của tTVKit: thiếu / sai kiểu / ngoài khoảng → giá trị hợp lệ }
procedure TTvProfile.Normalize;

  procedure PutS(const K, Def: string; MaxLen: Integer);
  var
    v: string;
    d: TJSONData;
  begin
    d := FJson.Find(K);
    if (d <> nil) and (d.JSONType = jtString) then
      v := d.AsString
    else
      v := Def;
    if K <> 'wifiPass' then
      v := Trim(v);
    if Length(UTF8Decode(v)) > MaxLen then
      v := UTF8Encode(Copy(UTF8Decode(v), 1, MaxLen));
    FJson.Strings[K] := v;
  end;

  procedure PutHex(const K, Def: string);
  begin
    PutS(K, Def, 7);
    if HexRgb(FJson.Strings[K], $FFFFFFFF) = $FFFFFFFF then
      FJson.Strings[K] := Def;
  end;

  procedure PutPick(const K: string; const V: array of string);
  begin
    PutS(K, V[0], 20);
    if AnsiIndexStr(FJson.Strings[K], V) < 0 then
      FJson.Strings[K] := V[0];
  end;

  procedure PutN(const K: string; Def, Lo, Hi: Double; Whole: Boolean);
  var
    d: TJSONData;
    x: Double;
  begin
    d := FJson.Find(K);
    x := Def;
    if (d <> nil) and (d.JSONType = jtNumber) then
      x := EnsureRange(d.AsFloat, Lo, Hi);
    if Whole then
      FJson.Integers[K] := Trunc(x)
    else
      FJson.Floats[K] := x;
  end;

  procedure PutB(const K: string; Def: Boolean);
  var
    d: TJSONData;
  begin
    d := FJson.Find(K);
    if (d = nil) or (d.JSONType <> jtBoolean) then
      FJson.Booleans[K] := Def;
  end;

  function Keep(const V: string; const Chars: TSysCharSet): string;
  var
    c: Char;
  begin
    Result := '';
    for c in V do
      if c in Chars then
        Result := Result + c;
  end;

const
  RULE_KEYS: array[0..5] of string = ('show', 'from', 'to', 'days', 'd1', 'd2');
  TV_WHEN: array[0..2] of string = ('clock', 'date', 'lunar');
var
  a, b: TJSONArray;
  o, t: TJSONObject;
  d: TJSONData;
  i, k: Integer;
  ok: Boolean;
  s: string;
begin
  PutS('company', '', 80);
  PutS('slogan', '', 160);
  PutN('nameSize', 100, 50, 200, True);
  PutB('nameOwn', False);
  PutPick('nameFont', TV_FONTS);
  PutHex('nameColor', '#FFFFFF');
  PutN('sloganSize', 100, 50, 200, True);
  PutB('sloganOwn', False);
  PutPick('sloganFont', TV_FONTS);
  PutHex('sloganColor', '#FFFFFF');
  PutB('nameBold', False);
  PutB('nameItalic', False);
  PutB('sloganBold', False);
  PutB('sloganItalic', False);
  for s in TV_WHEN do
  begin
    PutN(s + 'Size', 100, 50, 200, True);
    PutS(s + 'Font', '', 20);          // '' = theo phông chung
    if AnsiIndexStr(FJson.Strings[s + 'Font'], TV_FONTS) < 0 then
      FJson.Strings[s + 'Font'] := '';
    PutB(s + 'Bold', s = 'date');      // ngày dương vốn đã là chữ đậm
    PutB(s + 'Italic', False);
  end;
  PutHex('accent', '#3D9BFF');
  PutPick('layout', TV_LAYOUTS);
  PutN('logoSize', 100, 50, 200, True);
  PutN('logoRound', 0, 0, 50, True);
  PutN('logoFade', 0, 0, 90, True);
  PutB('logoPlate', False);
  PutPick('bgMode', ['gradient', 'media']);
  PutHex('color1', '#0F172A');
  PutHex('color2', '#1D4ED8');
  PutN('slideSec', 12, 5, 600, True);
  PutB('motion', True);
  PutB('shuffle', False);
  PutN('dim', 30, 0, 80, True);
  PutB('clock', True);
  PutB('clock24', True);
  PutB('date', True);
  PutB('lunar', True);
  PutPick('lang', ['vi', 'en']);
  PutB('weather', False);
  PutS('place', 'TP. Hồ Chí Minh', 60);   {noi18n}
  PutN('lat', 10.78, -90, 90, False);
  PutN('lon', 106.7, -180, 180, False);
  PutN('noticeSec', 10, 4, 120, True);
  PutPick('qr', ['none', 'link', 'wifi']);
  PutS('qrLabel', '', 60);
  PutS('qrLink', '', 500);
  PutS('ssid', '', 64);
  PutB('ticker', False);
  PutS('welcome', '', 120);
  PutS('quotes', '', 3000);
  PutS('dates', '', 3000);
  PutS('menuTitle', '', 80);
  PutS('menu', '', 8000);
  PutS('staff', '', 20000);
  PutS('rooms', '', 5000);
  PutS('rates', 'USD'#10'EUR'#10'XAU', 1000);   {noi18n}
  PutS('bank', '', 6);
  ok := False;
  for k := 0 to High(TV_BANKS) do
    ok := ok or (TV_BANKS[k].Bin = FJson.Strings['bank']);
  if not ok then
    FJson.Strings['bank'] := '';
  PutS('bankAcc', '', 40);
  FJson.Strings['bankAcc'] := Copy(Keep(FJson.Strings['bankAcc'], ['0'..'9', 'A'..'Z', 'a'..'z']), 1, 19);
  PutS('bankName', '', 60);
  PutS('bankNote', '', 50);
  PutS('bankSum', '', 20);
  s := Keep(FJson.Strings['bankSum'], ['0'..'9']);
  while (s <> '') and (s[1] = '0') do
    Delete(s, 1, 1);
  FJson.Strings['bankSum'] := Copy(s, 1, 12);
  PutB('autoOcc', False);
  b := TJSONArray.Create;
  d := FJson.Find('schedule');
  if d is TJSONArray then
    for i := 0 to Min(TJSONArray(d).Count, 40) - 1 do
      if TJSONArray(d)[i] is TJSONObject then
      begin
        t := TJSONObject(TJSONArray(d)[i]);
        o := TJSONObject.Create;
        for s in RULE_KEYS do
          o.Add(s, Copy(t.Get(s, ''), 1, 30));
        if (o.Strings['days'] <> 'work') and (o.Strings['days'] <> 'weekend') then
          o.Strings['days'] := 'all';
        b.Add(o);
      end;
  FJson.Arrays['schedule'] := b;
  PutPick('font', TV_FONTS);
  PutHex('textColor', '#FFFFFF');
  PutHex('clockColor', '#FFFFFF');
  PutPick('clockStyle', TV_CLOCKS);
  PutB('clockSec', False);
  PutPick('bgStyle', TV_BACKS);
  PutS('occasion', '', 20);
  if TvOccasionIndex(FJson.Strings['occasion']) < 0 then
    FJson.Strings['occasion'] := '';
  PutS('greeting', '', 120);
  PutS('greetSub', '', 160);
  PutB('greetCount', False);
  PutPick('effect', TV_EFFECTS);
  PutB('music', False);
  PutN('musicVol', 60, 0, 100, True);
  PutPick('videoSrc', ['file', 'youtube']);
  PutS('youtube', '', 300);
  PutB('videoSound', False);
  FJson.Delete('songs');         // chỉ ghi vào hồ sơ .zip lúc lưu
  d := FJson.Find('homeApps');
  if d is TJSONArray then
    for i := TJSONArray(d).Count - 1 downto 0 do
      if (TJSONArray(d)[i].JSONType <> jtString) or (i > 199) then
        TJSONArray(d).Delete(i);
  for i := 1 to 4 do
  begin
    PutS('world' + IntToStr(i), IfThen(i = 1, 'tokyo', IfThen(i = 2, 'london', IfThen(i = 3, 'newyork', ''))), 20);
    ok := False;
    for k := 0 to High(TV_CITIES) do
      ok := ok or (TV_CITIES[k].Id = FJson.Strings['world' + IntToStr(i)]);
    if not ok then
      FJson.Strings['world' + IntToStr(i)] := '';
  end;
  b := TJSONArray.Create;
  d := FJson.Find('widgets');
  if d is TJSONArray then
    for i := 0 to Min(TJSONArray(d).Count, 20) - 1 do
      if TJSONArray(d)[i].JSONType = jtString then
      begin
        s := TJSONArray(d).Strings[i];
        ok := AnsiIndexStr(s, TV_WIDGETS) >= 0;
        for k := 0 to b.Count - 1 do
          ok := ok and (b.Strings[k] <> s);
        if ok then
          b.Add(s);
      end;
  FJson.Arrays['widgets'] := b;
  b := TJSONArray.Create;
  d := FJson.Find('boxes');
  if d is TJSONArray then
    for i := 0 to Min(TJSONArray(d).Count, 40) - 1 do
      if TJSONArray(d)[i] is TJSONObject then
      begin
        t := TJSONObject(TJSONArray(d)[i]);
        s := t.Get('id', '');
        ok := (s = 'weather') or (s = 'qr') or (AnsiIndexStr(s, TV_WIDGETS) >= 0);
        for k := 0 to b.Count - 1 do
          ok := ok and (b.Objects[k].Strings['id'] <> s);
        if ok then
          b.Add(TJSONObject.Create(['id', s, 'x', EnsureRange(t.Get('x', 0), 0, 1919), 'y', EnsureRange(t.Get('y', 0), 0, 1079),
            's', EnsureRange(t.Get('s', 100), 40, 250)]));
      end;
  FJson.Arrays['boxes'] := b;
  PutPick('wvSrc', ['file', 'youtube']);
  PutS('wvFile', '', 200);
  PutS('wvLink', '', 300);
  PutB('wvSound', False);
  PutS('wifiPass', '', 64);
  FJson.Delete('syncUrl');       // riêng từng TV, không nằm trong hồ sơ
  b := TJSONArray.Create;
  d := FJson.Find('notices');
  if d is TJSONArray then
  begin
    a := TJSONArray(d);
    for i := 0 to Min(a.Count, 50) - 1 do
      if a[i] is TJSONObject then
      begin
        t := TJSONObject(a[i]);
        o := TJSONObject.Create;
        o.Add('text', t.Get('text', ''));
        o.Add('from', t.Get('from', ''));
        o.Add('to', t.Get('to', ''));
        s := t.Get('days', 'all');
        if (s <> 'work') and (s <> 'weekend') then
          s := 'all';
        o.Add('days', s);
        b.Add(o);
      end;
  end;
  FJson.Arrays['notices'] := b;
end;

procedure TTvProfile.WriteJson;
var
  st: TFileStream;
  t: string;
begin
  if FView then
    Exit;
  t := FJson.FormatJSON;
  // ghi ra tệp tạm rồi mới thay: mất điện giữa chừng không làm hỏng bản nháp
  st := TFileStream.Create(FDir + 'config.tmp', fmCreate);
  try
    if t <> '' then
      st.WriteBuffer(t[1], Length(t));
  finally
    st.Free;
  end;
  DeleteFile(FDir + 'config.json');
  RenameFile(FDir + 'config.tmp', FDir + 'config.json');
end;

procedure TTvProfile.Touch;
begin
  if FView then
    Exit;
  Inc(FRev);
  if FileExists(FDir + 'da-luu') then
    DeleteFile(FDir + 'da-luu');
end;

function TTvProfile.Saved: Boolean;
begin
  Result := FileExists(FDir + 'da-luu');
end;

procedure TTvProfile.MarkSaved;
begin
  WriteJson;
  with TFileStream.Create(FDir + 'da-luu', fmCreate) do
    Free;
end;

procedure TTvProfile.Changed;
begin
  WriteJson;
  Touch;
end;

function TTvProfile.HasWidget(const Id: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to FJson.Arrays['widgets'].Count - 1 do
    Result := Result or (FJson.Arrays['widgets'].Strings[i] = Id);
end;

procedure TTvProfile.SetWidget(const Id: string; V: Boolean);
var
  i: Integer;
  a: TJSONArray;
begin
  a := FJson.Arrays['widgets'];
  for i := a.Count - 1 downto 0 do
    if a.Strings[i] = Id then
      a.Delete(i);
  if V then
    a.Add(Id)
  else if HasBox(Id) then
    DelBox(Id);
  Changed;
end;

function TTvProfile.BoxCount: Integer;
begin
  Result := FJson.Arrays['boxes'].Count;
end;

function TTvProfile.Box(const Id: string): TJSONObject;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to BoxCount - 1 do
    if FJson.Arrays['boxes'].Objects[i].Strings['id'] = Id then
      Result := FJson.Arrays['boxes'].Objects[i];
end;

function TTvProfile.HasBox(const Id: string): Boolean;
begin
  Result := Box(Id) <> nil;
end;

procedure TTvProfile.DelBox(const Id: string);
var
  i: Integer;
begin
  for i := BoxCount - 1 downto 0 do
    if (Id = '') or (FJson.Arrays['boxes'].Objects[i].Strings['id'] = Id) then
      FJson.Arrays['boxes'].Delete(i);
  Changed;
end;

procedure TTvProfile.SetBox(const Id: string; X, Y, Pct: Integer);
var
  i: Integer;
  o: TJSONObject;
begin
  o := nil;
  for i := 0 to BoxCount - 1 do
    if FJson.Arrays['boxes'].Objects[i].Strings['id'] = Id then
      o := FJson.Arrays['boxes'].Objects[i];
  if o = nil then
  begin
    o := TJSONObject.Create(['id', Id]);
    FJson.Arrays['boxes'].Add(o);
  end;
  o.Integers['x'] := EnsureRange(X, 0, 1919);
  o.Integers['y'] := EnsureRange(Y, 0, 1079);
  o.Integers['s'] := EnsureRange(Pct, 40, 250);
  Changed;
end;

function TTvProfile.WidgetVideo: Boolean;
begin
  Result := HasWidget('video') and TvWidgetsActive(FJson) and (Str('layout') <> 'menu');
end;

function TTvProfile.WidgetIds: TStringArray;
var
  i: Integer;
  a: TJSONArray;
begin
  Result := nil;
  a := FJson.Arrays['widgets'];
  SetLength(Result, a.Count);
  for i := 0 to a.Count - 1 do
    Result[i] := a.Strings[i];
end;

procedure TTvProfile.MoveWidget(I, Delta: Integer);
var
  a: TJSONArray;
begin
  a := FJson.Arrays['widgets'];
  if (I < 0) or (I >= a.Count) or (I + Delta < 0) or (I + Delta >= a.Count) then
    Exit;
  a.Exchange(I, I + Delta);
  Changed;
end;

function WidgetList(A: TJSONArray): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to A.Count - 1 do
    Result := Result + IfThen(i = 0, '', ' ') + A.Strings[i];
end;

procedure TTvProfile.ApplyPreset(I: Integer);
var
  a: TJSONArray;
  w: string;
begin
  with TvPresets[I] do
  begin
    FJson.Strings['layout'] := Layout;
    a := TJSONArray.Create;
    for w in Widgets.Split([' ']) do
      if w <> '' then
        a.Add(w);
    FJson.Arrays['widgets'] := a;
    FJson.Arrays['boxes'] := TJSONArray.Create;
    FJson.Booleans['clock'] := Clock;
    FJson.Booleans['date'] := Date;
    FJson.Booleans['lunar'] := Lunar;
    FJson.Booleans['ticker'] := Ticker;
  end;
  Changed;
end;

function TTvProfile.Apps: TStringArray;
var
  d: TJSONData;
  i: Integer;
begin
  Result := nil;
  d := FJson.Find('homeApps');
  if not (d is TJSONArray) then
    Exit;
  SetLength(Result, TJSONArray(d).Count);
  for i := 0 to High(Result) do
    Result[i] := TJSONArray(d).Strings[i];
end;

procedure TTvProfile.SetApps(const A: TStringArray);
var
  j: TJSONArray;
  t: string;
begin
  j := TJSONArray.Create;
  for t in A do
    j.Add(t);
  FJson.Arrays['homeApps'] := j;
  Changed;
end;

procedure TTvProfile.ApplyTheme(I: Integer);
var
  t: TTvTheme;
begin
  t := TvThemes[I];
  SetStr('accent', t.Accent);
  SetStr('color1', t.Color1);
  SetStr('color2', t.Color2);
  SetStr('textColor', t.Text);
  SetStr('clockColor', t.Clock);
end;

function TTvProfile.ThemeIndex: Integer;
var
  t: TTvThemes;
  i: Integer;
begin
  t := TvThemes;
  Result := -1;
  for i := 0 to High(t) do
    if SameText(Str('accent'), t[i].Accent) and SameText(Str('color1'), t[i].Color1) and SameText(Str('color2'), t[i].Color2) and
      SameText(Str('textColor'), t[i].Text) and SameText(Str('clockColor'), t[i].Clock) then
      Exit(i);
end;

{ chữ phụ nhạt hơn chữ chính một chút – như Config.softColor }
function TTvProfile.SoftColor: LongWord;
var
  v: LongWord;
begin
  v := HexRgb(Str('textColor'), $FFFFFF);
  if v = $FFFFFF then
    Exit($E2E8F0);
  Result := ((v shr 16 and 255) * 9 div 10) shl 16 or ((v shr 8 and 255) * 9 div 10) shl 8 or (v and 255) * 9 div 10;
end;

function TTvProfile.NeedVer: string;

  function Styled(const K: string; B: Boolean = False): Boolean;
  begin
    Result := Bool(K) and ((Int(K + 'Size') <> 100) or (Str(K + 'Font') <> '') or (Bool(K + 'Bold') <> B) or Bool(K + 'Italic'));
  end;

begin
  Result := '';
  if Styled('clock') or Styled('date', True) or Styled('lunar') or
    (Str('company') <> '') and (Bool('nameBold') or Bool('nameItalic')) or
    (Str('slogan') <> '') and (Bool('sloganBold') or Bool('sloganItalic')) then
    Result := '0.8.5'
  else if HasBox('qr') and (QrText <> '') or (Str('layout') = 'right') or (Str('layout') = 'clock') then
    Result := '0.8.2'
  else if HasLogo and (Int('logoSize') <> 100) or (Str('company') <> '') and ((Int('nameSize') <> 100) or Bool('nameOwn')) or
    (Str('slogan') <> '') and ((Int('sloganSize') <> 100) or Bool('sloganOwn')) then
    Result := '0.8.1'
  else if (BoxCount > 0) or WidgetVideo or HasLogo and ((Int('logoRound') > 0) or (Int('logoFade') > 0) or Bool('logoPlate')) then
    Result := '0.8.0'
  else if (Str('layout') = 'greet') or (Str('layout') = 'video') or (Str('effect') <> 'none') or Bool('music') then
    Result := '0.6.0'
  else if (Str('font') <> TV_FONTS[0]) or (Str('clockStyle') <> TV_CLOCKS[0]) or Bool('clockSec') or
    (Str('bgStyle') <> TV_BACKS[0]) or not SameText(Str('textColor'), '#FFFFFF') or not SameText(Str('clockColor'), '#FFFFFF') then
    Result := '0.5.0';
end;

function TTvProfile.PresetIndex: Integer;
var
  i: Integer;
begin
  Result := -1;
  if BoxCount > 0 then
    Exit;
  for i := High(TvPresets) downto 0 do
    with TvPresets[i] do
      if (Layout = Str('layout')) and (Widgets = WidgetList(FJson.Arrays['widgets'])) and (Clock = Bool('clock')) and (Date = Bool('date')) and
        (Lunar = Bool('lunar')) and (Ticker = Bool('ticker')) then
        Result := i;
end;

procedure WipeDir(const D: string);
var
  sr: TSearchRec;
begin
  if FindFirst(D + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) = 0 then
        DeleteFile(D + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
end;

procedure TvRemoveDir(const D: string);
var
  b: string;
begin
  b := IncludeTrailingPathDelimiter(D);
  WipeDir(b + 'nhap' + PathDelim + 'media' + PathDelim);
  WipeDir(b + 'nhap' + PathDelim);
  WipeDir(b + 'media' + PathDelim);
  WipeDir(b + 'nhap' + PathDelim + 'music' + PathDelim);
  WipeDir(b + 'music' + PathDelim);
  WipeDir(b);
  RemoveDir(b + 'nhap' + PathDelim + 'music');
  RemoveDir(b + 'music');
  RemoveDir(b + 'nhap' + PathDelim + 'media');
  RemoveDir(b + 'nhap');
  RemoveDir(b + 'media');
  RemoveDir(b);
end;

procedure TTvProfile.Clear;
begin
  FJson.Clear;
  Normalize;
  WipeDir(MediaDir);
  WipeDir(MusicDir);
  DeleteFile(LogoFile);
  DeleteFile(FDir + 'truoc.json');
  Changed;
end;

type
  { chỉ giải nén các mục đã biết, tên đã làm sạch – không bao giờ ghi ra ngoài thư mục tạm }
  TProfileUnzip = class
    Dir: string;
    Total: Int64;
    Got: Boolean;
    procedure OnCreate(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
    procedure OnDone(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
  end;

procedure TProfileUnzip.OnCreate(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
var
  n: string;
begin
  n := StringReplace(string(AItem.UTF8ArchiveFileName), '\', '/', [rfReplaceAll]);
  Total := Total + AItem.Size;
  if (AItem.Size < 0) or (Total > MAX_PROFILE) then
    raise Exception.Create('too large');
  if n = 'config.json' then
  begin
    Got := True;
    AStream := TFileStream.Create(Dir + 'config.json', fmCreate);
  end
  else if n = 'logo.png' then
    AStream := TFileStream.Create(Dir + 'logo.png', fmCreate)
  else if n = 'before.json' then
    AStream := TFileStream.Create(Dir + 'before.json', fmCreate)
  else if StartsStr('music/', n) and (TvSafeName(n, True) <> '') then
    AStream := TFileStream.Create(Dir + 'music' + PathDelim + TvSafeName(n, True), fmCreate)
  else if StartsStr('media/', n) and (TvSafeName(n) <> '') then
    AStream := TFileStream.Create(Dir + 'media' + PathDelim + TvSafeName(n), fmCreate)
  else
    AStream := TMemoryStream.Create;     // mục lạ: đọc rồi bỏ
end;

procedure TProfileUnzip.OnDone(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
begin
  FreeAndNil(AStream);
end;

function TTvProfile.LoadZip(const FN: string; out Err: string): Boolean;
const
  SUBS: array[0..1] of string = ('media', 'music');
var
  z: TUnZipper;
  h: TProfileUnzip;
  tmp, sub: string;
  sl: TStringList;
  d: TJSONData;
  sr: TSearchRec;
begin
  Result := False;
  Err := '';
  d := nil;
  tmp := FDir + 'nhap' + PathDelim;
  ForceDirectories(tmp + 'media');
  ForceDirectories(tmp + 'music');
  WipeDir(tmp);
  WipeDir(tmp + 'media' + PathDelim);
  WipeDir(tmp + 'music' + PathDelim);
  z := TUnZipper.Create;
  h := TProfileUnzip.Create;
  sl := TStringList.Create;
  try
    try
      h.Dir := tmp;
      z.UseUTF8 := True;
      z.FileName := FN;
      z.OnCreateStream := @h.OnCreate;
      z.OnDoneStream := @h.OnDone;
      z.UnZipAllFiles;
      if not h.Got then
        raise Exception.Create('config.json');
      sl.LoadFromFile(tmp + 'config.json');
      d := GetJSON(sl.Text);
      if not (d is TJSONObject) then
        raise Exception.Create('config.json');
      FJson.Free;
      FJson := TJSONObject(d);
      d := nil;
      Normalize;
      WipeDir(MediaDir);
      DeleteFile(LogoFile);
      if FileExists(tmp + 'logo.png') then
        RenameFile(tmp + 'logo.png', LogoFile);
      WipeDir(MusicDir);
      DeleteFile(FDir + 'truoc.json');
      if FileExists(tmp + 'before.json') and (Str('occasion') <> '') then
        RenameFile(tmp + 'before.json', FDir + 'truoc.json');
      for sub in SUBS do
        if FindFirst(tmp + sub + PathDelim + '*', faAnyFile, sr) = 0 then
        try
          repeat
            if (sr.Attr and faDirectory) = 0 then
              RenameFile(tmp + sub + PathDelim + sr.Name, FDir + sub + PathDelim + sr.Name);
          until FindNext(sr) <> 0;
        finally
          FindClose(sr);
        end;
      Changed;
      Result := True;
    except
      on E: Exception do
        Err := Format(_('File %s không phải hồ sơ tTVKit hoặc đã hỏng.'), [ExtractFileName(FN)]);
    end;
  finally
    d.Free;
    sl.Free;
    h.Free;
    z.Free;
    WipeDir(tmp + 'media' + PathDelim);
    WipeDir(tmp + 'music' + PathDelim);
    WipeDir(tmp);
  end;
end;

function TTvProfile.SaveZip(const FN: string; out Err: string): Boolean;
var
  z: TZipper;
  m, n: TStringArray;
  i: Integer;

  procedure Put(const Disk, Arc: string; Packed_: Boolean);
  var
    e: TZipFileEntry;
  begin
    e := z.Entries.AddFileEntry(Disk, Arc);
    e.UTF8ArchiveFileName := Arc;
    // ảnh / video đã nén sẵn
    if Packed_ then
      e.CompressionLevel := clnone;
  end;

begin
  Result := False;
  Err := '';
  n := Songs;
  z := TZipper.Create;
  try
    try
      FJson.Integers['songs'] := Length(n);     // để TV phân biệt hồ sơ không có nhạc với hồ sơ của bản cũ chưa biết nhạc
      try
        WriteJson;
      finally
        FJson.Delete('songs');
      end;
      z.UseLanguageEncoding := True;
      z.FileName := FN + '.tmp';
      Put(FDir + 'config.json', 'config.json', False);
      if HasLogo then
        Put(LogoFile, 'logo.png', True);
      m := MediaFiles;
      for i := 0 to High(m) do
        Put(MediaDir + m[i], 'media/' + m[i], True);
      for i := 0 to High(n) do
        Put(MusicDir + n[i], 'music/' + n[i], True);
      if (Str('occasion') <> '') and FileExists(FDir + 'truoc.json') then
        Put(FDir + 'truoc.json', 'before.json', False);
      z.ZipAllFiles;
      // ghi xong mới thay file cũ – mất điện giữa chừng không làm hỏng hồ sơ đang có
      if FileExists(FN) and not DeleteFile(FN) then
        raise Exception.Create(FN);
      if not RenameFile(FN + '.tmp', FN) then
        raise Exception.Create(FN);
      Result := True;
    except
      on E: Exception do
      begin
        DeleteFile(FN + '.tmp');
        Err := _('Không ghi được hồ sơ.') + LineEnding + E.Message;
      end;
    end;
  finally
    z.Free;
  end;
end;

function TTvProfile.Str(const K: string): string;
begin
  Result := FJson.Get(K, '');
end;

function TTvProfile.Int(const K: string): Integer;
begin
  Result := FJson.Get(K, 0);
end;

function TTvProfile.Num(const K: string): Double;
begin
  Result := FJson.Get(K, 0.0);
end;

function TTvProfile.Bool(const K: string): Boolean;
begin
  Result := FJson.Get(K, False);
end;

procedure TTvProfile.SetStr(const K, V: string);
begin
  if Str(K) = V then
    Exit;
  FJson.Strings[K] := V;
  Changed;
end;

procedure TTvProfile.SetInt(const K: string; V: Integer);
begin
  if Int(K) = V then
    Exit;
  FJson.Integers[K] := V;
  Changed;
end;

procedure TTvProfile.SetNum(const K: string; V: Double);
begin
  if Num(K) = V then
    Exit;
  FJson.Floats[K] := V;
  Changed;
end;

procedure TTvProfile.SetBool(const K: string; V: Boolean);
begin
  if Bool(K) = V then
    Exit;
  FJson.Booleans[K] := V;
  Changed;
end;

function TTvProfile.RuleCount: Integer;
begin
  Result := FJson.Arrays['schedule'].Count;
end;

function TTvProfile.RuleStr(I: Integer; const K: string): string;
begin
  Result := FJson.Arrays['schedule'].Objects[I].Get(K, '');
end;

procedure TTvProfile.SetRule(I: Integer; const K, V: string);
begin
  FJson.Arrays['schedule'].Objects[I].Strings[K] := V;
  Changed;
end;

procedure TTvProfile.AddRule(const AShow: string);
begin
  FJson.Arrays['schedule'].Add(TJSONObject.Create(['show', AShow, 'from', '', 'to', '', 'days', 'all', 'd1', '', 'd2', '']));
  Changed;
end;

procedure TTvProfile.DelRule(I: Integer);
begin
  FJson.Arrays['schedule'].Delete(I);
  Changed;
end;

procedure TTvProfile.MoveRule(I, Dir: Integer);
begin
  if (I + Dir < 0) or (I + Dir >= RuleCount) then
    Exit;
  FJson.Arrays['schedule'].Move(I, I + Dir);
  Changed;
end;

function TTvProfile.NoticeCount: Integer;
begin
  Result := FJson.Arrays['notices'].Count;
end;

function TTvProfile.Notice(I: Integer): TJSONObject;
begin
  Result := FJson.Arrays['notices'].Objects[I];
end;

procedure TTvProfile.NoticeAdd(const AText: string);
begin
  if NoticeCount < 50 then
    FJson.Arrays['notices'].Add(TJSONObject.Create(['text', AText, 'from', '', 'to', '', 'days', 'all']));
  Changed;
end;

procedure TTvProfile.NoticeDelete(I: Integer);
begin
  FJson.Arrays['notices'].Delete(I);
  Changed;
end;

procedure TTvProfile.NoticeSet(I: Integer; const K, V: string);
begin
  if Notice(I).Get(K, '') = V then
    Exit;
  Notice(I).Strings[K] := V;
  Changed;
end;

function TTvProfile.ActiveNotices(T: TDateTime): TStringArray;
var
  i, mi, wd: Integer;
  o: TJSONObject;
begin
  Result := nil;
  mi := HourOf(T) * 60 + MinuteOf(T);
  wd := DayOfTheWeek(T);
  for i := 0 to NoticeCount - 1 do
  begin
    o := Notice(i);
    if (Trim(o.Get('text', '')) <> '') and NoticeActive(o.Get('from', ''), o.Get('to', ''), o.Get('days', 'all'), mi, wd) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Trim(o.Get('text', ''));
    end;
  end;
end;

procedure CopyRaw(const Src, Dst: string);
var
  a, b: TFileStream;
begin
  a := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
  try
    b := TFileStream.Create(Dst, fmCreate);
    try
      if a.Size > 0 then
        b.CopyFrom(a, a.Size);
    finally
      b.Free;
    end;
  finally
    a.Free;
  end;
end;

{ cùng thứ tự với app TV (chữ thường, theo mã ký tự) – sắp mặc định của Windows theo ngôn ngữ máy nên có thể lệch với TV }
function ByTvName(L: TStringList; A, B: Integer): Integer;
begin
  Result := CompareStr(UTF8Encode(UnicodeLowerCase(UTF8Decode(L[A]))), UTF8Encode(UnicodeLowerCase(UTF8Decode(L[B]))));
end;

function ListDir(const Dir: string; Song: Boolean): TStringArray;
var
  sr: TSearchRec;
  L: TStringList;
  i: Integer;
begin
  Result := nil;
  L := TStringList.Create;
  try
    if FindFirst(Dir + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if ((sr.Attr and faDirectory) = 0) and ((Song and TvIsSong(sr.Name)) or (not Song and (TvMediaKind(sr.Name) <> #0))) then
          L.Add(sr.Name);
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
    L.CustomSort(@ByTvName);
    SetLength(Result, L.Count);
    for i := 0 to L.Count - 1 do
      Result[i] := L[i];
  finally
    L.Free;
  end;
end;

function TTvProfile.MediaFiles: TStringArray;
begin
  Result := ListDir(MediaDir, False);
end;

function TTvProfile.Songs: TStringArray;
begin
  Result := ListDir(MusicDir, True);
end;

function TTvProfile.YoutubeId: string;
begin
  Result := '';
  if (Str('layout') = 'video') and (Str('videoSrc') = 'youtube') then
    Result := TvYoutubeId(Str('youtube'));
end;

function TTvProfile.BackFiles: TStringArray;
var
  m: TStringArray;
  t: string;
  i: Integer;
begin
  Result := nil;
  if Str('layout') = 'video' then
  begin
    if YoutubeId <> '' then
      Exit;
    m := MediaFiles;
    for t in m do
      if TvMediaKind(t) = 'v' then
        Insert(t, Result, Length(Result));
    if Result = nil then
      Result := m;
  end
  else if Str('bgMode') = 'media' then
  begin
    Result := MediaFiles;
    // video đã chọn riêng cho widget thì không làm nền nữa
    if WidgetVideo and (Str('wvSrc') = 'file') then
      for i := High(Result) downto 0 do
        if Result[i] = Str('wvFile') then
          Delete(Result, i, 1);
  end;
end;

procedure TTvProfile.SetOccasion(const Id: string);
var
  o: TJSONObject;
  d: TJSONData;
  sl: TStringList;
  k: string;
begin
  sl := TStringList.Create;
  o := nil;
  d := nil;
  try
    if TvOccasionIndex(Id) >= 0 then
    begin
      if (Str('occasion') = '') and not FView then
      begin
        o := TJSONObject.Create;
        for k in TV_OCC_KEYS do
          o.Add(k, FJson.Elements[k].Clone);
        sl.Text := o.AsJSON;
        sl.SaveToFile(FDir + 'truoc.json');
      end;
      TvOccasionApply(FJson, Id);
    end
    else if Str('occasion') <> '' then
    begin
      try
        if FileExists(FDir + 'truoc.json') then
        begin
          sl.LoadFromFile(FDir + 'truoc.json');
          d := GetJSON(sl.Text);
        end;
      except
        d := nil;
      end;
      if d is TJSONObject then
      begin
        for k in TV_OCC_KEYS do
          if TJSONObject(d).Find(k) <> nil then
            FJson.Elements[k] := TJSONObject(d).Elements[k].Clone;
      end
      else
      begin
        // không còn bản gốc (hồ sơ lấy từ TV đời cũ): về bố cục mặc định
        FJson.Strings['occasion'] := '';
        FJson.Strings['layout'] := 'center';
        FJson.Strings['effect'] := 'none';
      end;
      if not FView then
        DeleteFile(FDir + 'truoc.json');
      Normalize;
    end;
  finally
    d.Free;
    o.Free;
    sl.Free;
  end;
  Changed;
end;

function TTvProfile.AddSong(const Src: string; out Err: string): Boolean;
var
  n, b, e: string;
  k: Integer;
  st: TFileStream;
  sz: Int64;
begin
  Result := False;
  Err := '';
  n := TvSafeName(Src, True);
  if n = '' then
  begin
    Err := Format(_('Không dùng được %s – chọn file nhạc MP3, M4A, AAC, OGG, OPUS, FLAC hoặc WAV.'), [ExtractFileName(Src)]);
    Exit;
  end;
  try
    st := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
    try
      sz := st.Size;
    finally
      st.Free;
    end;
    if sz > 200 * 1000 * 1000 then
    begin
      Err := Format(_('%s lớn hơn 200 MB – TV không nhận.'), [ExtractFileName(Src)]);
      Exit;
    end;
    b := ChangeFileExt(n, '');
    e := ExtractFileExt(n);
    k := 1;
    while FileExists(MusicDir + n) do
    begin
      Inc(k);
      n := b + '-' + IntToStr(k) + e;
    end;
    CopyRaw(Src, MusicDir + n + '.part');
    if not RenameFile(MusicDir + n + '.part', MusicDir + n) then
      raise Exception.Create(n);
    Touch;
    Result := True;
  except
    on Ex: Exception do
    begin
      DeleteFile(MusicDir + n + '.part');
      Err := Format(_('Không thêm được %s.'), [ExtractFileName(Src)]) + LineEnding + Ex.Message;
    end;
  end;
end;

procedure TTvProfile.DeleteSong(const Name: string);
begin
  DeleteFile(MusicDir + ExtractFileName(Name));
  Touch;
end;

{ thu vừa MaxW × MaxH, không phóng to }
function FitDown(const R: TRaster; MaxW, MaxH: Integer): TRaster;
var
  f: Double;
begin
  f := Min(1, Min(MaxW / R.W, MaxH / R.H));
  if f >= 1 then
    Result := R
  else
    Result := RasterScale(R, Max(1, Round(R.W * f)), Max(1, Round(R.H * f)));
end;

function TTvProfile.AddMedia(const Src: string; out Err: string): Boolean;
var
  n, b, e: string;
  k: Integer;
  r: TRaster;
  st: TFileStream;
  sz: Int64;
begin
  Result := False;
  Err := '';
  n := TvSafeName(Src);
  if n = '' then
  begin
    Err := Format(_('Không dùng được %s – chọn ảnh JPG, PNG, WebP hoặc video MP4, WebM, MKV, MOV.'), [ExtractFileName(Src)]);
    Exit;
  end;
  try
    st := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
    try
      sz := st.Size;
    finally
      st.Free;
    end;
    if sz > 1024 * 1024 * 1024 then
    begin
      Err := Format(_('%s lớn hơn 1 GB – TV không nhận.'), [ExtractFileName(Src)]);
      Exit;
    end;
    r.W := 0;
    e := LowerCase(ExtractFileExt(n));
    if (TvMediaKind(n) = 'i') and (e <> '.webp') then
    begin
      if not RasterLoad(Src, MAX_W, MAX_H, r, Err) then
        Exit;
      // ảnh lớn được lưu lại thành JPG đã xoay đúng chiều; ảnh vừa thì chép nguyên
      if (sz > 6 * 1024 * 1024) or r.Turned or (r.W > MAX_W) or (r.H > MAX_H) then
      begin
        n := ChangeFileExt(n, '.jpg');
        r := FitDown(r, MAX_W, MAX_H);
      end
      else
        r.W := 0;
    end;
    b := ChangeFileExt(n, '');
    e := ExtractFileExt(n);
    k := 1;
    while FileExists(MediaDir + n) do
    begin
      Inc(k);
      n := b + '-' + IntToStr(k) + e;
    end;
    if r.W > 0 then
    begin
      RasterSave(r, MediaDir + n + '.part', False);
      if not RenameFile(MediaDir + n + '.part', MediaDir + n) then
        raise Exception.Create(n);
    end
    else
    begin
      CopyRaw(Src, MediaDir + n + '.part');
      if not RenameFile(MediaDir + n + '.part', MediaDir + n) then
        raise Exception.Create(n);
    end;
    Touch;
    Result := True;
  except
    on Ex: Exception do
    begin
      DeleteFile(MediaDir + n + '.part');
      Err := Format(_('Không thêm được %s.'), [ExtractFileName(Src)]) + LineEnding + Ex.Message;
    end;
  end;
end;

procedure TTvProfile.DeleteMedia(const Name: string);
begin
  DeleteFile(MediaDir + ExtractFileName(Name));
  Touch;
end;

function TTvProfile.SetLogo(const Src: string; out Err: string): Boolean;
var
  r: TRaster;
begin
  Result := RasterLoad(Src, 1360, 480, r, Err);
  if not Result then
    Exit;
  try
    RasterSave(FitDown(r, 1360, 1360), LogoFile, True);
    Touch;
  except
    on E: Exception do
    begin
      Err := E.Message;
      Result := False;
    end;
  end;
end;

procedure TTvProfile.DeleteLogo;
begin
  DeleteFile(LogoFile);
  Touch;
end;

function WifiEsc(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
  begin
    if S[i] in ['\', ';', ',', ':', '"'] then
      Result := Result + '\';
    Result := Result + S[i];
  end;
end;

function TvWifiText(const Ssid, Pass: string): string;
begin
  if Trim(Ssid) = '' then
    Result := ''
  else if Pass = '' then
    Result := 'WIFI:T:nopass;S:' + WifiEsc(Ssid) + ';;'
  else
    Result := 'WIFI:T:WPA;S:' + WifiEsc(Ssid) + ';P:' + WifiEsc(Pass) + ';;';
end;

function TTvProfile.QrText: string;
begin
  Result := '';
  if Str('qr') = 'link' then
    Result := Str('qrLink')
  // đã có widget Wi-Fi thì không hiện trùng ở góc
  else if (Str('qr') = 'wifi') and ((Str('layout') = 'float') or (Str('layout') = 'video') or not HasWidget('wifi')) then
    Result := TvWifiText(Str('ssid'), Str('wifiPass'));
end;

{ ───────── TTvLink ───────── }

type
  { bọc dữ liệu gửi đi để đếm phần trăm và dừng giữa chừng }
  TSendStream = class(TStream)
  private
    FSrc: TStream;
    FLink: TTvLink;
  protected
    function GetSize: Int64; override;
  public
    constructor Create(ASrc: TStream; ALink: TTvLink);
    function Read(var Buffer; Count: LongInt): LongInt; override;
    function Write(const Buffer; Count: LongInt): LongInt; override;
    function Seek(const Offset: Int64; Origin: TSeekOrigin): Int64; override;
  end;

constructor TSendStream.Create(ASrc: TStream; ALink: TTvLink);
begin
  inherited Create;
  FSrc := ASrc;
  FLink := ALink;
end;

function TSendStream.GetSize: Int64;
begin
  Result := FSrc.Size;
end;

function TSendStream.Read(var Buffer; Count: LongInt): LongInt;
begin
  if FLink.FStop then
    raise Exception.Create('cancel');
  Result := FSrc.Read(Buffer, Count);
  FLink.FSent := FSrc.Position;
end;

function TSendStream.Write(const Buffer; Count: LongInt): LongInt;
begin
  Result := 0;
end;

function TSendStream.Seek(const Offset: Int64; Origin: TSeekOrigin): Int64;
begin
  Result := FSrc.Seek(Offset, Origin);
end;

procedure TTvLink.Cancel;
begin
  FStop := True;
  // dừng cả yêu cầu đang chạy (TFPHTTPClient xem cờ này giữa các lần đọc / ghi) – không đợi hết hạn 120 giây
  GLinkLock.Enter;
  try
    if FCur <> nil then
      TFPHTTPClient(FCur).Terminate;
  finally
    GLinkLock.Leave;
  end;
end;

procedure TTvLink.OnRecv(Sender: TObject; const ContentLength, CurrentPos: Int64);
begin
  if (CurrentPos > FRespCap) or (ContentLength > FRespCap) or FStop then
    TFPHTTPClient(Sender).Terminate;
end;

function TTvLink.Percent: Integer;
begin
  if FTotal <= 0 then
    Result := 0
  else
    Result := EnsureRange(FSent * 100 div FTotal, 0, 100);
end;

function TvOfLine(const T: string): string;
begin
  Result := Trim(Copy(T, 1, Pos(#9, T + #9) - 1));
  if AnsiEndsStr(':' + IntToStr(TV_PORT), Result) then
    SetLength(Result, Length(Result) - 5);
end;

{ khóa ghép TV lưu mã hóa cùng chỗ với mật khẩu máy đã tin (saved_pass.dat) }
function PairKeyOf(const Addr: string): string;
begin
  Result := 'tv:' + LowerCase(Trim(Addr));   {noi18n}
  if Pos(':', Addr) = 0 then
    Result := Result + ':' + IntToStr(TV_PORT);
end;

{ khóa của bố mẹ nằm cạnh khóa ghép }
function FamKeyOf(const Addr: string): string;
begin
  Result := 'fam-' + PairKeyOf(Addr);   {noi18n}
end;

function TTvLink.SetTarget(const Addr, Pin: string; out Err: string): Boolean;
var
  a, h: string;
  p, port, i: Integer;
  bad: Boolean;
begin
  Result := False;
  Err := '';
  a := Trim(Addr);
  FPin := '';
  for i := 1 to Length(Pin) do
    if Pin[i] in ['0'..'9'] then
      FPin := FPin + Pin[i];
  FToken := '';
  FStop := False;
  FMoved := False;
  FMovedTo := '';
  FSent := 0;
  FTotal := 0;
  if StartsText('http://', a) then
    Delete(a, 1, 7);
  p := Pos('#', a);
  if p > 0 then
  begin
    if FPin = '' then
      FPin := Trim(Copy(a, p + 1, 20));
    a := Copy(a, 1, p - 1);
  end;
  p := Pos('/', a);
  if p > 0 then
    a := Copy(a, 1, p - 1);
  port := TV_PORT;
  p := Pos(':', a);
  h := a;
  if p > 0 then
  begin
    h := Copy(a, 1, p - 1);
    if not TryStrToInt(Copy(a, p + 1, 10), port) then
      port := 0;
  end;
  bad := h = '';
  for i := 1 to Length(h) do
    if not (h[i] in ['a'..'z', 'A'..'Z', '0'..'9', '.', '-']) then
      bad := True;
  if bad or (port < 1) or (port > 65535) then
  begin
    Err := _('Địa chỉ TV chưa đúng – nhập như trên màn hình TV, VD 192.168.1.20 hoặc 192.168.1.20:8765.');
    Exit;
  end;
  FBase := 'http://' + h + ':' + IntToStr(port);
  FFam := SavedPassword(FamKeyOf(Copy(FBase, 8, 200)));
  FFromStore := False;
  if FPin = '' then
  begin
    // TV đã ghép trước đó: dùng khóa ghép, không cần PIN
    FToken := SavedPassword(PairKey);
    FFromStore := FToken <> '';
  end;
  if (Length(FPin) <> 6) and (FToken = '') then
  begin
    Err := _('Nhập mã PIN 6 số đang hiện trên TV. TV đang chiếu tTVKit thì bấm OK trên remote để thấy mã. Chỉ cần nhập một lần cho mỗi TV.');
    Exit;
  end;
  Result := True;
end;

function TTvLink.PairKey: string;
begin
  Result := PairKeyOf(Copy(FBase, 8, 200));
end;

procedure TTvLink.SetFam(const Key: string);
begin
  FFam := Key;
  SavePassword(FamKeyOf(Copy(FBase, 8, 200)), Key);
end;

procedure TTvLink.DropToken;
var
  f: TTvFound;
  h: string;
begin
  // TV ở địa chỉ này là TV KHÁC (DHCP cấp lại IP) → 401 là đúng, nhưng không xoá khoá ghép của TV thật
  h := Copy(FBase, 8, 200);
  h := Copy(h, 1, Pos(':', h + ':') - 1);
  f := Default(TTvFound);
  if (FToken <> '') and TvWho(h, f) and (f.Id <> '') and (f.Id <> TvIdOf(FToken)) then
  begin
    FToken := '';
    FFromStore := False;
    Exit;
  end;
  FToken := '';
  if FFromStore or (SavedPassword(PairKey) <> '') then
    ForgetPassword(PairKey);
  FFromStore := False;
end;

{ trả về mã HTTP; 0 = không tới được TV (Err có lý do) }
function TTvLink.Call(const Method, Path: string; Body, Resp: TStream; out Err: string): Integer;
var
  c: TFPHTTPClient;
  snd: TSendStream;
begin
  Result := 0;
  Err := '';
  snd := nil;
  c := TFPHTTPClient.Create(nil);
  try
    c.ConnectTimeout := 6000;
    c.IOTimeout := 120000;
    c.AllowRedirect := False;
    // hồ sơ tải về (tệp) tới MAX_PROFILE; trả lời JSON / ảnh không quá 64 MB
    if Resp is TFileStream then FRespCap := MAX_PROFILE else FRespCap := 64 * 1024 * 1024;
    c.OnDataReceived := @OnRecv;
    GLinkLock.Enter;
    FCur := c;
    GLinkLock.Leave;
    if FStop then
      c.Terminate;
    if FToken <> '' then
      c.AddHeader('X-Token', FToken);
    if FFam <> '' then
      c.AddHeader('X-Family', FFam);
    if Body <> nil then
    begin
      Body.Position := 0;
      snd := TSendStream.Create(Body, Self);
      c.RequestBody := snd;
      FSent := 0;
      FTotal := Body.Size;
      c.AddHeader('Content-Type', 'application/octet-stream');
    end;
    try
      c.HTTPMethod(Method, FBase + Path, Resp, []);
      Result := c.ResponseStatusCode;
    except
      on E: Exception do
      begin
        Err := Format(_('Không kết nối được TV tại %s. Kiểm tra: TV đang mở app tDesKit, máy tính và TV cùng mạng, địa chỉ đúng như trên màn hình TV.'),
          [Copy(FBase, 8, 100)]) + LineEnding + E.Message;
      end;
    end;
  finally
    GLinkLock.Enter;
    FCur := nil;
    GLinkLock.Leave;
    c.Free;
    snd.Free;
  end;
end;

function StatusErr(Code: Integer): string;
begin
  case Code of
    401: Result := _('TV không còn ghép với máy này – nhập mã PIN đang hiện trên TV (TV đang chiếu tTVKit thì bấm OK trên remote để thấy mã).');
    404: Result := _('App trên TV là bản cũ, chưa có tính năng này – cài bản tDesKit mới lên TV.');
    403: Result := _('Sai mã PIN. Sai 5 lần thì TV tự đổi mã – xem lại mã đang hiện trên TV.');
    413: Result := _('Hồ sơ quá lớn, TV không nhận.');
    422: Result := _('TV báo hồ sơ bị hỏng – thử gửi lại.');
    507: Result := _('TV hết chỗ trống – xóa bớt ảnh, video.');
  else
    Result := Format(_('TV trả lời lỗi %d – kiểm tra app tDesKit trên TV là bản mới.'), [Code]);
  end;
end;

function TTvLink.EnsureLogin(out Err: string): Boolean;
var
  b: TStringStream;
  r: TStringStream;
  code: Integer;
  d: TJSONData;
begin
  Result := FToken <> '';
  if Result then
    Exit;
  b := TStringStream.Create('{"pin":"' + FPin + '"}');
  r := TStringStream.Create('');
  d := nil;
  try
    code := Call('POST', '/api/login', b, r, Err);
    if code = 0 then
      Exit;
    if code <> 200 then
    begin
      Err := StatusErr(code);
      Exit;
    end;
    try
      d := GetJSON(r.DataString);
      if d is TJSONObject then
        FToken := TJSONObject(d).Get('token', '');
    except
      FToken := '';
    end;
    // khoá ghép đúng dạng 48 hex thường (như PairReceiver) – chuỗi lạ không lưu, không đặt vào header X-Token
    if not TvTokenOk(FToken) then
      FToken := '';
    Result := FToken <> '';
    if Result then
      SavePassword(PairKey, FToken);
    if not Result then
      Err := _('Máy ở địa chỉ này không phải TV đang mở tDesKit.');
  finally
    d.Free;
    r.Free;
    b.Free;
  end;
end;

function TTvLink.Stopped: Boolean;
begin
  Result := FStop;
end;

{ TV đã ghép mà không thấy ở địa chỉ cũ (bộ phát mạng đổi IP): dò trong mạng đúng TV đó theo mã nhận diện. Mỗi lần đặt địa chỉ chỉ dò một lần }
function TTvLink.Relocate: Boolean;
var
  l: TTvFounds;
  f: TTvFound;
  i: Integer;
  h, t: string;
  z: TStringList;
begin
  Result := False;
  h := Copy(FBase, 8, 200);
  if FMoved or FStop or not FFromStore or (FToken = '') or not AnsiEndsStr(':' + IntToStr(TV_PORT), h) or
    not LanIp(Copy(h, 1, Pos(':', h) - 1)) then
    Exit;
  FMoved := True;
  // hỏi lại đúng địa chỉ cũ trước (thường chỉ là một lần nối hụt) – dò cả mạng mất vài giây tới vài chục giây
  f := Default(TTvFound);
  if TvWho(Copy(h, 1, Pos(':', h) - 1), f) and (f.Id = TvIdOf(FToken)) then
    Exit(True);
  l := TvScan(True, @Stopped);
  for i := 0 to High(l) do
    if l[i].Id = TvIdOf(FToken) then
    begin
      t := '';
      z := TStringList.Create;
      try
        LoadTvList(z);
        for h in z do
          if SameText(TvOfLine(h), TvOfLine(Copy(FBase, 8, 200))) then
            t := Copy(h, Pos(#9, h + #9) + 1, 100);
      finally
        z.Free;
      end;
      t := IfThen(l[i].Name <> '', l[i].Name, t);
      h := Copy(FBase, 8, 200);
      // vẫn đúng địa chỉ cũ (Wi-Fi TV chập chờn / app TV vừa khởi động lại): thử lại là được, KHÔNG đụng tới bộ nhớ –
      // ForgetTv(cũ) xoá đúng khoá ghép vừa lưu (cùng địa chỉ) → lần sau TV đòi PIN, mất khỏi danh sách TV đã dùng
      if SameText(TvOfLine(h), l[i].Ip) then
        Exit(True);
      SaveTvPair(l[i].Ip, FToken);
      SaveTvAddr(l[i].Ip, t);
      ForgetTv(h);
      FBase := 'http://' + l[i].Ip + ':' + IntToStr(TV_PORT);   {noi18n}
      FMovedTo := l[i].Ip;
      if FFam <> '' then
        SetFam(FFam);
      Exit(True);
    end;
end;

function TTvLink.Ask(const Method, Path: string; Body, Resp: TStream; out Err: string): Boolean;
var
  code: Integer;
begin
  Result := False;
  if not EnsureLogin(Err) then
    Exit;
  code := Call(Method, Path, Body, Resp, Err);
  if (code = 0) and Relocate then
  begin
    if Resp <> nil then
    begin
      Resp.Size := 0;   // bỏ phần đã nhận dở của lần hụt – không ghép vào sau (tệp hồ sơ hỏng)
      Resp.Position := 0;
    end;
    code := Call(Method, Path, Body, Resp, Err);
  end;
  if (code >= 200) and (code < 300) then
    Exit(True);
  if code = 401 then
    DropToken;
  if code <> 0 then
    Err := StatusErr(code);
end;

function TTvLink.Send(const ZipFile: string; out Err: string): Boolean;
var
  f: TFileStream;
  r: TMemoryStream;
begin
  f := TFileStream.Create(ZipFile, fmOpenRead or fmShareDenyNone);
  r := TMemoryStream.Create;
  try
    Result := Ask('PUT', '/api/profile', f, r, Err);
  finally
    r.Free;
    f.Free;
  end;
end;

function TTvLink.Fetch(const ZipFile: string; out Err: string): Boolean;
var
  f: TFileStream;
begin
  f := TFileStream.Create(ZipFile, fmCreate);
  try
    Result := Ask('GET', '/api/profile', nil, f, Err);
  finally
    f.Free;
  end;
end;

function TTvLink.Photo(Id: Integer; Resp: TStream; out Err: string): Boolean;
begin
  Result := Ask('GET', '/api/live/photo?id=' + IntToStr(Id), nil, Resp, Err);
end;

function TTvLink.ShowPreview(out Err: string): Boolean;
var
  r: TMemoryStream;
begin
  r := TMemoryStream.Create;
  try
    Result := Ask('POST', '/api/preview', nil, r, Err);
  finally
    r.Free;
  end;
end;

function TTvLink.AskJson(const Method, Path, Body: string; out O: TJSONObject; out Code: Integer; out Err: string): Boolean;
var
  b: TStringStream;
begin
  b := nil;
  if Body <> '' then
    b := TStringStream.Create(Body);
  try
    Result := AskRaw(Method, Path, b, O, Code, Err);
  finally
    b.Free;
  end;
end;

function TTvLink.AskRaw(const Method, Path: string; Body: TStream; out O: TJSONObject; out Code: Integer; out Err: string): Boolean;
var
  r: TStringStream;
  d: TJSONData;
begin
  Result := False;
  O := nil;
  Code := 0;
  FErrName := '';
  if not EnsureLogin(Err) then
    Exit;
  r := TStringStream.Create('');
  try
    Code := Call(Method, Path, Body, r, Err);
    if (Code = 0) and Relocate then
    begin
      r.Size := 0;
      r.Position := 0;
      Code := Call(Method, Path, Body, r, Err);
    end;
    if Code = 401 then
      DropToken;
    if (Code < 200) or (Code > 299) then
    begin
      if Code <> 0 then
        Err := StatusErr(Code);
      d := nil;
      try
        d := GetJSON(r.DataString);
        if d is TJSONObject then
          FErrName := TJSONObject(d).Get('error', '');
      except
      end;
      d.Free;
      Exit;
    end;
    d := nil;
    try
      d := GetJSON(r.DataString);
    except
    end;
    if d is TJSONObject then
      O := TJSONObject(d)
    else
    begin
      d.Free;
      O := TJSONObject.Create;
    end;
    Result := True;
  finally
    r.Free;
  end;
end;

{ lý do TV báo về → câu cho người dùng trên máy tính }
function ShareErrText(const E: string): string;
begin
  case E of
    'code': Result := _('TV vào trễ: mã tham gia không còn đúng. Bấm chiếu lại.');
    'blocked': Result := _('Máy này đang khóa địa chỉ của TV vì nhập sai mã nhiều lần – chờ ít phút.');
    'identity': Result := _('TV nối tới một máy khác, không phải máy này – kiểm tra địa chỉ mạng.');
    'decoder': Result := _('TV không giải mã được cỡ hình này – dừng trình chiếu rồi bấm Chiếu lên TV lại để tDesKit thu nhỏ cho vừa.');
  else
    Result := _('TV không nối ngược được về máy này. Cho phép tDesKit qua tường lửa Windows (mạng Riêng tư) và kiểm tra hai máy cùng mạng.');
  end;
end;

function TTvLink.CastShare(const Host: string; Port: Integer; const Code, Fp: string; out Err: string): Boolean;
var
  o, cmd: TJSONObject;
  http, n: Integer;
  sk, pk, tv, k, st: string;
  t0: QWord;
begin
  Result := False;
  for n := 1 to 2 do
  begin
    if not AskJson('GET', '/api/share', '', o, http, Err) then
      Exit;
    try
      tv := HexToBin(o.Get('key', ''));
    finally
      o.Free;
    end;
    if Length(tv) <> 32 then
    begin
      Err := StatusErr(404);
      Exit;
    end;
    sk := RandomBytes(32);
    pk := X25519Public(sk);
    k := X25519Shared(sk, tv);
    if k = '' then
    begin
      Err := StatusErr(400);
      Exit;
    end;
    k := HmacSha256(k, BCat(['tdk tv share', pk, tv]));   {noi18n}
    cmd := TJSONObject.Create(['host', Host, 'port', Port, 'code', Code, 'fp', Fp]);   {noi18n}
    try
      st := AeadSeal(k, StringOfChar(#0, 12), cmd.AsJSON, '');
    finally
      cmd.Free;
    end;
    if AskJson('POST', '/api/share', '{"k":"' + BinToHexStr(pk) + '","d":"' + BinToHexStr(st) + '"}', o, http, Err) then
    begin
      o.Free;
      Break;
    end;
    if (http <> 409) or (n = 2) then   // 409: app trên TV vừa mở lại, khóa đã đổi
      Exit;
  end;
  t0 := GetTickCount64;
  while not FStop and (GetTickCount64 - t0 < 25000) do
  begin
    Sleep(400);
    if not AskJson('GET', '/api/share', '', o, http, Err) then
      Exit;
    try
      st := o.Get('state', '');
      k := o.Get('error', '');
    finally
      o.Free;
    end;
    if st = 'playing' then
      Exit(True);
    if st = 'error' then
    begin
      Err := ShareErrText(k);
      Exit;
    end;
    if (st = 'idle') and (GetTickCount64 - t0 > 5000) then
    begin
      Err := _('TV đã thoát khỏi màn hình trình chiếu.');
      Exit;
    end;
  end;
  Err := ShareErrText('');
end;

function UpdErrText(const E: string): string;
begin
  case E of
    'old': Result := _('Tệp APK không mới hơn bản đang chạy trên TV.');
    'app': Result := _('Tệp này không phải app tDesKit cho Android TV.');
    'key': Result := _('Tệp APK ký bằng khóa khác với bản trên TV nên không cập nhật đè được – chỉ dùng bản phát hành chính thức.');
    'file': Result := _('Tệp APK bị hỏng.');
    'busy': Result := _('TV đang cập nhật – chờ xong rồi thử lại.');
    'cancelled': Result := _('Việc cài đã bị hủy trên TV.');
    'blocked': Result := _('TV chặn cài ứng dụng. Trên TV, cho phép tDesKit cài ứng dụng không rõ nguồn gốc rồi thử lại.');
    'disk': Result := _('TV hết chỗ trống – xóa bớt ảnh, video.');
  else
    Result := _('TV không cài được bản mới.');
  end;
end;

function TTvLink.TvName: string;
var
  o: TJSONObject;
  code: Integer;
  e: string;
begin
  Result := '';
  if AskJson('GET', '/api/app', '', o, code, e) then
  try
    Result := TvCleanName(o.Get('name', ''));
  finally
    o.Free;
  end;
end;

function TTvLink.AppsOnTv(L: TStrings; out Err: string): Boolean;
var
  o: TJSONObject;
  code, i: Integer;
  d: TJSONData;
begin
  Result := AskJson('GET', '/api/state', '', o, code, Err);
  if not Result then
    Exit;
  try
    L.Clear;
    d := o.Find('apps');
    if d is TJSONArray then
      for i := 0 to TJSONArray(d).Count - 1 do
        if TJSONArray(d)[i] is TJSONObject then
          with TJSONObject(TJSONArray(d)[i]) do
            L.Add(Get('pkg', '') + #9 + StringReplace(Get('label', ''), #9, ' ', [rfReplaceAll]));
  finally
    o.Free;
  end;
end;

function TTvLink.Paired(const Addr: string): Boolean;
begin
  Result := (Trim(Addr) <> '') and (SavedPassword(PairKeyOf(Addr)) <> '');
end;

function TTvLink.AppVersionOnTv(out Ver: string; out Err: string): Boolean;
var
  o: TJSONObject;
  code: Integer;
begin
  Ver := '';
  Result := AskJson('GET', '/api/app', '', o, code, Err);
  if not Result then
    Exit;
  Ver := o.Get('version', '');
  o.Free;
end;

function TTvLink.PushApp(const Apk: string; out NewVer: string; out Asking: Boolean; out Err: string): Boolean;
var
  f: TFileStream;
  r: TStringStream;
  o: TJSONObject;
  d: TJSONData;
  old, st, e, x: string;
  code: Integer;
  t0: QWord;
begin
  Result := False;
  Asking := False;
  NewVer := '';
  if not AppVersionOnTv(old, Err) then
    Exit;
  f := TFileStream.Create(Apk, fmOpenRead or fmShareDenyNone);
  r := TStringStream.Create('');
  try
    code := Call('PUT', '/api/update', f, r, Err);
    if code = 422 then
    begin
      e := '';
      d := nil;
      try
        d := GetJSON(r.DataString);
        if d is TJSONObject then
          e := TJSONObject(d).Get('error', '');
      except
      end;
      d.Free;
      Err := UpdErrText(e);
      Exit;
    end;
    if code <> 200 then
    begin
      if code <> 0 then
        Err := StatusErr(code);
      Exit;
    end;
  finally
    r.Free;
    f.Free;
  end;
  // app trên TV tự tắt khi thay bản: mất kết nối lúc này là bình thường; app mở lại thì đọc được số bản mới
  t0 := GetTickCount64;
  while not FStop and (GetTickCount64 - t0 < 90000) do
  begin
    Sleep(1500);
    if not AskJson('GET', '/api/app', '', o, code, x) then
      Continue;
    try
      NewVer := o.Get('version', '');
      st := o.Get('state', '');
      e := o.Get('error', '');
    finally
      o.Free;
    end;
    if NewVer <> old then
      Exit(True);
    NewVer := '';
    if st = 'error' then
    begin
      Err := UpdErrText(e);
      Exit;
    end;
    if st = 'confirm' then
    begin
      Asking := True;
      Exit(True);
    end;
  end;
  // TV đã nhận và đang cài nhưng app chưa tự mở lại – không coi là lỗi
  Result := not FStop;
end;

function FetchTvApp(const Cur, Dir: string; out Ver, Apk, Err: string): Boolean;
const
  URL = 'https://github.com/tinsoftware/tDesKit-releases/releases/download/tv/tDesKit-TV-update.json';   {noi18n}
var
  js, fn, u, o: string;
  sl: TStringList;
  d: TJSONData;
  a: TJSONObject;
  sha: string;
begin
  Result := False;
  Ver := '';
  Apk := '';
  Err := '';
  js := IncludeTrailingPathDelimiter(Dir) + 'tv-update.json';
  if RunCapture(CurlExe, ['-sS', '-L', '-f', '-m', '30', '-A', AppName + '/' + AppVersion, '-o', js, URL], o, 40000) <> 0 then
  begin
    Err := _('Chưa tải được thông tin bản mới của app TV (chưa có bản phát hành, hoặc máy này không vào được github.com).');
    Exit;
  end;
  u := '';
  sha := '';
  d := nil;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(js);
      d := GetJSON(sl.Text);
      Ver := TJSONObject(d).Get('version', '');
      a := TJSONObject(d).Arrays['assets'].Objects[0];
      u := a.Get('url', '');
      sha := LowerCase(a.Get('sha256', ''));
    except
    end;
  finally
    d.Free;
    sl.Free;
    SysUtils.DeleteFile(js);
  end;
  if (Ver = '') or (Length(sha) <> 64) or not StartsText('https://', u) then
  begin
    Err := _('Thông tin bản mới của app TV không đúng dạng.');
    Exit;
  end;
  if CompareVersion(Ver, Cur) <= 0 then
    Exit(True);
  fn := IncludeTrailingPathDelimiter(Dir) + 'tDesKit-TV.apk';
  if (RunCapture(CurlExe, ['-sS', '-L', '-f', '-m', '600', '-A', AppName + '/' + AppVersion, '-o', fn, u], o, 610000) <> 0) or
    (Sha256File(fn) <> sha) then
  begin
    SysUtils.DeleteFile(fn);
    Err := _('Tải bản mới của app TV không trọn vẹn – thử lại.');
    Exit;
  end;
  Apk := fn;
  Result := True;
end;

function TvUpdateResult(const OldVer, NewVer: string; Asking: Boolean): string;
begin
  if Asking then
    Result := _('TV đang hỏi việc cài bản mới – dùng remote làm theo hộp thoại trên TV.')
  else if NewVer <> '' then
    Result := Format(_('Đã cập nhật app trên TV: %s → %s.'), [OldVer, NewVer])
  else
    Result := _('TV đã nhận bản mới và đang cài. Cài xong, mở lại app tDesKit trên TV nếu nó chưa tự mở.');
end;

function TvAddrFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'tv' + PathDelim + 'tv.txt';
end;

procedure LoadTvList(L: TStrings);
var
  i: Integer;
begin
  L.Clear;
  if FileExists(TvAddrFile) then
  try
    L.LoadFromFile(TvAddrFile);
  except
    L.Clear;
  end;
  for i := L.Count - 1 downto 0 do
    if Trim(L[i]) = '' then
      L.Delete(i);
end;

function SavedTvIps: TStringArray;
var
  l: TStringList;
  h: string;
begin
  Result := nil;
  l := TStringList.Create;
  try
    LoadTvList(l);
    for h in l do
      Insert(Copy(h, 1, Pos(':', StringReplace(h, #9, ':', []) + ':') - 1), Result, Length(Result));
  finally
    l.Free;
  end;
end;

{ tên TV do thiết bị gửi về: một dòng, không ký tự điều khiển (xuống dòng chèn mục giả vào danh sách TV), tối đa 80 ký tự }
function TvCleanName(const T: string): string;
var
  i: Integer;
begin
  Result := Trim(Copy(T, 1, 80));
  for i := 1 to Length(Result) do
    if Result[i] < ' ' then
      Result[i] := ' ';
end;

function TvTokenOk(const T: string): Boolean;
var
  i: Integer;
begin
  Result := Length(T) = 48;
  if Result then
    for i := 1 to 48 do
      if not (T[i] in ['0'..'9', 'a'..'f']) then
        Exit(False);
end;

procedure WriteTvList(L: TStrings);
begin
  // ghi vào tệp tạm rồi đổi tên (SaveFileSecure) – người đọc 5 lần / giây không bao giờ thấy tệp rỗng giữa chừng
  try
    SaveFileSecure(TvAddrFile, L.Text);
  except
  end;
end;

function LoadTvAddr: string;
var
  L: TStringList;
begin
  Result := '';
  L := TStringList.Create;
  try
    LoadTvList(L);
    if L.Count > 0 then
      Result := TvOfLine(L[0]);
  finally
    L.Free;
  end;
end;

procedure TvHostPort(const Addr: string; out Host: string; out Port: Integer);
var
  a: string;
  p: Integer;
begin
  a := Trim(Addr);
  if StartsText('http://', a) then
    Delete(a, 1, 7);
  p := Pos('#', a);
  if p > 0 then
    a := Copy(a, 1, p - 1);
  p := Pos('/', a);
  if p > 0 then
    a := Copy(a, 1, p - 1);
  Port := TV_PORT;
  Host := a;
  p := Pos(':', a);
  if p > 0 then
  begin
    Host := Copy(a, 1, p - 1);
    if not TryStrToInt(Copy(a, p + 1, 10), Port) then
      Port := 0;
  end;
end;

function TvPairedId(const Addr: string): string;
var
  t: string;
begin
  t := SavedPassword(PairKeyOf(Addr));
  if t = '' then
    Result := ''
  else
    Result := TvIdOf(t);
end;

function TvNameOf(const Addr: string): string;
var
  L: TStringList;
  i: Integer;
begin
  Result := '';
  if Trim(Addr) = '' then
    Exit;
  L := TStringList.Create;
  try
    LoadTvList(L);
    for i := 0 to L.Count - 1 do
      if SameText(TvOfLine(L[i]), TvOfLine(Addr)) then
        Exit(Trim(Copy(L[i], Pos(#9, L[i] + #9) + 1, 100)));
  finally
    L.Free;
  end;
end;

function TvLabelOf(const Addr: string): string;
var
  a, n: string;
begin
  a := TvOfLine(Addr);
  n := TvNameOf(a);
  if n <> '' then
    Result := n + ' · ' + a   {noi18n}
  else
    Result := a;
end;

{ đưa lên đầu danh sách; Name rỗng thì giữ tên đã biết }
procedure SaveTvAddr(const Addr: string; const Name: string);
var
  L: TStringList;
  i: Integer;
  n: string;
begin
  KnownFilesLock;   // nhiều luồng (tìm lại TV, giao diện) cùng sửa tv.txt
  try
    L := TStringList.Create;
    try
      LoadTvList(L);
      n := TvCleanName(StringReplace(Name, #9, ' ', [rfReplaceAll]));
      for i := L.Count - 1 downto 0 do
        if SameText(TvOfLine(L[i]), TvOfLine(Addr)) then
        begin
          if n = '' then
            n := Copy(L[i], Pos(#9, L[i] + #9) + 1, 100);
          L.Delete(i);
        end;
      L.Insert(0, TvOfLine(Addr) + #9 + n);
      while L.Count > 12 do
        L.Delete(12);
      WriteTvList(L);
    finally
      L.Free;
    end;
  finally
    KnownFilesUnlock;
  end;
end;

procedure SaveTvPair(const Addr, Token: string);
begin
  SavePassword(PairKeyOf(Addr), Token);
end;

procedure ForgetTv(const Addr: string);
var
  L: TStringList;
  i: Integer;
begin
  KnownFilesLock;   // nhiều luồng (tìm lại TV, giao diện) cùng sửa tv.txt
  try
    L := TStringList.Create;
    try
      LoadTvList(L);
      for i := L.Count - 1 downto 0 do
        if SameText(TvOfLine(L[i]), TvOfLine(Addr)) then
          L.Delete(i);
      WriteTvList(L);
    finally
      L.Free;
    end;
    ForgetPassword(PairKeyOf(Addr));
    ForgetPassword(FamKeyOf(TvOfLine(Addr)));
  finally
    KnownFilesUnlock;
  end;
end;

{ mỗi mẫu: "@ năm tháng ngày phút lệch-UTC", dòng JSON, các nét vẽ, "dropped …" }
function CheckGolden(const FN: string): string;
var
  f, got: TStringList;
  p: TTvProfile;
  n: TStringArray;
  dir, drop, j: string;
  i, k, cases: Integer;
  o: TTvOp;
begin
  Result := '';
  f := TStringList.Create;
  got := TStringList.Create;
  dir := IncludeTrailingPathDelimiter(TempName(''));
  ForceDirectories(dir);
  try
    f.LoadFromFile(FN);
    i := 0;
    cases := 0;
    while i < f.Count - 1 do
    begin
      n := f[i].Split([' ']);
      j := f[i + 1];
      with TStringStream.Create(j) do
      try
        SaveToFile(dir + 'config.json');
      finally
        Free;
      end;
      p := TTvProfile.Create(dir);
      try
        got.Clear;
        for o in TvWidgetsBuild(p.Json, StrToInt(n[1]), StrToInt(n[2]), StrToInt(n[3]), StrToInt(n[4]), StrToInt(n[5]),
          '29°', 'TP. Hồ Chí Minh · Ít mây', 'cloud-sun', drop, p.Json.Find('_x') as TJSONObject) do   {noi18n}
          got.Add(TvOpText(o));
        got.Add('dropped ' + drop);
      finally
        p.Free;
      end;
      Inc(cases);
      i := i + 2;
      for k := 0 to got.Count - 1 do
        if (i + k >= f.Count) or (TrimRight(f[i + k]) <> TrimRight(got[k])) then
        begin
          if i + k < f.Count then
            Result := Result + Format('widget %d.%d: %s <> %s; ', [cases, k, got[k], f[i + k]]);   {noi18n}
          Exit;
        end;
      i := i + got.Count;
    end;
    if cases < 5 then
      Result := 'widget: ' + IntToStr(cases) + '; ';   {noi18n}
  finally
    TvRemoveDir(dir);
    f.Free;
    got.Free;
  end;
end;

{ mẫu dịp lễ: dùng rồi bỏ phải về y nguyên; nhạc và màn hình gốc đi theo hồ sơ .zip }
function CheckOccasion: string;
var
  d, e, z, was: string;
  a, b: TTvProfile;

  procedure Chk(Ok: Boolean; const What: string);
  begin
    if not Ok then
      Result := Result + 'occasion ' + What + '; ';
  end;

begin
  Result := '';
  d := IncludeTrailingPathDelimiter(TempName(''));
  z := TempName('.zip');
  ForceDirectories(d);
  a := TTvProfile.Create(d + 'a');
  b := TTvProfile.Create(d + 'b');
  try
    with TStringStream.Create('nhac') do
    try
      SaveToFile(d + 'Bài 1.mp3');   {noi18n}
    finally
      Free;
    end;
    a.SetStr('layout', 'board');
    a.SetWidget('month', True);
    a.SetBox('month', 5000, -3, 999);
    a.Normalize;
    Chk(a.HasBox('month') and (a.Json.Arrays['boxes'].Objects[0].Integers['x'] = 1919) and (a.Json.Arrays['boxes'].Objects[0].Integers['y'] = 0) and
      (a.Json.Arrays['boxes'].Objects[0].Integers['s'] = 250) and (a.PresetIndex = -1) and (a.NeedVer = '0.8.0'), 'box');
    a.SetStr('qr', 'link');
    a.SetStr('qrLink', 'https://tinsoftware.net');
    a.SetBox('qr', 40, 50, 160);
    a.Normalize;
    Chk(a.HasBox('qr') and (a.NeedVer = '0.8.2'), 'box qr');
    a.DelBox('');
    Chk(a.BoxCount = 0, 'box clear');
    a.SetStr('qr', 'none');
    a.SetStr('qrLink', '');
    a.SetStr('color1', '#112233');
    was := a.Json.AsJSON;
    a.SetOccasion('tet');
    a.SetOccasion('noel');
    Chk((a.Str('layout') = 'greet') and (a.Str('effect') = 'snow'), 'apply');
    Chk(a.AddSong(d + 'Bài 1.mp3', e) and a.AddSong(d + 'Bài 1.mp3', e), 'song');   {noi18n}
    Chk(not a.AddSong(d + 'x.txt', e) and not a.AddMedia(d + 'Bài 1.mp3', e), 'song type');   {noi18n}
    Chk(a.SaveZip(z, e) and b.LoadZip(z, e), 'zip ' + e);
    Chk((Length(b.Songs) = 2) and (b.Songs[0] = 'Bài 1-2.mp3') and (b.Str('occasion') = 'noel'), 'zip songs');   {noi18n}
    b.SetOccasion('');
    a.SetOccasion('');
    Chk(a.Json.AsJSON = was, 'undo');
    Chk(b.Json.AsJSON = was, 'undo after zip');
    b.Clear;
    Chk(Length(b.Songs) = 0, 'clear');
  finally
    a.Free;
    b.Free;
    TvRemoveDir(d + 'a');
    TvRemoveDir(d + 'b');
    DeleteFile(z);
    DeleteFile(d + 'Bài 1.mp3');   {noi18n}
    RemoveDir(d);
  end;
end;

function TvSelfTest(const Golden: string; const Decor: string; const Occ: string): string;

  procedure Lun(D, M, Y, LD, LM, LY: Integer; Leap: Boolean);
  var
    l: TLunarDay;
  begin
    l := LunarOf(D, M, Y);
    if (l.Day <> LD) or (l.Month <> LM) or (l.Year <> LY) or (l.Leap <> Leap) then
      Result := Result + Format('lunar %d/%d/%d -> %d/%d/%d; ', [D, M, Y, l.Day, l.Month, l.Year]);   {noi18n}
  end;

  procedure Chk(Ok: Boolean; const What: string);
  begin
    if not Ok then
      Result := Result + What + '; ';
  end;

var
  L: TTvLink;
  e: string;
begin
  Result := '';
  if Golden <> '' then
    Result := CheckGolden(Golden);
  if Decor <> '' then
    Result := Result + TvDecorTest(Decor);
  if Occ <> '' then
    Result := Result + TvOccasionTest(Occ) + CheckOccasion;
  Lun(10, 2, 2024, 1, 1, 2024, False);
  Lun(29, 1, 2025, 1, 1, 2025, False);
  Lun(28, 1, 2025, 29, 12, 2024, False);
  Lun(25, 7, 2025, 1, 6, 2025, True);
  Lun(17, 2, 2026, 1, 1, 2026, False);
  Lun(25, 9, 2026, 15, 8, 2026, False);
  Lun(6, 2, 2027, 1, 1, 2027, False);
  Chk(NoticeActive('08:00', '17:00', 'work', 540, 1), 'notice 1');
  Chk(not NoticeActive('08:00', '17:00', 'work', 540, 6), 'notice 2');
  Chk(NoticeActive('22:00', '06:00', 'work', 300, 6), 'notice 3');
  Chk(not NoticeActive('22:00', '06:00', 'work', 300, 1), 'notice 4');
  Chk(NoticeActive('', '', 'all', 0, 7), 'notice 5');
  Chk(TvSafeName('a/../..\x:y?.JPG') = 'x_y_.JPG', 'name 1');
  Chk(TvSafeName('../run.apk') = '', 'name 2');
  Chk(TvSafeName('.jpg') = '', 'name 3');
  Chk(Length(QrEncode('https://tinsoftware.net')) = 25, 'qr size');
  L := TTvLink.Create;
  try
    Chk(L.SetTarget('http://192.168.1.20:9000/#123456', '', e) and (L.Base = 'http://192.168.1.20:9000'), 'target 1');
    Chk(L.SetTarget('192.168.1.20', '12 34 56', e) and (L.Base = 'http://192.168.1.20:8765'), 'target 2');
    Chk(not L.SetTarget('192.168.1.20', '12', e), 'target 3');
    Chk(not L.SetTarget('a@b', '123456', e), 'target 4');
    Chk(not L.SetTarget('192.0.2.1', '', e), 'target 5');   // chưa ghép thì bắt buộc PIN
  finally
    L.Free;
  end;
end;

initialization
  GLinkLock := SyncObjs.TCriticalSection.Create;

finalization
  GLinkLock.Free;

end.

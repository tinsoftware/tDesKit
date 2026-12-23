{ tDesKit – widget của màn hình tTVKit (lịch, đếm ngược, trích dẫn, giờ thế giới…) tính ra danh sách nét vẽ theo khung 1920 × 1080,
  và các bố cục mẫu. Bản Pascal của Widgets.kt trong kho tTVKit: **đổi một bên thì đổi cả hai**, rồi chép tệp kết quả mẫu
  app/src/test/resources/tv-widgets.txt sang tests/tv-widgets.txt – `--tv-selftest tests/tv-widgets.txt` so từng nét. Không phụ thuộc LCL. }
unit tdk_tvwidget;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, fpjson;

type
  TTvOp = record
    Kind: Char;                    // r ô bo góc · t chữ · i biểu tượng thời tiết · q mã QR · v ô video; ô r của thẻ widget có T = mã widget
    X, Y, W, H, Size: Integer;     // Size: cỡ chữ, hoặc bán kính góc
    Font: Char;                    // h đầu đề · b đậm · r thường
    Align, Lines: Integer;         // 0 trái, 1 giữa, 2 phải
    Color: LongWord;               // $AARRGGBB
    T: string;
  end;
  TTvOps = array of TTvOp;

  TTvPreset = record
    Id, Name, Layout, Widgets: string;     // Widgets: cách nhau bởi dấu cách
    Clock, Date, Lunar, Ticker: Boolean;
  end;

  TTvPresets = array of TTvPreset;

  TTvCity = record
    Id, Vi, En: string;
    Off: Integer;
    Dst: Char;
  end;

  TTvBank = record
    Bin, Name: string;
  end;

const
  TV_COL = 560;
  TV_QR = 238;                 // ô trắng của mã QR ở cỡ 100 %
  TV_LAYOUTS: array[0..8] of string = ('corner', 'center', 'board', 'float', 'greet', 'video', 'menu', 'right', 'clock');
  TV_WIDGETS: array[0..17] of string = ('welcome', 'month', 'week', 'almanac', 'countdown', 'upcoming', 'quote', 'world', 'wifi',
    'birthday', 'rooms', 'bank', 'rates', 'timer', 'score', 'guest', 'queue', 'video');
  { mã NAPAS của ngân hàng; khớp Bank.kt }
  TV_BANKS: array[0..33] of TTvBank = (
    (Bin: '970436'; Name: 'Vietcombank'), (Bin: '970415'; Name: 'VietinBank'), (Bin: '970418'; Name: 'BIDV'), (Bin: '970405'; Name: 'Agribank'),   {noi18n}
    (Bin: '970407'; Name: 'Techcombank'), (Bin: '970422'; Name: 'MB Bank'), (Bin: '970416'; Name: 'ACB'), (Bin: '970432'; Name: 'VPBank'),   {noi18n}
    (Bin: '970423'; Name: 'TPBank'), (Bin: '970403'; Name: 'Sacombank'), (Bin: '970437'; Name: 'HDBank'), (Bin: '970441'; Name: 'VIB'),   {noi18n}
    (Bin: '970443'; Name: 'SHB'), (Bin: '970431'; Name: 'Eximbank'), (Bin: '970426'; Name: 'MSB'), (Bin: '970440'; Name: 'SeABank'),   {noi18n}
    (Bin: '970448'; Name: 'OCB'), (Bin: '970449'; Name: 'LPBank'), (Bin: '970428'; Name: 'Nam A Bank'), (Bin: '970409'; Name: 'Bac A Bank'),   {noi18n}
    (Bin: '970412'; Name: 'PVcomBank'), (Bin: '970429'; Name: 'SCB'), (Bin: '970427'; Name: 'VietABank'), (Bin: '970425'; Name: 'ABBANK'),   {noi18n}
    (Bin: '970452'; Name: 'KienlongBank'), (Bin: '970419'; Name: 'NCB'), (Bin: '970454'; Name: 'BVBank'), (Bin: '970438'; Name: 'BaoViet Bank'),   {noi18n}
    (Bin: '970400'; Name: 'Saigonbank'), (Bin: '970433'; Name: 'Vietbank'), (Bin: '970424'; Name: 'Shinhan Bank'), (Bin: '970430'; Name: 'PGBank'),   {noi18n}
    (Bin: '546034'; Name: 'Cake'), (Bin: '963388'; Name: 'Timo'));   {noi18n}
  TV_CITIES: array[0..13] of TTvCity = (
    (Id: 'hanoi'; Vi: 'Hà Nội'; En: 'Hanoi'; Off: 420; Dst: '-'), (Id: 'tokyo'; Vi: 'Tokyo'; En: 'Tokyo'; Off: 540; Dst: '-'),   {noi18n}
    (Id: 'seoul'; Vi: 'Seoul'; En: 'Seoul'; Off: 540; Dst: '-'), (Id: 'beijing'; Vi: 'Bắc Kinh'; En: 'Beijing'; Off: 480; Dst: '-'),   {noi18n}
    (Id: 'singapore'; Vi: 'Singapore'; En: 'Singapore'; Off: 480; Dst: '-'), (Id: 'bangkok'; Vi: 'Bangkok'; En: 'Bangkok'; Off: 420; Dst: '-'),   {noi18n}
    (Id: 'delhi'; Vi: 'New Delhi'; En: 'New Delhi'; Off: 330; Dst: '-'), (Id: 'dubai'; Vi: 'Dubai'; En: 'Dubai'; Off: 240; Dst: '-'),   {noi18n}
    (Id: 'berlin'; Vi: 'Berlin'; En: 'Berlin'; Off: 60; Dst: 'E'), (Id: 'paris'; Vi: 'Paris'; En: 'Paris'; Off: 60; Dst: 'E'),   {noi18n}
    (Id: 'london'; Vi: 'London'; En: 'London'; Off: 0; Dst: 'E'), (Id: 'newyork'; Vi: 'New York'; En: 'New York'; Off: -300; Dst: 'U'),   {noi18n}
    (Id: 'losangeles'; Vi: 'Los Angeles'; En: 'Los Angeles'; Off: -480; Dst: 'U'), (Id: 'sydney'; Vi: 'Sydney'; En: 'Sydney'; Off: 600; Dst: 'A'));   {noi18n}

function TvWidgetsActive(J: TJSONObject): Boolean;
{ J: cấu hình đã chuẩn hóa. Offset: phút lệch so với UTC. Dropped: các widget hết chỗ, cách nhau bởi dấu phẩy }
{ X: thứ đổi liên tục không nằm trong hồ sơ (Widgets.Extra): fx, fxDate, timer, timerName, a, b, teamA, teamB, guest, queue, counter, tick; nil = không có }
function TvWidgetsBuild(J: TJSONObject; Y, M, D, Minute, Offset: Integer; const WxTemp, WxSky, WxIcon: string; out Dropped: string; X: TJSONObject = nil): TTvOps;
{ chuỗi mã VietQR; '' nếu thiếu ngân hàng / số tài khoản }
function TvBankCode(const Bin, Acc, Sum, Note: string): string;
function TvOpText(const O: TTvOp): string;

{ tên đã dịch; thứ tự và giá trị khớp Preset trong Widgets.kt }
function TvPresets: TTvPresets;
function TvWidgetName(const Id: string): string;

implementation

uses
  Math, StrUtils, tdk_i18n, tdk_tvcore;

type
  TOwn = record
    D, M, Y: Integer;
    Lunar: Boolean;
    Name: string;
  end;
  TOwns = array of TOwn;
  TSpecial = record
    Name: string;
    Off: Boolean;
  end;
  TSpecials = array of TSpecial;
  TDay = record
    Y, M, D: Integer;
  end;
  TFest = record
    D, M: Integer;
    Off: Boolean;
    Vi, En: string;
  end;

const
  GAP = 24;
  MIN_PCT = 75;
  WHITE = $FFFFFFFF;
  SOFT = $FFE2E8F0;
  DIM = $FF94A3B8;
  RED = $FFFCA5A5;
  AMBER = $FFFBBF24;
  CARD = $8C0B1220;
  DOW_VI: array[0..6] of string = ('Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật');   {noi18n}
  DOW_EN: array[0..6] of string = ('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday');   {noi18n}
  SHORT_VI: array[0..6] of string = ('T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN');   {noi18n}
  SHORT_EN: array[0..6] of string = ('Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun');   {noi18n}
  MON_EN: array[1..12] of string = ('January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September',   {noi18n}
    'October', 'November', 'December');   {noi18n}
  { giờ hoàng đạo theo chi của ngày (6 nhóm), từ giờ Tý }
  GOOD: array[0..5] of string = ('110100101100', '001101001011', '110011010010', '101100110100', '001011001101', '010010110011');
  TERMS: array[0..23] of string = ('Xuân phân', 'Thanh minh', 'Cốc vũ', 'Lập hạ', 'Tiểu mãn', 'Mang chủng', 'Hạ chí', 'Tiểu thử',   {noi18n}
    'Đại thử', 'Lập thu', 'Xử thử', 'Bạch lộ', 'Thu phân', 'Hàn lộ', 'Sương giáng', 'Lập đông', 'Tiểu tuyết', 'Đại tuyết',   {noi18n}
    'Đông chí', 'Tiểu hàn', 'Đại hàn', 'Lập xuân', 'Vũ thủy', 'Kinh trập');   {noi18n}
  SOLAR: array[0..9] of TFest = (
    (D: 1; M: 1; Off: True; Vi: 'Tết Dương lịch'; En: 'New Year''s Day'), (D: 8; M: 3; Off: False; Vi: 'Quốc tế Phụ nữ'; En: 'Women''s Day'),   {noi18n}
    (D: 30; M: 4; Off: True; Vi: 'Ngày Thống nhất'; En: 'Reunification Day'), (D: 1; M: 5; Off: True; Vi: 'Quốc tế Lao động'; En: 'Labour Day'),   {noi18n}
    (D: 1; M: 6; Off: False; Vi: 'Quốc tế Thiếu nhi'; En: 'Children''s Day'), (D: 2; M: 9; Off: True; Vi: 'Quốc khánh'; En: 'National Day'),   {noi18n}
    (D: 13; M: 10; Off: False; Vi: 'Doanh nhân Việt Nam'; En: 'Vietnamese Entrepreneurs'' Day'),   {noi18n}
    (D: 20; M: 10; Off: False; Vi: 'Phụ nữ Việt Nam'; En: 'Vietnamese Women''s Day'),   {noi18n}
    (D: 20; M: 11; Off: False; Vi: 'Nhà giáo Việt Nam'; En: 'Vietnamese Teachers'' Day'), (D: 25; M: 12; Off: False; Vi: 'Giáng sinh'; En: 'Christmas'));   {noi18n}
  LUNAR: array[0..9] of TFest = (
    (D: 1; M: 1; Off: True; Vi: 'Tết Nguyên đán'; En: 'Lunar New Year'), (D: 2; M: 1; Off: True; Vi: 'Mùng 2 Tết'; En: 'Lunar New Year, day 2'),   {noi18n}
    (D: 3; M: 1; Off: True; Vi: 'Mùng 3 Tết'; En: 'Lunar New Year, day 3'), (D: 15; M: 1; Off: False; Vi: 'Rằm tháng Giêng'; En: 'First Full Moon'),   {noi18n}
    (D: 10; M: 3; Off: True; Vi: 'Giỗ Tổ Hùng Vương'; En: 'Hung Kings'' Day'), (D: 15; M: 4; Off: False; Vi: 'Phật đản'; En: 'Buddha''s Birthday'),   {noi18n}
    (D: 5; M: 5; Off: False; Vi: 'Tết Đoan Ngọ'; En: 'Doan Ngo Festival'), (D: 15; M: 7; Off: False; Vi: 'Vu Lan'; En: 'Vu Lan Festival'),   {noi18n}
    (D: 15; M: 8; Off: False; Vi: 'Tết Trung thu'; En: 'Mid-Autumn Festival'), (D: 23; M: 12; Off: False; Vi: 'Ông Công Ông Táo'; En: 'Kitchen Gods'' Day'));   {noi18n}

function MkDay(Y, M, D: Integer): TDay;
begin
  Result.Y := Y;
  Result.M := M;
  Result.D := D;
end;

function JdOf(const T: TDay): Integer;
begin
  Result := TvJulian(T.D, T.M, T.Y);
end;

function FromJd(J: Integer): TDay;
var
  a, b, c, d, e, m: Integer;
begin
  a := J + 32044;
  b := (4 * a + 3) div 146097;
  c := a - 146097 * b div 4;
  d := (4 * c + 3) div 1461;
  e := c - 1461 * d div 4;
  m := (5 * e + 2) div 153;
  Result := MkDay(100 * b + d - 4800 + m div 10, m + 3 - 12 * (m div 10), e - (153 * m + 2) div 5 + 1);
end;

function Sunday(Y, M, N: Integer): Integer;
begin
  if N = 0 then
  begin
    Result := TvJulian(31, M, Y);
    Exit(Result - (Result + 1) mod 7);
  end;
  Result := TvJulian(1, M, Y);
  Result := Result + 6 - Result mod 7 + 7 * (N - 1);
end;

function CityOffset(const C: TTvCity; Utc: Int64): Integer;
var
  y: Integer;

  function At(Jd, Minute: Integer): Int64;
  begin
    Result := Int64(Jd) * 1440 + Minute;
  end;

var
  summer: Boolean;
begin
  y := FromJd((Utc + C.Off) div 1440).Y;
  case C.Dst of
    'E': summer := (Utc >= At(Sunday(y, 3, 0), 60)) and (Utc < At(Sunday(y, 10, 0), 60));
    'U': summer := (Utc >= At(Sunday(y, 3, 2), 120 - C.Off)) and (Utc < At(Sunday(y, 11, 1), 60 - C.Off));
    'A': summer := not ((Utc >= At(Sunday(y, 4, 1), 120 - C.Off)) and (Utc < At(Sunday(y, 10, 1), 120 - C.Off)));
  else
    summer := False;
  end;
  Result := C.Off + IfThen(summer, 60, 0);
end;

{ các dòng không rỗng, đã cắt khoảng trắng hai đầu }
function Lines(const S: string): TStringArray;
var
  p: string;
begin
  Result := nil;
  for p in S.Split([#10]) do
    if Trim(p) <> '' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Trim(p);
    end;
end;

function ParseDates(const S: string): TOwns;
var
  l: string;
  o: TOwn;
  p: Integer;

  function Num(MaxLen: Integer; out V: Integer): Boolean;
  var
    a: Integer;
  begin
    a := p;
    V := 0;
    while (p <= Length(l)) and (l[p] in ['0'..'9']) and (p - a < MaxLen) do
    begin
      V := V * 10 + Ord(l[p]) - 48;
      Inc(p);
    end;
    Result := p > a;
  end;

  function Next(C: Char): Boolean;
  begin
    Result := (p <= Length(l)) and (l[p] = C);
    if Result then
      Inc(p);
  end;

var
  q: string;
  a: Integer;
begin
  Result := nil;
  for l in Lines(S) do
  begin
    p := 1;
    if not (Num(2, o.D) and Next('/') and Num(2, o.M)) then
      Continue;
    o.Y := 0;
    if Next('/') then
    begin
      a := p;
      if not Num(4, o.Y) or (p - a <> 4) then
        Continue;
    end;
    if (p > Length(l)) or not (l[p] in [' ', #9]) then
      Continue;
    o.Name := Trim(Copy(l, p, MaxInt));
    o.Lunar := False;
    for q in TStringArray.Create('âm ', 'âl ', 'ÂL ', 'Âm ') do   {noi18n}
      if AnsiStartsStr(q, o.Name) then
      begin
        o.Lunar := True;
        o.Name := Trim(Copy(o.Name, Length(q) + 1, MaxInt));
        Break;
      end;
    if (o.D < 1) or (o.D > 31) or (o.M < 1) or (o.M > 12) or (o.Name = '') then
      Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := o;
  end;
end;

function OwnOn(const O: TOwn; const T: TDay; const L: TLunarDay): Boolean;
begin
  if O.Lunar then
    Result := (O.D = L.Day) and (O.M = L.Month) and not L.Leap and ((O.Y = 0) or (O.Y = L.Year))
  else
    Result := (O.D = T.D) and (O.M = T.M) and ((O.Y = 0) or (O.Y = T.Y));
end;

function Specials(const Own: TOwns; const T: TDay; const L: TLunarDay; En: Boolean): TSpecials;

  procedure Add(const AName: string; AOff: Boolean);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Name := AName;
    Result[High(Result)].Off := AOff;
  end;

var
  o: TOwn;
  f: TFest;
begin
  Result := nil;
  for o in Own do
    if OwnOn(o, T, L) then
      Add(o.Name, False);
  for f in SOLAR do
    if (f.D = T.D) and (f.M = T.M) then
      Add(IfThen(En, f.En, f.Vi), f.Off);
  if not L.Leap then
    for f in LUNAR do
      if (f.D = L.Day) and (f.M = L.Month) then
        Add(IfThen(En, f.En, f.Vi), f.Off);
end;

function AnyOff(const S: TSpecials): Boolean;
var
  x: TSpecial;
begin
  Result := False;
  for x in S do
    Result := Result or x.Off;
end;

function LunarShort(const L: TLunarDay): string;
begin
  Result := IntToStr(L.Day) + IfThen(L.Day = 1, '/' + IntToStr(L.Month), '');
end;

function LeftText(N: Integer; En: Boolean): string;
begin
  case N of
    0: Result := IfThen(En, 'today', 'hôm nay');   {noi18n}
    1: Result := IfThen(En, 'tomorrow', 'ngày mai');   {noi18n}
  else
    Result := Format(IfThen(En, 'in %d days', 'còn %d ngày'), [N]);   {noi18n}
  end;
end;

{ ───── VietQR ───── }

{ nội dung chuyển khoản chỉ nhận chữ không dấu và số }
function PlainText(const S: string): string;
const
  FROM: array[0..13] of string = ('àáảãạăằắẳẵặâầấẩẫậ', 'ÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬ', 'èéẻẽẹêềếểễệ', 'ÈÉẺẼẸÊỀẾỂỄỆ', 'ìíỉĩị', 'ÌÍỈĨỊ', 'òóỏõọôồốổỗộơờớởỡợ',   {noi18n}
    'ÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢ', 'ùúủũụưừứửữự', 'ÙÚỦŨỤƯỪỨỬỮỰ', 'ỳýỷỹỵ', 'ỲÝỶỸỴ', 'đ', 'Đ');   {noi18n}
  INTO = 'aAeEiIoOuUyYdD';
var
  u: UnicodeString;
  i, k: Integer;
  c: Char;
begin
  Result := '';
  u := UTF8Decode(S);
  for i := 1 to Length(u) do
  begin
    c := ' ';
    if Ord(u[i]) < 128 then
      c := Chr(Ord(u[i]))
    else
      for k := 0 to High(FROM) do
        if Pos(u[i], UTF8Decode(FROM[k])) > 0 then
          c := INTO[k + 1];
    if not (c in ['a'..'z', 'A'..'Z', '0'..'9']) then
      c := ' ';
    if (c <> ' ') or ((Result <> '') and (Result[Length(Result)] <> ' ')) then
      Result := Result + c;
  end;
  Result := Trim(Result);
end;

function TvBankCode(const Bin, Acc, Sum, Note: string): string;

  function F(const Id, V: string): string;
  begin
    Result := Id + Format('%.2d', [Length(V)]) + V;
  end;

var
  n: string;
  crc: LongWord;
  c: Char;
  i: Integer;
begin
  if (Bin = '') or (Acc = '') then
    Exit('');
  n := Trim(Copy(PlainText(Note), 1, 50));
  Result := '000201' + F('01', IfThen(Sum = '', '11', '12')) + F('38', F('00', 'A000000727') + F('01', F('00', Bin) + F('01', Acc)) + F('02', 'QRIBFTTA')) +
    F('53', '704');
  if Sum <> '' then
    Result := Result + F('54', Sum);
  Result := Result + F('58', 'VN');
  if n <> '' then
    Result := Result + F('62', F('08', n));
  Result := Result + '6304';
  crc := $FFFF;
  for c in Result do
  begin
    crc := crc xor (LongWord(Ord(c)) shl 8);
    for i := 1 to 8 do
      if crc and $8000 <> 0 then
        crc := (crc shl 1) xor $1021
      else
        crc := crc shl 1;
    crc := crc and $FFFF;
  end;
  Result := Result + IntToHex(crc, 4);
end;

{ ───── số tiền, danh sách nhân viên, lịch phòng, thực đơn ───── }

function GroupText(const Digits: string; En: Boolean): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(Digits) do
  begin
    if (i > 1) and ((Length(Digits) - i + 1) mod 3 = 0) then
      Result := Result + IfThen(En, ',', '.');
    Result := Result + Digits[i];
  end;
end;

{ từ triệu trở lên làm tròn nghìn, dưới một nghìn lấy một số lẻ }
function MoneyText(V: Double; En: Boolean): string;
var
  n: Int64;
begin
  if V < 1000 then
  begin
    n := Floor64(V * 10 + 0.5);
    Exit(GroupText(IntToStr(n div 10), En) + IfThen(En, '.', ',') + IntToStr(n mod 10));
  end;
  if V >= 1e6 then
    n := Floor64(V / 1000 + 0.5) * 1000
  else
    n := Floor64(V + 0.5);
  Result := GroupText(IntToStr(n), En);
end;

type
  TPerson = record
    D, M: Integer;
    Name: string;
  end;
  TPeople = array of TPerson;
  TBooking = record
    A, B: Integer;
    Room, Topic: string;
  end;
  TBookings = array of TBooking;
  TDish = record
    Name, Price: string;
    Head, Sold: Boolean;
  end;
  TDishes = array of TDish;

{ vị trí ký tự đầu tiên thuộc Chars; 0 = không có }
function FirstOf(const S: string; const Chars: TSysCharSet): Integer;
begin
  for Result := 1 to Length(S) do
    if S[Result] in Chars then
      Exit;
  Result := 0;
end;

function ParseStaff(const S: string): TPeople;
const
  SEP = [' ', #9, ',', ';', '|'];

  function Birth(const W: string; out P: TPerson): Boolean;
  var
    a: TStringArray;
    x: string;
    c: Char;
  begin
    Result := False;
    a := W.Split(['/', '-']);
    if (Length(a) < 2) or (Length(a) > 3) then
      Exit;
    for x in a do
    begin
      if (x = '') or (Length(x) > 4) then
        Exit;
      for c in x do
        if not (c in ['0'..'9']) then
          Exit;
    end;
    P.D := StrToInt(a[0]);
    P.M := StrToInt(a[1]);
    Result := (P.D in [1..31]) and (P.M in [1..12]);
  end;

  function Strip(const W: string): string;
  var
    a, b: Integer;
  begin
    a := 1;
    b := Length(W);
    while (a <= b) and (W[a] in SEP) do
      Inc(a);
    while (b >= a) and (W[b] in SEP) do
      Dec(b);
    Result := Copy(W, a, b - a + 1);
  end;

var
  l: string;
  i, j: Integer;
  p: TPerson;
begin
  Result := nil;
  for l in Lines(S) do
  begin
    i := FirstOf(l, SEP);
    if i = 0 then
      Continue;
    j := Length(l);
    while not (l[j] in SEP) do
      Dec(j);
    if Birth(Copy(l, 1, i - 1), p) then
      p.Name := Strip(Copy(l, i, MaxInt))
    else if Birth(Copy(l, j + 1, MaxInt), p) then
      p.Name := Strip(Copy(l, 1, j - 1))
    else
      Continue;
    if p.Name = '' then
      Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := p;
  end;
end;

{ sinh 29/2 thì năm thường mừng ngày 28/2 }
function BornOn(const P: TPerson; Jd: Integer): Boolean;
var
  t: TDay;
begin
  t := FromJd(Jd);
  Result := (P.D = t.D) and (P.M = t.M) or (P.D = 29) and (P.M = 2) and (t.D = 28) and (t.M = 2) and (FromJd(Jd + 1).M = 3);
end;

function ParseClock(const S: string; out V: Integer): Boolean;
var
  p, h, m: Integer;
begin
  p := Pos(':', S);
  Result := (p in [2, 3]) and (Length(S) = p + 2) and (FirstOf(S, [#0..#255] - ['0'..'9', ':']) = 0) and TryStrToInt(Copy(S, 1, p - 1), h) and
    TryStrToInt(Copy(S, p + 1, 2), m) and (h < 24) and (m < 60);
  if Result then
    V := h * 60 + m;
end;

{ "[T2 | 24/12 | 24/12/2026] 09:00-10:30 Phòng A | Họp giao ban"; chỉ lấy dòng của ngày T }
function ParseRooms(const S: string; const T: TDay; Dow: Integer): TBookings;
var
  a, w: string;
  b: TBooking;
  k, i: Integer;
  n: TStringArray;

  function Word1: string;
  var
    p: Integer;
  begin
    p := FirstOf(a, [' ', #9]);
    if p = 0 then
      p := Length(a) + 1;
    Result := Copy(a, 1, p - 1);
    a := Trim(Copy(a, p, MaxInt));
  end;

begin
  Result := nil;
  for a in Lines(StringReplace(S, '–', '-', [rfReplaceAll])) do   {noi18n}
  begin
    w := Word1;
    k := AnsiIndexText(w, SHORT_VI);
    if k < 0 then
      k := AnsiIndexText(w, SHORT_EN);
    if k >= 0 then
    begin
      if k <> Dow then
        Continue;
      w := Word1;
    end
    else if Pos('/', w) > 0 then
    begin
      n := w.Split(['/']);
      if (Length(n) < 2) or (Length(n) > 3) or (StrToIntDef(n[0], 0) <> T.D) or (StrToIntDef(n[1], 0) <> T.M) or
        ((Length(n) = 3) and (StrToIntDef(n[2], 0) <> T.Y)) then
        Continue;
      w := Word1;
    end;
    k := Pos('-', w);
    if (k = 0) or not ParseClock(Copy(w, 1, k - 1), b.A) or not ParseClock(Copy(w, k + 1, MaxInt), b.B) then
      Continue;
    k := FirstOf(a, ['|', #9]);
    b.Topic := '';
    b.Room := a;
    if k > 0 then
    begin
      b.Room := Trim(Copy(a, 1, k - 1));
      b.Topic := Trim(Copy(a, k + 1, MaxInt));
    end;
    if (b.B <= b.A) or (b.Room = '') then
      Continue;
    { chèn theo giờ bắt đầu; cùng giờ thì giữ thứ tự }
    SetLength(Result, Length(Result) + 1);
    i := High(Result);
    while (i > 0) and (Result[i - 1].A > b.A) do
    begin
      Result[i] := Result[i - 1];
      Dec(i);
    end;
    Result[i] := b;
  end;
end;

function ParseMenu(const S: string): TDishes;
var
  a: string;
  d: TDish;
  k: Integer;
begin
  Result := nil;
  for a in Lines(S) do
  begin
    d.Price := '';
    d.Sold := False;
    d.Head := (a[1] = '#') or (a[Length(a)] = ':');
    if d.Head then
      d.Name := Trim(a.TrimLeft(['#']).TrimRight([':']))
    else
    begin
      d.Name := a;
      d.Sold := AnsiStartsText('x ', a);
      if d.Sold then
        d.Name := Trim(Copy(a, 3, MaxInt));
      k := FirstOf(d.Name, ['|', #9]);
      if k > 0 then
      begin
        d.Price := Trim(Copy(d.Name, k + 1, MaxInt));
        d.Name := Trim(Copy(d.Name, 1, k - 1));
      end;
    end;
    if d.Name = '' then
      Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := d;
  end;
end;

{ cột của từng dòng; tiêu đề nhóm không nằm trơ ở cuối cột }
function MenuFlow(const L: TDishes; Per: Integer): TIntegerDynArray;
var
  i, col, n: Integer;
begin
  Result := nil;
  SetLength(Result, Length(L));
  col := 0;
  n := 0;
  for i := 0 to High(L) do
  begin
    if (n >= Per) or ((n > 0) and L[i].Head and (n = Per - 1)) then
    begin
      Inc(col);
      n := 0;
    end;
    Result[i] := col;
    Inc(n);
  end;
end;

{ bố cục thực đơn: chữ to nhất mà vẫn đủ chỗ; quá dài thì chia trang, 15 giây lật một trang }
function MenuBuild(J: TJSONObject; Bottom, Tick: Integer): TTvOps;
const
  FULL = 1728;
  SIZES: array[0..6] of Integer = (60, 54, 48, 42, 38, 34, 32);
var
  l: TDishes;
  at: TIntegerDynArray;
  top, size, cols, i, k, n, s, most, pages, page, rh, cw, x0, px, py, pw: Integer;
  acc: LongWord;
  en, ok: Boolean;
  tail: string;

  procedure Add(AKind: Char; AX, AY, AW, AH, ASize: Integer; AFont: Char; AAlign: Integer; AColor: LongWord; const AText: string);
  begin
    SetLength(Result, Length(Result) + 1);
    with Result[High(Result)] do
    begin
      Kind := AKind;
      X := AX;
      Y := AY;
      W := AW;
      H := AH;
      Size := ASize;
      Font := AFont;
      Align := AAlign;
      Lines := IfThen(AKind = 't', 1, 0);
      Color := AColor;
      T := AText;
    end;
  end;

begin
  Result := nil;
  en := J.Get('lang', '') = 'en';
  acc := $FF000000 or HexRgb(J.Get('accent', ''), $3D9BFF);
  top := 250;
  l := ParseMenu(J.Get('menu', ''));
  if J.Get('menuTitle', '') <> '' then
  begin
    Add('t', 96, top, 1400, 76, 56, 'h', 0, acc, J.Get('menuTitle', ''));
    top := top + 96;
  end
  else
    top := top + 12;
  if Length(l) = 0 then
    Exit;
  size := 32;
  cols := 3;
  at := nil;
  ok := False;
  for s in SIZES do
  begin
    at := MenuFlow(l, (Bottom - top) div (s * 3 div 2));
    if at[High(at)] < IfThen(s >= 48, 2, 3) then
    begin
      size := s;
      cols := at[High(at)] + 1;
      ok := True;
      Break;
    end;
  end;
  if not ok then
    at := MenuFlow(l, (Bottom - top) div (size * 3 div 2));
  pages := at[High(at)] div cols + 1;
  page := Tick mod pages;
  if pages > 1 then
    Add('t', 1500, 250, 324, 76, 28, 'r', 2, DIM, Format('%d/%d', [page + 1, pages]));
  rh := size * 3 div 2;
  cw := IfThen(cols = 1, 1200, (FULL - (cols - 1) * 64) div cols);
  x0 := 96 + (FULL - cols * cw - (cols - 1) * 64) div 2;
  most := 0;
  n := 0;
  for i := 0 to High(at) do
  begin
    if (i > 0) and (at[i] = at[i - 1]) then
      Inc(n)
    else
      n := 1;
    most := Max(most, n);
  end;
  for k := 0 to cols - 1 do
    if page * cols + k <= at[High(at)] then
      Add('r', x0 + k * (cw + 64) - 24, top - 12, cw + 48, most * rh + 24, 18, 'r', 0, CARD, '');
  n := 0;
  for i := 0 to High(l) do
  begin
    if (i > 0) and (at[i] = at[i - 1]) then
      Inc(n)
    else
      n := 0;
    k := at[i] - page * cols;
    if (k < 0) or (k >= cols) then
      Continue;
    px := x0 + k * (cw + 64);
    py := top + n * rh;
    if l[i].Head then
    begin
      Add('t', px, py, cw, rh, size, 'h', 0, acc, l[i].Name);
      Add('r', px, py + rh - 5, cw, 2, 1, 'r', 0, $4DFFFFFF, '');
      Continue;
    end;
    tail := l[i].Price;
    if l[i].Sold then
      tail := IfThen(en, 'Sold out', 'Hết');   {noi18n}
    pw := IfThen(tail = '', 0, cw * 2 div 5);
    Add('t', px, py, cw - pw, rh, size * 9 div 10, 'b', 0, IfThen(l[i].Sold, DIM, WHITE), l[i].Name);
    if pw > 0 then
      Add('t', px + cw - pw, py, pw, rh, size * 9 div 10, 'h', 2, IfThen(l[i].Sold, DIM, acc), tail);
  end;
end;

function InkOn(C: LongWord): LongWord;
begin
  if (C shr 16 and 255) * 299 + (C shr 8 and 255) * 587 + (C and 255) * 114 > 150000 then
    Result := $FF0F172A
  else
    Result := WHITE;
end;

{ ngày riêng gần nhất, kể cả hôm nay; Days = -1 nếu không có }
function NextOwn(const Own: TOwns; OnlyDated: Boolean; Today: Integer; out AName: string): Integer;
var
  i, j, best: Integer;
  d: TDay;
  l: TLunarDay;
  o: TOwn;
begin
  AName := '';
  if Length(Own) = 0 then
    Exit(-1);
  for i := 0 to 400 do
  begin
    d := FromJd(Today + i);
    l := LunarOf(d.D, d.M, d.Y);
    for o in Own do
      if (not OnlyDated or (o.Y <> 0)) and OwnOn(o, d, l) then
      begin
        AName := o.Name;
        Exit(i);
      end;
  end;
  best := MaxInt;
  for o in Own do
    if not o.Lunar and (o.Y <> 0) then
    begin
      j := TvJulian(o.D, o.M, o.Y);
      if (j > Today) and (j < best) then
      begin
        best := j;
        AName := o.Name;
      end;
    end;
  Result := IfThen(best = MaxInt, -1, best - Today);
end;

function TvWidgetsActive(J: TJSONObject): Boolean;
var
  l: string;
begin
  l := J.Get('layout', '');
  Result := (l = 'board') or (l = 'menu') or ((l <> 'float') and (l <> 'video') and (J.Arrays['widgets'].Count > 0));
end;

function TvWidgetsBuild(J: TJSONObject; Y, M, D, Minute, Offset: Integer; const WxTemp, WxSky, WxIcon: string; out Dropped: string; X: TJSONObject): TTvOps;
var
  ops: TTvOps;
  ch: Integer;                 // chiều cao thẻ đang dựng
  today: TDay;
  jd, dow: Integer;
  lun: TLunarDay;
  own: TOwns;
  acc, ink: LongWord;
  en, showLunar: Boolean;

  procedure Add(AKind: Char; AX, AY, AW, AH, ASize: Integer; AFont: Char; AAlign, ALines: Integer; AColor: LongWord; const S: string);
  begin
    SetLength(ops, Length(ops) + 1);
    with ops[High(ops)] do
    begin
      Kind := AKind;
      X := AX;
      Y := AY;
      W := AW;
      H := AH;
      Size := ASize;
      Font := AFont;
      Align := AAlign;
      Lines := ALines;
      Color := AColor;
      T := S;
    end;
  end;

  procedure T(AX, AY, AW, AH, ASize: Integer; AFont: Char; AAlign: Integer; AColor: LongWord; const S: string; ALines: Integer = 1);
  begin
    Add('t', AX, AY, AW, AH, ASize, AFont, AAlign, ALines, AColor, S);
  end;

  procedure R(AX, AY, AW, AH, ARad: Integer; AColor: LongWord);
  begin
    Add('r', AX, AY, AW, AH, ARad, 'r', 0, 0, AColor, '');
  end;

  procedure Month;
  var
    i, n, first, count, row, x, y: Integer;
    dd: TDay;
    l: TLunarDay;
    on: Boolean;
    fg: LongWord;
    sp: TSpecials;
  begin
    T(28, 20, 504, 44, 30, 'b', 0, WHITE, IfThen(en, MON_EN[today.M] + ' ' + IntToStr(today.Y), Format('Tháng %d · %d', [today.M, today.Y])));   {noi18n}
    for i := 0 to 6 do
      T(28 + i * 72, 70, 72, 34, 21, 'b', 1, IfThen(i = 6, RED, DIM), IfThen(en, SHORT_EN[i], SHORT_VI[i]));
    first := TvJulian(1, today.M, today.Y);
    if today.M = 12 then
      count := TvJulian(1, 1, today.Y + 1) - first
    else
      count := TvJulian(1, today.M + 1, today.Y) - first;
    row := 0;
    for n := 0 to count - 1 do
    begin
      dd := FromJd(first + n);
      l := LunarOf(dd.D, dd.M, dd.Y);
      i := (first + n) mod 7;
      if (n > 0) and (i = 0) then
        Inc(row);
      x := 28 + i * 72;
      y := 108 + row * 60;
      on := first + n = jd;
      if on then
        R(x + 4, y, 64, 58, 12, acc);
      sp := Specials(own, dd, l, en);
      if on then
        fg := ink
      else if (i = 6) or AnyOff(sp) then
        fg := RED
      else
        fg := WHITE;
      T(x, y + 3, 72, IfThen(showLunar, 34, 54), 28, 'b', 1, fg, IntToStr(dd.D));
      if showLunar then
        T(x, y + 36, 72, 22, 17, 'r', 1, IfThen(on, ink, DIM), LunarShort(l));
      if Length(sp) > 0 then
        R(x + 56, y + 6, 8, 8, 4, IfThen(on, ink, acc));
    end;
    ch := 108 + (row + 1) * 60 + 14;
  end;

  procedure Week;
  var
    i, x: Integer;
    dd: TDay;
    l: TLunarDay;
    on: Boolean;
    col: LongWord;
  begin
    for i := 0 to 6 do
    begin
      dd := FromJd(jd - dow + i);
      l := LunarOf(dd.D, dd.M, dd.Y);
      x := 28 + i * 72;
      on := i = dow;
      if on then
        R(x + 2, 16, 68, 128, 14, acc);
      if on then
        col := ink
      else if (i = 6) or AnyOff(Specials(own, dd, l, en)) then
        col := RED
      else
        col := SOFT;
      T(x, 22, 72, 32, 22, 'b', 1, col, IfThen(en, SHORT_EN[i], SHORT_VI[i]));
      T(x, 56, 72, 46, 36, 'h', 1, col, IntToStr(dd.D));
      if showLunar then
        T(x, 104, 72, 30, 20, 'r', 1, IfThen(on, ink, DIM), LunarShort(l));
    end;
    ch := 160;
  end;

  procedure Almanac;
  var
    g, hrs: string;
    i: Integer;
  begin
    T(28, 18, 504, 40, 30, 'b', 1, IfThen(dow = 6, RED, WHITE), IfThen(en, DOW_EN[dow], DOW_VI[dow]));
    T(28, 56, 252, 118, 104, 'h', 1, WHITE, IntToStr(today.D));
    T(280, 56, 252, 118, 104, 'h', 1, acc, IntToStr(lun.Day));
    T(28, 176, 252, 34, 24, 'r', 1, SOFT, IfThen(en, MON_EN[today.M] + ' ' + IntToStr(today.Y), Format('Tháng %d năm %d', [today.M, today.Y])));   {noi18n}
    T(280, 176, 252, 34, 24, 'r', 1, SOFT, IfThen(en, 'Lunar month ', 'Âm lịch tháng ') + IntToStr(lun.Month) +   {noi18n}
      IfThen(lun.Leap, IfThen(en, ' (leap)', ' nhuận'), ''));   {noi18n}
    T(28, 222, 504, 32, 20, 'b', 1, WHITE, Format(IfThen(en, 'Day %s · Month %s · Year %s', 'Ngày %s · Tháng %s · Năm %s'), [   {noi18n}
      TV_CAN[(jd + 9) mod 10] + ' ' + TV_CHI[(jd + 1) mod 12],
      TV_CAN[(lun.Year * 12 + lun.Month + 3) mod 10] + ' ' + TV_CHI[(lun.Month + 1) mod 12],
      TV_CAN[(lun.Year + 6) mod 10] + ' ' + TV_CHI[(lun.Year + 8) mod 12]]));
    T(28, 256, 504, 32, 22, 'r', 1, SOFT, IfThen(en, 'Solar term: ', 'Tiết ') + TERMS[TvTerm(jd)]);   {noi18n}
    g := GOOD[(jd + 1) mod 12 mod 6];
    hrs := '';
    for i := 0 to 11 do
      if g[i + 1] = '1' then
        hrs := hrs + IfThen(hrs = '', '', ', ') + TV_CHI[i];
    T(28, 290, 504, 32, 22, 'r', 1, SOFT, IfThen(en, 'Good hours: ', 'Giờ tốt: ') + hrs);   {noi18n}
    ch := 340;
  end;

  function Countdown: Boolean;
  var
    n: Integer;
    nm: string;
    dd: TDay;
  begin
    n := NextOwn(own, True, jd, nm);
    if n < 0 then
      n := NextOwn(own, False, jd, nm);
    if n < 0 then
      Exit(False);
    T(28, 22, 504, 76, 30, 'b', 0, WHITE, nm, 2);
    if n = 0 then
      T(28, 100, 504, 84, 60, 'h', 0, acc, IfThen(en, 'Today', 'Hôm nay'))   {noi18n}
    else
    begin
      T(28, 100, 200, 84, 80, 'h', 0, acc, IntToStr(n));
      dd := FromJd(jd + n);
      T(232, 104, 300, 40, 28, 'b', 0, WHITE, IfThen(en, IfThen(n = 1, 'day to go', 'days to go'), 'ngày nữa'));   {noi18n}
      T(232, 144, 300, 36, 24, 'r', 0, SOFT, Format('%.2d/%.2d/%d', [dd.D, dd.M, dd.Y]));
    end;
    ch := 206;
    Result := True;
  end;

  procedure Upcoming;
  var
    i, n, y: Integer;
    dd: TDay;
    x: TSpecial;
  begin
    T(28, 20, 504, 44, 30, 'b', 0, WHITE, IfThen(en, 'Coming up', 'Sắp tới'));   {noi18n}
    n := 0;
    for i := 0 to 370 do
    begin
      if n >= 4 then
        Break;
      dd := FromJd(jd + i);
      for x in Specials(own, dd, LunarOf(dd.D, dd.M, dd.Y), en) do
      begin
        if n >= 4 then
          Break;
        y := 72 + n * 50;
        T(28, y, 88, 44, 28, 'h', 0, acc, Format('%.2d/%.2d', [dd.D, dd.M]));
        T(120, y, 262, 44, 25, 'b', 0, WHITE, x.Name);
        T(386, y, 146, 44, 21, 'r', 2, SOFT, LeftText(i, en));
        Inc(n);
      end;
    end;
    ch := 72 + n * 50 + 18;
  end;

  function Quote: Boolean;
  var
    q: TStringArray;
    one, by: string;
    cut, sep: Integer;
  begin
    q := Lines(J.Get('quotes', ''));
    if Length(q) = 0 then
      Exit(False);
    one := q[(jd * 24 + Minute div 60) mod Length(q)];
    by := '';
    sep := Length(' — ');   {noi18n}
    cut := RPos(' — ', one);   {noi18n}
    if cut = 0 then
    begin
      sep := 3;
      cut := RPos(' - ', one);
    end;
    if cut > 1 then
    begin
      by := Trim(Copy(one, cut + sep, MaxInt));
      one := Trim(Copy(one, 1, cut - 1));
    end;
    R(28, 28, 6, 150, 3, acc);
    T(56, 24, 476, IfThen(by = '', 158, 118), 29, 'r', 0, WHITE, one, IfThen(by = '', 4, 3));
    if by <> '' then
      T(56, 146, 476, 34, 24, 'b', 0, SOFT, by);
    ch := 206;
    Result := True;
  end;

  function World: Boolean;
  var
    i, k, n, mi, diff, y: Integer;
    utc, at: Int64;
    c: TTvCity;
    df: string;
  begin
    n := 0;
    utc := Int64(jd) * 1440 + Minute - Offset;
    for i := 1 to 4 do
      for k := 0 to High(TV_CITIES) do
        if TV_CITIES[k].Id = J.Get('world' + IntToStr(i), '') then
        begin
          c := TV_CITIES[k];
          at := utc + CityOffset(c, utc);
          mi := at mod 1440;
          diff := at div 1440 - jd;
          y := 18 + n * 54;
          df := '';
          if diff <> 0 then
            df := IfThen(diff > 0, '+1', '-1') + IfThen(en, ' day', ' ngày');   {noi18n}
          T(28, y, 260, 50, 28, 'b', 0, WHITE, IfThen(en, c.En, c.Vi));
          T(290, y, 86, 50, 21, 'r', 2, DIM, df);
          T(380, y, 152, 50, 34, 'h', 2, WHITE, TvClockText(EncodeTime(mi div 60, mi mod 60, 0, 0), J.Get('clock24', True)));
          Inc(n);
        end;
    ch := 18 + n * 54 + 14;
    Result := n > 0;
  end;

  function Wifi: Boolean;
  var
    code, pw: string;
  begin
    code := TvWifiText(J.Get('ssid', ''), J.Get('wifiPass', ''));
    if code = '' then
      Exit(False);
    R(28, 24, 162, 162, 14, WHITE);
    Add('q', 40, 36, 138, 138, 0, 'r', 0, 0, $FF000000, code);
    T(214, 24, 318, 34, 24, 'b', 0, acc, IfThen(en, 'GUEST WI-FI', 'WI-FI CHO KHÁCH'));   {noi18n}
    T(214, 60, 318, 50, 36, 'h', 0, WHITE, J.Get('ssid', ''));
    pw := J.Get('wifiPass', '');
    if pw = '' then
      pw := IfThen(en, 'No password', 'Không cần mật khẩu')   {noi18n}
    else
      pw := IfThen(en, 'Password: ', 'Mật khẩu: ') + pw;   {noi18n}
    T(214, 112, 318, 36, 25, 'b', 0, WHITE, pw);
    T(214, 150, 318, 34, 22, 'r', 0, SOFT, IfThen(en, 'Scan the code to connect', 'Quét mã để kết nối'));   {noi18n}
    ch := 210;
    Result := True;
  end;

  function XStr(const K: string): string;
  begin
    Result := '';
    if X <> nil then
      Result := X.Get(K, '');
  end;

  function Birthday: Boolean;
  var
    all, hit: TPeople;
    q: TPerson;
    i, n, yy: Integer;
    nm: string;
  begin
    all := ParseStaff(J.Get('staff', ''));
    hit := nil;
    for q in all do
      if BornOn(q, jd) then
        Insert(q, hit, Length(hit));
    if Length(hit) > 0 then
    begin
      T(28, 24, 504, 36, 26, 'b', 0, acc, IfThen(en, 'BIRTHDAYS TODAY', 'SINH NHẬT HÔM NAY'));   {noi18n}
      n := Min(Length(hit), 4);
      for i := 0 to n - 1 do
      begin
        nm := hit[i].Name;
        if (i = 3) and (Length(hit) > 4) then
          nm := Format(IfThen(en, 'and %d more', 'và %d người nữa'), [Length(hit) - 3]);   {noi18n}
        T(28, 64 + i * 52, 504, 50, 36, 'h', 0, WHITE, nm);
      end;
      ch := 64 + n * 52 + 18;
      Exit(True);
    end;
    n := 0;
    for i := 1 to 30 do
      for q in all do
        if (n < 4) and BornOn(q, jd + i) then
        begin
          yy := 72 + n * 50;
          T(28, yy, 88, 44, 28, 'h', 0, acc, Format('%.2d/%.2d', [q.D, q.M]));
          T(120, yy, 262, 44, 25, 'b', 0, WHITE, q.Name);
          T(386, yy, 146, 44, 21, 'r', 2, SOFT, LeftText(i, en));
          Inc(n);
        end;
    Result := n > 0;
    if not Result then
      Exit;
    T(28, 20, 504, 44, 30, 'b', 0, WHITE, IfThen(en, 'Upcoming birthdays', 'Sinh nhật sắp tới'));   {noi18n}
    ch := 72 + n * 50 + 18;
  end;

  function Rooms: Boolean;
  var
    q: TBooking;
    n, yy: Integer;
    on: Boolean;
    sub: string;
  begin
    if Trim(J.Get('rooms', '')) = '' then
      Exit(False);
    T(28, 20, 504, 44, 30, 'b', 0, WHITE, IfThen(en, 'Meeting rooms', 'Lịch phòng họp'));   {noi18n}
    n := 0;
    for q in ParseRooms(J.Get('rooms', ''), today, dow) do
      if (q.B > Minute) and (n < 4) then
      begin
        yy := 74 + n * 66;
        on := q.A <= Minute;
        T(28, yy, 150, 34, 28, 'h', 0, IfThen(on, acc, WHITE), Format('%.2d:%.2d', [q.A div 60, q.A mod 60]));
        T(28, yy + 32, 150, 26, 20, 'r', 0, SOFT, Format('– %.2d:%.2d', [q.B div 60, q.B mod 60]));   {noi18n}
        T(136, yy, 396, 34, 26, 'b', 0, WHITE, IfThen(q.Topic = '', q.Room, q.Topic));
        sub := IfThen(q.Topic = '', '', q.Room);
        if on then
          sub := sub + IfThen(sub = '', '', ' · ') + IfThen(en, 'in progress', 'đang họp');   {noi18n}
        T(136, yy + 32, 396, 26, 20, 'r', 0, IfThen(on, acc, SOFT), sub);
        Inc(n);
      end;
    if n = 0 then
      T(28, 72, 504, 40, 26, 'r', 0, SOFT, IfThen(en, 'No more meetings today', 'Hôm nay không còn lịch họp'));   {noi18n}
    ch := IfThen(n = 0, 130, 74 + n * 66 + 12);
    Result := True;
  end;

  function BankCard: Boolean;
  var
    code, nm: string;
    i: Integer;
  begin
    code := TvBankCode(J.Get('bank', ''), J.Get('bankAcc', ''), J.Get('bankSum', ''), J.Get('bankNote', ''));
    if code = '' then
      Exit(False);
    nm := '';
    for i := 0 to High(TV_BANKS) do
      if TV_BANKS[i].Bin = J.Get('bank', '') then
        nm := TV_BANKS[i].Name;
    R(28, 24, 202, 202, 14, WHITE);
    Add('q', 40, 36, 178, 178, 0, 'r', 0, 0, $FF000000, code);
    T(254, 24, 278, 34, 22, 'b', 0, acc, IfThen(en, 'SCAN TO PAY', 'QUÉT ĐỂ CHUYỂN KHOẢN'));   {noi18n}
    T(254, 58, 278, 44, 32, 'h', 0, WHITE, nm);
    T(254, 102, 278, 38, 27, 'b', 0, WHITE, J.Get('bankAcc', ''));
    T(254, 140, 278, 54, 21, 'r', 0, SOFT, J.Get('bankName', ''), 2);
    nm := IfThen(en, ' VND', ' đ');   {noi18n}
    if J.Get('bankSum', '') <> '' then
      T(254, 194, 278, 36, 27, 'h', 0, acc, GroupText(J.Get('bankSum', ''), en) + nm);
    ch := 250;
    Result := True;
  end;

  function Rates: Boolean;
  var
    a, nm, v, part: string;
    l, parts: TStringArray;
    i, k, yy: Integer;
    auto: Boolean;
    fx: TJSONData;
  begin
    l := Lines(J.Get('rates', ''));
    if Length(l) > 6 then
      SetLength(l, 6);
    if Length(l) = 0 then
      Exit(False);
    T(28, 20, 504, 44, 30, 'b', 0, WHITE, IfThen(en, 'Rates', 'Tỷ giá, giá vàng'));   {noi18n}
    fx := nil;
    if X <> nil then
      fx := X.Find('fx');
    auto := False;
    for i := 0 to High(l) do
    begin
      a := l[i];
      k := FirstOf(a, ['|', #9]);
      yy := 72 + i * 50;
      nm := a;
      v := '';
      if k > 0 then
      begin
        nm := Trim(Copy(a, 1, k - 1));
        parts := Copy(a, k + 1, MaxInt).Split(['|', #9]);
        for k := 0 to High(parts) do
        begin
          part := Trim(parts[k]);
          v := v + IfThen(k = 0, '', ' – ') + part;   {noi18n}
        end;
      end
      else if (Length(a) = 3) and (FirstOf(a, [#0..#255] - ['A'..'Z']) = 0) then
      begin
        auto := True;
        nm := '1 ' + a;
        if a = 'XAU' then
          nm := IfThen(en, 'World gold / tael', 'Vàng thế giới / lượng');   {noi18n}
        v := '–';   {noi18n}
        if (fx is TJSONObject) and (TJSONObject(fx).Find(a) <> nil) then
          v := MoneyText(TJSONObject(fx).Floats[a], en);
      end;
      T(28, yy, 290, 46, 25, 'b', 0, WHITE, nm);
      T(320, yy, 212, 46, 28, 'h', 2, acc, v);
    end;
    ch := 72 + Length(l) * 50 + 16;
    if auto then
    begin
      T(28, ch - 8, 504, 30, 19, 'r', 0, DIM, IfThen(en, 'For reference', 'Giá tham khảo') + IfThen(XStr('fxDate') = '', '', ' · ' + XStr('fxDate')));   {noi18n}
      ch := ch + 32;
    end;
    Result := True;
  end;

  function Timer: Boolean;
  var
    n, a: Integer;
    v: string;
    c: LongWord;
  begin
    if (X = nil) or (X.Find('timer') = nil) then
      Exit(False);
    n := X.Integers['timer'];
    a := Abs(n);
    v := IfThen(n < 0, '+', '');
    if a >= 3600 then
      v := v + IntToStr(a div 3600) + ':';
    v := v + Format('%.2d:%.2d', [a div 60 mod 60, a mod 60]);
    c := WHITE;
    if n <= 0 then
      c := RED
    else if n <= 60 then
      c := AMBER;
    T(28, 22, 504, 38, 26, 'b', 0, acc, IfThen(XStr('timerName') <> '', XStr('timerName'), IfThen(en, 'TIMER', 'ĐẾM GIỜ')));   {noi18n}
    T(28, 60, 504, 112, 96, 'h', 0, c, v);
    ch := 188;
    if n <= 0 then
    begin
      T(28, 168, 504, 34, 24, 'b', 0, RED, IfThen(en, 'Time is up', 'Đã hết giờ'));   {noi18n}
      ch := 218;
    end;
    Result := True;
  end;

  function Score: Boolean;
  begin
    if (X = nil) or (X.Find('a') = nil) then
      Exit(False);
    T(28, 22, 236, 40, 28, 'b', 1, WHITE, IfThen(XStr('teamA') <> '', XStr('teamA'), IfThen(en, 'Team A', 'Đội A')));   {noi18n}
    T(296, 22, 236, 40, 28, 'b', 1, WHITE, IfThen(XStr('teamB') <> '', XStr('teamB'), IfThen(en, 'Team B', 'Đội B')));   {noi18n}
    T(28, 64, 220, 120, 104, 'h', 1, acc, IntToStr(X.Integers['a']));
    T(248, 64, 64, 120, 60, 'h', 1, DIM, '–');   {noi18n}
    T(312, 64, 220, 120, 104, 'h', 1, acc, IntToStr(X.Integers['b']));
    ch := 204;
    Result := True;
  end;

  function Guest: Boolean;
  begin
    if XStr('guest') = '' then
      Exit(False);
    R(28, 24, 162, 162, 14, WHITE);
    Add('q', 40, 36, 138, 138, 0, 'r', 0, 0, $FF000000, XStr('guest'));
    T(214, 24, 318, 34, 24, 'b', 0, acc, IfThen(en, 'SEND YOUR WISHES', 'GỬI LỜI CHÚC'));   {noi18n}
    T(214, 62, 318, 80, 30, 'h', 0, WHITE, IfThen(en, 'Your words and photos on this TV', 'Lời chúc, ảnh của bạn hiện lên TV'), 2);   {noi18n}
    T(214, 146, 318, 40, 20, 'r', 0, SOFT, IfThen(en, 'Same Wi-Fi, then scan', 'Vào cùng Wi-Fi rồi quét mã'));   {noi18n}
    ch := 210;
    Result := True;
  end;

  function Queue: Boolean;
  begin
    if XStr('queue') = '' then
      Exit(False);
    T(28, 22, 504, 38, 26, 'b', 0, acc, IfThen(en, 'NOW SERVING', 'ĐANG MỜI SỐ'));   {noi18n}
    T(28, 60, 300, 112, 96, 'h', 0, WHITE, XStr('queue'));
    if XStr('counter') <> '' then
    begin
      T(332, 70, 200, 34, 24, 'r', 1, SOFT, IfThen(en, 'Counter', 'Quầy'));   {noi18n}
      T(332, 104, 200, 64, 54, 'h', 1, acc, XStr('counter'));
    end;
    ch := 188;
    Result := True;
  end;

  function Fill(const Id: string): Boolean;
  begin
    Result := True;
    case Id of
      'weather':
        begin
          Add('i', 28, 20, 84, 84, 0, 'r', 0, 0, WHITE, WxIcon);
          T(136, 14, 150, 96, 60, 'h', 0, WHITE, WxTemp);
          T(290, 14, 242, 96, 28, 'r', 0, SOFT, WxSky, 2);
          ch := 124;
        end;
      'welcome':
        begin
          if J.Get('welcome', '') = '' then
            Exit(False);
          T(28, 24, 504, 36, 26, 'b', 0, acc, IfThen(en, 'WELCOME', 'CHÀO MỪNG'));   {noi18n}
          T(28, 66, 504, 112, 44, 'h', 0, WHITE, J.Get('welcome', ''), 2);
          ch := 200;
        end;
      'month': Month;
      'week': Week;
      'almanac': Almanac;
      'countdown': Result := Countdown;
      'upcoming': Upcoming;
      'quote': Result := Quote;
      'world': Result := World;
      'wifi': Result := Wifi;
      'birthday': Result := Birthday;
      'rooms': Result := Rooms;
      'bank': Result := BankCard;
      'rates': Result := Rates;
      'timer': Result := Timer;
      'score': Result := Score;
      'guest': Result := Guest;
      'queue': Result := Queue;
      'video':
        begin
          Add('v', 0, 0, TV_COL, 315, 18, 'r', 0, 0, $FF000000, J.Get('wvSrc', 'file'));
          T(28, 130, 504, 56, 32, 'b', 1, DIM, IfThen(J.Get('wvSrc', '') = 'youtube', 'YouTube', 'Video'));
          ch := 315;
        end;
    else
      Result := False;
    end;
  end;

var
  xs, ys: array[0..2] of Integer;
  ids: TStringArray;
  free: TTvOps;                // widget tự đặt chỗ: không theo cột, vẽ sau cùng
  box: TJSONObject;
  x0, y0: Integer;
  board, menu: Boolean;
  bottom, limit, top, cols, i, k, first, dy: Integer;
  id: string;
begin
  Result := nil;
  ops := nil;
  Dropped := '';
  if not TvWidgetsActive(J) then
    Exit;
  today := MkDay(Y, M, D);
  jd := JdOf(today);
  dow := jd mod 7;
  lun := LunarOf(D, M, Y);
  own := ParseDates(J.Get('dates', ''));
  acc := $FF000000 or HexRgb(J.Get('accent', ''), $3D9BFF);
  ink := InkOn(acc);
  en := J.Get('lang', '') = 'en';
  showLunar := J.Get('lunar', True);
  board := J.Get('layout', '') = 'board';
  menu := J.Get('layout', '') = 'menu';
  bottom := 1020;
  if board or menu then
    for i := 0 to J.Arrays['notices'].Count - 1 do
      if Trim(J.Arrays['notices'].Objects[i].Get('text', '')) <> '' then
        bottom := 890;
  if menu then
  begin
    k := 0;
    if X <> nil then
      k := X.Get('tick', 0);
    Exit(MenuBuild(J, bottom - 10, k));
  end;
  top := IfThen(board, 250, 64);
  cols := IfThen(board, 3, 1);
  // một cột: hơi thiếu chỗ thì thu nhỏ cả cột, tới MIN_PCT mới bỏ bớt widget
  limit := IfThen(board, bottom, top + (bottom - top) * 100 div MIN_PCT);
  for i := 0 to 2 do
  begin
    xs[i] := IfThen(board, 96 + i * (TV_COL + GAP), IfThen(J.Get('layout', '') = 'right', 96, 1920 - 96 - TV_COL));
    ys[i] := top;
  end;
  free := nil;
  ids := nil;
  if J.Get('weather', False) then
    ids := TStringArray.Create('weather');
  for i := 0 to J.Arrays['widgets'].Count - 1 do
  begin
    SetLength(ids, Length(ids) + 1);
    ids[High(ids)] := J.Arrays['widgets'].Strings[i];
  end;
  for id in ids do
  begin
    first := Length(ops);
    Add('r', 0, 0, TV_COL, 0, 18, 'r', 0, 0, CARD, id);
    ch := 0;
    if not Fill(id) then
    begin
      SetLength(ops, first);
      Continue;
    end;
    box := nil;
    for i := 0 to J.Arrays['boxes'].Count - 1 do
      if J.Arrays['boxes'].Objects[i].Strings['id'] = id then
        box := J.Arrays['boxes'].Objects[i];
    if box <> nil then
    begin
      k := box.Integers['s'];
      ops[first].H := ch;
      x0 := Max(0, Min(box.Integers['x'], 1920 - TV_COL * k div 100));
      y0 := Max(0, Min(box.Integers['y'], 1080 - ch * k div 100));
      for i := first to High(ops) do
      begin
        ops[i].X := x0 + ops[i].X * k div 100;
        ops[i].Y := y0 + ops[i].Y * k div 100;
        ops[i].W := ops[i].W * k div 100;
        ops[i].H := ops[i].H * k div 100;
        ops[i].Size := ops[i].Size * k div 100;
        Insert(ops[i], free, Length(free));
      end;
      SetLength(ops, first);
      Continue;
    end;
    k := 0;
    while (k < cols) and (ys[k] + ch > limit) do
      Inc(k);
    if k = cols then
    begin
      SetLength(ops, first);
      Dropped := Dropped + IfThen(Dropped = '', '', ',') + id;
      Continue;
    end;
    ops[first].H := ch;
    for i := first to High(ops) do
    begin
      ops[i].X := ops[i].X + xs[k];
      ops[i].Y := ops[i].Y + ys[k];
    end;
    ys[k] := ys[k] + ch + GAP;
  end;
  if not board and (ys[0] - GAP - top > bottom - top) then
  begin
    k := (bottom - top) * 100 div (ys[0] - GAP - top);
    // giữ mép sát lề màn hình
    dy := xs[0] + IfThen(J.Get('layout', '') = 'right', 0, TV_COL);
    for i := 0 to High(ops) do
    begin
      ops[i].X := dy - (dy - ops[i].X) * k div 100;
      ops[i].Y := top + (ops[i].Y - top) * k div 100;
      ops[i].W := ops[i].W * k div 100;
      ops[i].H := ops[i].H * k div 100;
      ops[i].Size := ops[i].Size * k div 100;
    end;
  end
  else if ((J.Get('layout', '') = 'center') or (J.Get('layout', '') = 'clock')) and (ys[0] > top) then
  begin
    dy := (bottom - ys[0] + GAP) div 2;
    for i := 0 to High(ops) do
      ops[i].Y := ops[i].Y + dy;
  end;
  Result := Concat(ops, free);
end;

function TvOpText(const O: TTvOp): string;
begin
  Result := Format('%s %d %d %d %d %d %s %d %d %s %s', [O.Kind, O.X, O.Y, O.W, O.H, O.Size, O.Font, O.Align, O.Lines, IntToHex(O.Color, 8), O.T]);
end;

function TvPresets: TTvPresets;

  procedure P(const AId, AName, ALayout, AWidgets: string; ALunar: Boolean; ATicker: Boolean = False);
  begin
    SetLength(Result, Length(Result) + 1);
    with Result[High(Result)] do
    begin
      Id := AId;
      Name := AName;
      Layout := ALayout;
      Widgets := AWidgets;
      Clock := True;
      Date := True;
      Lunar := ALunar;
      Ticker := ATicker;
    end;
  end;

begin
  Result := nil;
  P('simple', _('Tối giản'), 'corner', '', False);
  P('reception', _('Lễ tân'), 'center', 'welcome week wifi', True);
  P('meeting', _('Phòng họp'), 'corner', 'welcome week countdown wifi', False);
  P('office', _('Văn phòng'), 'board', 'month almanac countdown upcoming welcome', True);
  P('shop', _('Cửa hàng'), 'center', 'welcome countdown wifi', False, True);
  P('family', _('Gia đình'), 'corner', 'month upcoming quote', True);
  P('hotel', _('Khách sạn'), 'corner', 'welcome world wifi', False);
  P('cafe', _('Quán cà phê'), 'center', 'quote wifi', False, True);
  P('class', _('Lớp học'), 'board', 'week countdown upcoming quote', False);
  P('world', _('Giờ thế giới'), 'board', 'world month week quote', False);
  P('almanac', _('Lịch vạn niên'), 'corner', 'almanac month', True);
  P('oled', _('Di chuyển (TV OLED)'), 'float', '', True);
end;

function TvWidgetName(const Id: string): string;
begin
  case Id of
    'weather': Result := _('Thời tiết');
    'welcome': Result := _('Lời chào khách');
    'month': Result := _('Lịch tháng');
    'week': Result := _('Lịch tuần');
    'almanac': Result := _('Lịch vạn niên');
    'countdown': Result := _('Đếm ngược');
    'upcoming': Result := _('Ngày lễ sắp tới');
    'quote': Result := _('Trích dẫn');
    'world': Result := _('Giờ thế giới');
    'wifi': Result := _('QR kết nối Wi-Fi');
    'birthday': Result := _('Sinh nhật nhân viên');
    'rooms': Result := _('Lịch phòng họp');
    'bank': Result := _('QR chuyển khoản');
    'rates': Result := _('Tỷ giá, giá vàng');
    'timer': Result := _('Đếm giờ');
    'score': Result := _('Bảng tỉ số');
    'guest': Result := _('QR gửi lời chúc');
    'queue': Result := _('Số đang gọi');
    'video': Result := _('Video');
  else
    Result := Id;
  end;
end;

end.

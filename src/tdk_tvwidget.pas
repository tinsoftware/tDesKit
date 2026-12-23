{ tDesKit – widget của màn hình tTVKit (lịch, đếm ngược, trích dẫn, giờ thế giới…) tính ra danh sách nét vẽ theo khung 1920 × 1080,
  và các bố cục mẫu. Bản Pascal của Widgets.kt trong kho tTVKit: **đổi một bên thì đổi cả hai**, rồi chép tệp kết quả mẫu
  app/src/test/resources/tv-widgets.txt sang tests/tv-widgets.txt – `--tv-selftest tests/tv-widgets.txt` so từng nét. Không phụ thuộc LCL. }
unit tdk_tvwidget;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson;

type
  TTvOp = record
    Kind: Char;                    // r ô bo góc · t chữ · i biểu tượng thời tiết · q mã QR
    X, Y, W, H, Size: Integer;     // Size: cỡ chữ, hoặc bán kính góc
    Font: Char;                    // h đầu đề · b đậm · r thường
    Align, Lines: Integer;         // 0 trái, 1 giữa, 2 phải
    Color: LongWord;               // $AARRGGBB
    T: string;
  end;
  TTvOps = array of TTvOp;

  TTvPreset = record
    Name, Layout, Widgets: string;     // Widgets: cách nhau bởi dấu cách
    Clock, Date, Lunar, Ticker: Boolean;
  end;

  TTvPresets = array of TTvPreset;

  TTvCity = record
    Id, Vi, En: string;
    Off: Integer;
    Dst: Char;
  end;

const
  TV_COL = 560;
  TV_WIDGETS: array[0..8] of string = ('welcome', 'month', 'week', 'almanac', 'countdown', 'upcoming', 'quote', 'world', 'wifi');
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
function TvWidgetsBuild(J: TJSONObject; Y, M, D, Minute, Offset: Integer; const WxTemp, WxSky, WxIcon: string; out Dropped: string): TTvOps;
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
  WHITE = $FFFFFFFF;
  SOFT = $FFE2E8F0;
  DIM = $FF94A3B8;
  RED = $FFFCA5A5;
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
  Result := (l = 'board') or ((l <> 'float') and (l <> 'video') and (J.Arrays['widgets'].Count > 0));
end;

function TvWidgetsBuild(J: TJSONObject; Y, M, D, Minute, Offset: Integer; const WxTemp, WxSky, WxIcon: string; out Dropped: string): TTvOps;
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
    else
      Result := False;
    end;
  end;

var
  xs, ys: array[0..2] of Integer;
  ids: TStringArray;
  board: Boolean;
  bottom, top, cols, i, k, first, dy: Integer;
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
  bottom := 1020;
  if board then
    for i := 0 to J.Arrays['notices'].Count - 1 do
      if Trim(J.Arrays['notices'].Objects[i].Get('text', '')) <> '' then
        bottom := 890;
  top := IfThen(board, 250, 64);
  cols := IfThen(board, 3, 1);
  for i := 0 to 2 do
  begin
    xs[i] := IfThen(board, 96 + i * (TV_COL + GAP), 1920 - 96 - TV_COL);
    ys[i] := top;
  end;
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
    Add('r', 0, 0, TV_COL, 0, 18, 'r', 0, 0, CARD, '');
    ch := 0;
    if not Fill(id) then
    begin
      SetLength(ops, first);
      Continue;
    end;
    k := 0;
    while (k < cols) and (ys[k] + ch > bottom) do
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
  if (J.Get('layout', '') = 'center') and (ys[0] > top) then
  begin
    dy := (bottom - ys[0] + GAP) div 2;
    for i := 0 to High(ops) do
      ops[i].Y := ops[i].Y + dy;
  end;
  Result := ops;
end;

function TvOpText(const O: TTvOp): string;
begin
  Result := Format('%s %d %d %d %d %d %s %d %d %s %s', [O.Kind, O.X, O.Y, O.W, O.H, O.Size, O.Font, O.Align, O.Lines, IntToHex(O.Color, 8), O.T]);
end;

function TvPresets: TTvPresets;

  procedure P(const AName, ALayout, AWidgets: string; ALunar: Boolean; ATicker: Boolean = False);
  begin
    SetLength(Result, Length(Result) + 1);
    with Result[High(Result)] do
    begin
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
  P(_('Tối giản'), 'corner', '', False);
  P(_('Lễ tân'), 'center', 'welcome week wifi', True);
  P(_('Phòng họp'), 'corner', 'welcome week countdown wifi', False);
  P(_('Văn phòng'), 'board', 'month almanac countdown upcoming welcome', True);
  P(_('Cửa hàng'), 'center', 'welcome countdown wifi', False, True);
  P(_('Gia đình'), 'corner', 'month upcoming quote', True);
  P(_('Khách sạn'), 'corner', 'welcome world wifi', False);
  P(_('Quán cà phê'), 'center', 'quote wifi', False, True);
  P(_('Lớp học'), 'board', 'week countdown upcoming quote', False);
  P(_('Giờ thế giới'), 'board', 'world month week quote', False);
  P(_('Lịch vạn niên'), 'corner', 'almanac month', True);
  P(_('Di chuyển (TV OLED)'), 'float', '', True);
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
  else
    Result := Id;
  end;
end;

end.

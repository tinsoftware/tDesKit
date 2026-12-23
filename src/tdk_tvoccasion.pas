{ tDesKit – mẫu dịp lễ của màn hình tTVKit (lời chúc, màu, họa tiết, hiệu ứng, đếm ngược) và nhận diện link YouTube. Bản Pascal của
  Occasion.kt trong kho tTVKit: **đổi một bên thì đổi cả hai**, rồi chép app/src/test/resources/tv-occasion.txt sang tests/ –
  `--tv-selftest` so từng mẫu. TvEffectDraw chỉ là hình minh họa đứng yên cho khung xem trước. Không phụ thuộc LCL. }
unit tdk_tvoccasion;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, tdk_tvdecor;

type
  TTvOccasion = record
    Id, Name, Theme, Font, Back, Effect, HiVi, SubVi, HiEn, SubEn: string;
    Count: Boolean;
  end;
  TTvOccasions = array of TTvOccasion;

const
  TV_EFFECTS: array[0..6] of string = ('none', 'fireworks', 'petals', 'balloons', 'confetti', 'hearts', 'snow');
  { các khoá mẫu sẽ đổi – bỏ mẫu là trả lại đúng các khoá này }
  TV_OCC_KEYS: array[0..14] of string = ('occasion', 'layout', 'widgets', 'bgMode', 'bgStyle', 'font', 'effect', 'accent', 'color1', 'color2',
    'textColor', 'clockColor', 'greeting', 'greetSub', 'greetCount');

function TvOccasions: TTvOccasions;               // tên đã dịch
function TvOccasionIndex(const Id: string): Integer;
procedure TvOccasionApply(J: TJSONObject; const Id: string);
{ mẫu này có đếm ngược tới một ngày cố định không }
function TvOccasionDated(const Id: string): Boolean;
{ '' = không đếm }
function TvCountdown(const Id: string; T: TDateTime; En: Boolean): string;
// thay {year}, {tet} trong lời chúc
function TvGreetFill(const Text: string; T: TDateTime): string;
{ mã video 11 ký tự; '' = không nhận ra }
function TvYoutubeId(const Text: string): string;
function TvEffectName(const Id: string): string;
function TvEffectDraw(const Id: string): TTvDrawing;     // khung 19200 × 10800
function TvOccasionTest(const FN: string): string;

implementation

uses
  Math, StrUtils, DateUtils, tdk_i18n, tdk_tvcore;

function TvOccasions: TTvOccasions;

  procedure O(const Id, Name, Theme, Font, Back, Effect, HiVi, SubVi, HiEn, SubEn: string; Count: Boolean = False);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Id := Id;
    Result[High(Result)].Name := Name;
    Result[High(Result)].Theme := Theme;
    Result[High(Result)].Font := Font;
    Result[High(Result)].Back := Back;
    Result[High(Result)].Effect := Effect;
    Result[High(Result)].HiVi := HiVi;
    Result[High(Result)].SubVi := SubVi;
    Result[High(Result)].HiEn := HiEn;
    Result[High(Result)].SubEn := SubEn;
    Result[High(Result)].Count := Count;
  end;

begin
  Result := nil;
  O('birthday', _('Sinh nhật'), 'rose', 'hand', 'bokeh', 'balloons',
    'Chúc mừng sinh nhật', 'Thêm tuổi mới, thêm thật nhiều niềm vui', 'Happy Birthday', 'Wishing you a wonderful year ahead');   {noi18n}
  O('newyear', _('Năm mới'), 'night', 'poster', 'stars', 'fireworks',
    'Chúc mừng năm mới {year}', 'Sức khỏe – Thành công – Hạnh phúc', 'Happy New Year {year}', 'Health, happiness and success', True);   {noi18n}
  O('tet', _('Tết Nguyên đán'), 'tet', 'hand', 'blossom', 'petals',
    'Chúc mừng năm mới', 'Xuân {tet} – An khang thịnh vượng', 'Happy Lunar New Year', 'Peace, prosperity and good fortune', True);   {noi18n}
  O('midautumn', _('Tết Trung thu'), 'night', 'hand', 'stars', 'petals',
    'Vui Tết Trung thu', 'Trăng tròn sum vầy, nhà nhà ấm áp', 'Happy Mid-Autumn', 'Full moon, warm hearts, together again');   {noi18n}
  O('noel', _('Giáng sinh'), 'noel', 'hand', 'stars', 'snow',
    'Giáng sinh an lành', 'Chúc bạn và gia đình một mùa lễ ấm áp', 'Merry Christmas', 'Warm wishes to you and your family', True);   {noi18n}
  O('women', _('Phụ nữ 8/3, 20/10'), 'rose', 'hand', 'blossom', 'hearts',
    'Chúc mừng ngày Phụ nữ', 'Luôn xinh đẹp, hạnh phúc và thành công', 'Happy Women''s Day', 'Strength, joy and success');   {noi18n}
  O('teacher', _('Nhà giáo 20/11'), 'forest', 'serif', 'bokeh', 'petals',
    'Tri ân thầy cô', 'Chúc mừng ngày Nhà giáo Việt Nam 20/11', 'Happy Teachers'' Day', 'Thank you for everything you do');   {noi18n}
  O('opening', _('Khai trương'), 'tet', 'poster', 'rays', 'confetti',
    'Khai trương hồng phát', 'Trân trọng cảm ơn quý khách', 'Grand Opening', 'Thank you for joining us');   {noi18n}
  O('wedding', _('Đám cưới'), 'rose', 'serif', 'bokeh', 'hearts',
    'Lễ thành hôn', 'Trăm năm hạnh phúc', 'Just Married', 'With love, today and always');   {noi18n}
  O('guest', _('Đón khách, hội nghị'), 'blue', 'serif', 'waves', 'none',
    'Kính chào quý khách', 'Rất hân hạnh được đón tiếp', 'Welcome', 'We are glad to have you here');   {noi18n}
  O('sale', _('Khuyến mãi'), 'sunset', 'poster', 'rays', 'confetti',
    'Khuyến mãi lớn', 'Giảm giá đến 50%', 'Big Sale', 'Up to 50% off');   {noi18n}
end;

function TvOccasionIndex(const Id: string): Integer;
var
  l: TTvOccasions;
  i: Integer;
begin
  Result := -1;
  if Id = '' then
    Exit;
  l := TvOccasions;
  for i := 0 to High(l) do
    if l[i].Id = Id then
      Exit(i);
end;

procedure TvOccasionApply(J: TJSONObject; const Id: string);
var
  k: Integer;
  o: TTvOccasion;
  t: TTvTheme;
  en: Boolean;
begin
  k := TvOccasionIndex(Id);
  if k < 0 then
    Exit;
  o := TvOccasions[k];
  en := J.Get('lang', 'vi') = 'en';
  J.Strings['occasion'] := o.Id;
  J.Strings['layout'] := 'greet';
  J.Arrays['widgets'] := TJSONArray.Create;
  J.Strings['bgMode'] := 'gradient';
  J.Strings['bgStyle'] := o.Back;
  J.Strings['font'] := o.Font;
  J.Strings['effect'] := o.Effect;
  for t in TvThemes do
    if t.Id = o.Theme then
    begin
      J.Strings['accent'] := t.Accent;
      J.Strings['color1'] := t.Color1;
      J.Strings['color2'] := t.Color2;
      J.Strings['textColor'] := t.Text;
      J.Strings['clockColor'] := t.Clock;
    end;
  J.Strings['greeting'] := IfThen(en, o.HiEn, o.HiVi);
  J.Strings['greetSub'] := IfThen(en, o.SubEn, o.SubVi);
  J.Booleans['greetCount'] := o.Count;
end;

function TvOccasionDated(const Id: string): Boolean;
begin
  Result := (Id = 'newyear') or (Id = 'tet') or (Id = 'noel');
end;

function TvCountdown(const Id: string; T: TDateTime; En: Boolean): string;
var
  y, m, d: Word;
  goal, today: TDateTime;
  l: TLunarDay;
  i, n: Integer;
begin
  Result := '';
  DecodeDate(T, y, m, d);
  today := EncodeDate(y, m, d);
  goal := 0;
  if Id = 'newyear' then
  begin
    if (m = 1) and (d <= 7) then
      Exit;
    goal := EncodeDate(y + 1, 1, 1);
  end
  else if Id = 'noel' then
  begin
    if (m = 12) and ((d = 25) or (d = 26)) then
      Exit;
    goal := EncodeDate(y + IfThen((m = 12) and (d > 26), 1, 0), 12, 25);
  end
  else if Id = 'tet' then
  begin
    l := LunarOf(d, m, y);
    if (l.Month = 1) and not l.Leap and (l.Day <= 15) then
      Exit;
    for i := 1 to 400 do
    begin
      DecodeDate(today + i, y, m, d);
      l := LunarOf(d, m, y);
      if (l.Day = 1) and (l.Month = 1) and not l.Leap then
      begin
        goal := today + i;
        Break;
      end;
    end;
  end;
  if goal = 0 then
    Exit;
  n := Round(goal - today);
  if n > 1 then
    Exit(Format(IfThen(En, '%d days to go', 'Còn %d ngày'), [n]));   {noi18n}
  n := 86400 - SecondOfTheDay(T);
  Result := Format('%.2d:%.2d:%.2d', [n div 3600, n div 60 mod 60, n mod 60]);
end;

function TvGreetFill(const Text: string; T: TDateTime): string;
var
  y, m, d: Word;
  l: TLunarDay;
  k: Integer;
begin
  Result := Text;
  if Pos('{', Text) = 0 then
    Exit;
  DecodeDate(T, y, m, d);
  l := LunarOf(d, m, y);
  k := l.Year + IfThen(l.Month >= 7, 1, 0);
  Result := StringReplace(Result, '{year}', IntToStr(y + IfThen(m >= 7, 1, 0)), [rfReplaceAll]);
  Result := StringReplace(Result, '{tet}', TV_CAN[(k + 6) mod 10] + ' ' + TV_CHI[(k + 8) mod 12], [rfReplaceAll]);
end;

function TvYoutubeId(const Text: string): string;
const
  MARKS: array[0..6] of string = ('youtu.be/', '?v=', '&v=', '/embed/', '/shorts/', '/live/', '');
var
  mk: string;
  p: Integer;

  function IdAt(I: Integer): string;
  var
    k: Integer;
  begin
    k := I;
    while (k <= Length(Text)) and (Text[k] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-']) do
      Inc(k);
    if k - I = 11 then
      Result := Copy(Text, I, 11)
    else
      Result := '';
  end;

begin
  Result := '';
  if (Length(Text) = 11) and (IdAt(1) <> '') then
    Exit(Text);
  if Pos('youtu', Text) = 0 then
    Exit;
  for mk in MARKS do
  begin
    if mk = '' then
      Break;
    p := Pos(mk, Text);
    while (p > 0) and (Result = '') do
    begin
      Result := IdAt(p + Length(mk));
      p := PosEx(mk, Text, p + 1);
    end;
    if Result <> '' then
      Exit;
  end;
end;

function TvEffectName(const Id: string): string;
begin
  case Id of
    'fireworks': Result := _('Pháo hoa');
    'petals': Result := _('Cánh hoa rơi');
    'balloons': Result := _('Bong bóng bay');
    'confetti': Result := _('Pháo giấy');
    'hearts': Result := _('Trái tim');
    'snow': Result := _('Tuyết rơi');
  else
    Result := _('Không');
  end;
end;

{ ───────── hình minh họa hiệu ứng ───────── }

function TvEffectDraw(const Id: string): TTvDrawing;
var
  seed: LongWord;

  { dãy số cố định: khung xem trước vẽ lại không nhảy hình }
  function Rn(Lo, Hi: Integer): Integer;
  begin
    seed := LongWord((QWord(seed) * 1103515245 + 12345) and $7FFFFFFF);
    Result := Lo + Integer((seed shr 8) mod LongWord(Hi - Lo + 1));
  end;

  procedure Add(C: LongWord; const P: TTvPts);
  begin
    SetLength(Result.S, Length(Result.S) + 1);
    Result.S[High(Result.S)].Color := C;
    Result.S[High(Result.S)].T := '';
    Result.S[High(Result.S)].Size := 0;
    SetLength(Result.S[High(Result.S)].P, 1);
    Result.S[High(Result.S)].P[0] := P;
  end;

  { đường kín tham số: 0 tròn / bầu dục · 1 cánh hoa · 2 trái tim · 3 bong bóng · 4 chữ nhật }
  function Shape(Kind: Integer; X, Y, RX, RY, Ang: Double): TTvPts;
  var
    i, n: Integer;
    a, u, v: Double;
  begin
    n := IfThen(Kind = 4, 4, 28);
    Result := nil;
    SetLength(Result, n * 2);
    for i := 0 to n - 1 do
    begin
      a := 2 * Pi * i / n;
      u := Sin(a);
      v := -Cos(a);
      case Kind of
        1: u := u * 0.62 * (1 - 0.25 * v * v);
        2:
          begin
            u := Power(Abs(Sin(a)), 3) * Sign(Sin(a));
            v := -(13 * Cos(a) - 5 * Cos(2 * a) - 2 * Cos(3 * a) - Cos(4 * a)) / 16;
          end;
        3: if v > 0 then u := u * (1 - 0.18 * v);
        4:
          begin
            u := IfThen((i = 0) or (i = 3), -1, 1);
            v := IfThen(i < 2, -1, 1);
          end;
      end;
      u := u * RX;
      v := v * RY;
      Result[i * 2] := Round(X + u * Cos(Ang) - v * Sin(Ang));
      Result[i * 2 + 1] := Round(Y + u * Sin(Ang) + v * Cos(Ang));
    end;
  end;

const
  MIX: array[0..5] of LongWord = ($FB7185, $FDE047, $4ADE80, $38BDF8, $C4B5FD, $FDBA74);
  PET: array[0..3] of LongWord = ($F9A8D4, $FBCFE8, $FDE047, $FACC15);
  HRT: array[0..3] of LongWord = ($FB7185, $F9A8D4, $FDA4AF, $FFFFFF);
  BX: array[0..2] of Integer = (3300, 15600, 9800);
  BY: array[0..2] of Integer = (2900, 3600, 1500);
var
  i, k, z, x, y: Integer;
  a, r0, r1: Double;
begin
  Result := Default(TTvDrawing);
  Result.W := 19200;
  Result.H := 10800;
  seed := 20270101;
  case Id of
    'snow':
      for i := 1 to 110 do
      begin
        z := Rn(30, 90);
        Add($D2FFFFFF, Shape(0, Rn(0, 19200), Rn(0, 10800), z, z, 0));
      end;
    'petals':
      for i := 1 to 44 do
      begin
        z := Rn(120, 230);
        Add($DC000000 or PET[Rn(0, 3)], Shape(1, Rn(0, 19200), Rn(0, 10800), z, z, Rn(0, 628) / 100));
      end;
    'confetti':
      for i := 1 to 80 do
        Add($EB000000 or MIX[Rn(0, 5)], Shape(4, Rn(0, 19200), Rn(0, 10800), Rn(90, 170), Rn(20, 90), Rn(0, 628) / 100));
    'hearts':
      for i := 1 to 34 do
      begin
        z := Rn(120, 330);
        Add($BE000000 or HRT[Rn(0, 3)], Shape(2, Rn(0, 19200), Rn(0, 10800), z, z, Rn(-25, 25) / 100));
      end;
    'balloons':
      for i := 0 to 13 do
      begin
        z := Rn(460, 820);
        x := 700 + i * 1370 + Rn(-300, 300);
        y := Rn(700, 9800);
        Add($99FFFFFF, Shape(4, x, y + z * 2, 13, z * 0.8, 0.04));
        Add($A5000000 or MIX[i mod 6], Shape(3, x, y, z * 0.95, z * 1.17, 0));
        Add($66FFFFFF, Shape(0, x - z * 0.35, y - z * 0.5, z * 0.13, z * 0.27, 0.5));
      end;
    'fireworks':
      for k := 0 to 2 do
        for i := 0 to 45 do
        begin
          a := 2 * Pi * i / 46;
          r1 := (2600 + k * 350) * IfThen(Odd(i), 0.58, 0.95) * Rn(92, 108) / 100;
          r0 := r1 * 0.86;
          Add($DC000000 or MIX[(k * 2 + 1) mod 6], Shape(4, BX[k] + Cos(a) * (r0 + r1) / 2, BY[k] + Sin(a) * (r0 + r1) / 2, (r1 - r0) / 2, 26, a));
        end;
  end;
end;

{ ───────── so với app TV ───────── }

function TvOccasionTest(const FN: string): string;
const
  KEYS: array[0..11] of string = ('layout', 'bgMode', 'bgStyle', 'font', 'effect', 'accent', 'color1', 'color2', 'textColor', 'clockColor', 'greeting', 'greetSub');
var
  f: TStringList;
  p: TStringArray;
  i, n: Integer;
  g, w: string;
  j: TJSONObject;
  t: TDateTime;
begin
  Result := '';
  n := 0;
  f := TStringList.Create;
  try
    f.LoadFromFile(FN);
    for i := 0 to f.Count - 1 do
    begin
      p := TrimRight(f[i]).Split(['|']);
      if Length(p) < 3 then
        Continue;
      Inc(n);
      g := '';
      w := '';
      if (p[0] = 'occ') and (Length(p) = 18) then
      begin
        j := TJSONObject.Create(['lang', p[2]]);
        try
          TvOccasionApply(j, p[1]);
          for g in KEYS do
            w := w + j.Get(g, '?') + '|';
          w := w + IfThen(j.Get('greetCount', False), 'true', 'false');
        finally
          j.Free;
        end;
        g := string.Join('|', Copy(p, 5, 13));
      end
      else if (p[0] = 'count') and (Length(p) = 10) then
      begin
        t := EncodeDateTime(StrToInt(p[2]), StrToInt(p[3]), StrToInt(p[4]), StrToInt(p[5]), StrToInt(p[6]), StrToInt(p[7]), 0);
        w := TvCountdown(p[1], t, False) + '|' + TvCountdown(p[1], t, True);
        g := p[8] + '|' + p[9];
      end
      else if p[0] = 'fill' then
      begin
        w := TvGreetFill('{year} {tet}', EncodeDate(StrToInt(p[1]), StrToInt(p[2]), StrToInt(p[3])));
        g := p[4];
      end
      else if p[0] = 'yt' then
      begin
        w := TvYoutubeId(p[1]);
        g := p[2];
      end
      else
        g := '?';
      if g <> w then
        Result := Result + Trim(f[i]) + ' <> ' + w + '; ';
    end;
  finally
    f.Free;
  end;
  if n < 60 then
    Result := Result + 'occasion: ' + IntToStr(n) + '; ';   {noi18n}
end;

end.

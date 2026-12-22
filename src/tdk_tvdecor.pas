{ tDesKit – đồng hồ kim / LED / thẻ lật, hình nền dựng sẵn, bộ phông, bảng màu của màn hình tTVKit. Bản Pascal của Decor.kt trong
  kho tTVKit: **đổi một bên thì đổi cả hai**, rồi chép app/src/test/resources/tv-decor.txt sang tests/tv-decor.txt –
  `--tv-selftest` so mã băm từng hình. Tọa độ nguyên, không phụ thuộc LCL. }
unit tdk_tvdecor;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TTvPts = array of Integer;          // x, y, x, y…
  TTvShape = record
    Color: LongWord;                  // $AARRGGBB
    P: array of TTvPts;               // nhiều đường: tô chẵn lẻ (vành khăn). Chữ: một khung chữ nhật
    T: string;
    Size: Integer;
  end;
  TTvDrawing = record
    W, H: Integer;
    S: array of TTvShape;
  end;
  TTvTheme = record
    Id, Name, Accent, Color1, Color2, Text, Clock: string;
  end;
  TTvThemes = array of TTvTheme;

const
  TV_CLOCKS: array[0..3] of string = ('digital', 'analog', 'led', 'flip');
  TV_BACKS: array[0..9] of string = ('plain', 'waves', 'hills', 'hex', 'dots', 'rays', 'bokeh', 'stars', 'geo', 'blossom');
  TV_FONTS: array[0..5] of string = ('tech', 'modern', 'serif', 'round', 'hand', 'poster');

function TvClockDraw(const Style: string; H, M, S: Integer; Sec, H24: Boolean; Main, Accent: LongWord): TTvDrawing;
{ họa tiết phủ lên nền chuyển màu, khung 19200 × 10800 }
function TvBackDraw(const Style: string; Accent: LongWord): TTvDrawing;
function TvDrawHash(const D: TTvDrawing): string;
function TvThemes: TTvThemes;                 // tên đã dịch
function TvClockName(const Id: string): string;
function TvBackName(const Id: string): string;
function TvFontName(const Id: string): string;
{ '' nếu mọi hình khớp tệp mẫu }
function TvDecorTest(const FN: string): string;

implementation

uses
  Math, tdk_i18n;

function R(V: Double): Integer; inline;
begin
  Result := Floor(V + 0.500001);     // số đúng nửa làm tròn như nhau trên mọi máy
end;

function Al(C: LongWord; A: Integer): LongWord; inline;
begin
  Result := (C and $FFFFFF) or LongWord(A) shl 24;
end;

function Circle(X, Y, Rad, N: Integer): TTvPts;
var
  i: Integer;
  a: Double;
begin
  Result := nil;
  SetLength(Result, N * 2);
  for i := 0 to N - 1 do
  begin
    a := 2 * Pi * i / N;
    Result[i * 2] := R(X + Rad * Sin(a));
    Result[i * 2 + 1] := R(Y - Rad * Cos(a));
  end;
end;

function Pts(const A: array of Integer): TTvPts;
var
  i: Integer;
begin
  Result := nil;
  SetLength(Result, Length(A));
  for i := 0 to High(A) do
    Result[i] := A[i];
end;

function Box(X, Y, W, H: Integer): TTvPts;
begin
  Result := Pts([X, Y, X + W, Y, X + W, Y + H, X, Y + H]);
end;

function RoundBox(X, Y, W, H, Rad: Integer): TTvPts;
var
  q, i, cx, cy: Integer;
  a: Double;
begin
  Result := nil;
  SetLength(Result, 72);
  for q := 0 to 3 do
    for i := 0 to 8 do
    begin
      a := Pi / 2 * (q + i / 8);
      cx := IfThen(q < 2, X + W - Rad, X + Rad);
      cy := IfThen((q = 1) or (q = 2), Y + H - Rad, Y + Rad);
      Result[(q * 9 + i) * 2] := R(cx + Rad * Sin(a));
      Result[(q * 9 + i) * 2 + 1] := R(cy - Rad * Cos(a));
    end;
end;

function Hand(C, Ang, A, B, Wa, Wb: Integer): TTvPts;
var
  t, sn, k: Double;

  procedure P(I, D: Integer; Side: Double);
  begin
    Result[I] := R(C + D * sn + Side * k);
    Result[I + 1] := R(C - D * k + Side * sn);
  end;

begin
  Result := nil;
  SetLength(Result, 8);
  t := 2 * Pi * Ang / 43200;
  sn := Sin(t);
  k := Cos(t);
  P(0, A, -Wa / 2);
  P(2, B, -Wb / 2);
  P(4, B, Wb / 2);
  P(6, A, Wa / 2);
end;

procedure Add(var D: TTvDrawing; C: LongWord; const P1: TTvPts; const P2: TTvPts = nil);
begin
  SetLength(D.S, Length(D.S) + 1);
  with D.S[High(D.S)] do
  begin
    Color := C;
    T := '';
    Size := 0;
    SetLength(P, IfThen(P2 = nil, 1, 2));
    P[0] := P1;
    if P2 <> nil then
      P[1] := P2;
  end;
end;

procedure AddTxt(var D: TTvDrawing; C: LongWord; X, Y, W, H, Sz: Integer; const Tx: string);
begin
  Add(D, C, Box(X, Y, W, H));
  D.S[High(D.S)].T := Tx;
  D.S[High(D.S)].Size := Sz;
end;

procedure Analog(var D: TTvDrawing; H, M, S: Integer; Sec: Boolean; Main, Accent: LongWord);
const
  C = 2000;
var
  i, w: Integer;
begin
  D.W := 4000;
  D.H := 4000;
  Add(D, $40000000, Circle(C, C, 1980, 96));
  Add(D, Main, Circle(C, C, 1990, 96), Circle(C, C, 1925, 96));
  for i := 0 to 59 do
  begin
    w := IfThen(i mod 5 = 0, 56, 22);
    if i mod 5 = 0 then
      Add(D, Main, Hand(C, i * 720, 1620, 1830, w, w))
    else
      Add(D, Al(Main, $80), Hand(C, i * 720, 1740, 1830, w, w));
  end;
  AddTxt(D, Main, C - 400, C - 1320 - 260, 800, 520, 440, '12');
  AddTxt(D, Main, C + 1320 - 400, C - 260, 800, 520, 440, '3');
  AddTxt(D, Main, C - 400, C + 1320 - 260, 800, 520, 440, '6');
  AddTxt(D, Main, C - 1320 - 400, C - 260, 800, 520, 440, '9');
  Add(D, Main, Hand(C, (H mod 12) * 3600 + M * 60, -220, 1000, 130, 70));
  Add(D, Main, Hand(C, M * 720 + IfThen(Sec, S * 12, 0), -260, 1520, 90, 44));
  if Sec then
    Add(D, Accent, Hand(C, S * 720, -380, 1680, 34, 20));
  Add(D, Accent, Circle(C, C, 105, 32));
end;

procedure Led(var D: TTvDrawing; HH, M, S: Integer; Sec, H24: Boolean; const Ap: string; Main, Accent: LongWord);
const
  ON_: array[0..9] of Byte = ($3F, $06, $5B, $4F, $66, $6D, $7D, $07, $7F, $6F);
var
  x, at, i: Integer;

  procedure Digit(N: Integer; Col: LongWord; Y, W, Hg, T: Integer);
  var
    bits, mid, q, g: Integer;

    function Hz(CY: Integer): TTvPts;
    begin
      Result := Pts([x + q + g, CY, x + T + g, CY - q, x + W - T - g, CY - q, x + W - q - g, CY, x + W - T - g, CY + q, x + T + g, CY + q]);
    end;

    function Vt(CX, Y1, Y2: Integer): TTvPts;
    begin
      Result := Pts([CX, Y1 + g, CX + q, Y1 + q + g, CX + q, Y2 - q - g, CX, Y2 - g, CX - q, Y2 - q - g, CX - q, Y1 + q + g]);
    end;

    procedure Seg(I: Integer; const P: TTvPts);
    begin
      if bits shr I and 1 = 1 then
        Add(D, Col, P)
      else
        Add(D, Al(Col, $1A), P);
    end;

  begin
    bits := 0;
    if N >= 0 then
      bits := ON_[N];
    mid := Hg div 2;
    q := T div 2;
    g := T div 8;
    Seg(0, Hz(Y + q));
    Seg(1, Vt(x + W - q, Y + q, Y + mid));
    Seg(2, Vt(x + W - q, Y + mid, Y + Hg - q));
    Seg(3, Hz(Y + Hg - q));
    Seg(4, Vt(x + q, Y + mid, Y + Hg - q));
    Seg(5, Vt(x + q, Y + q, Y + mid));
    Seg(6, Hz(Y + mid));
    x := x + W;
  end;

begin
  x := 320;
  Add(D, $73000000, nil);            // tấm nền – điền sau khi biết bề rộng
  if (HH < 10) and not H24 then
    Digit(-1, Main, 260, 1100, 2000, 240)
  else
    Digit(HH div 10, Main, 260, 1100, 2000, 240);
  x := x + 220;
  Digit(HH mod 10, Main, 260, 1100, 2000, 240);
  x := x + 240;
  Add(D, Main, Box(x, 820, 230, 230), Box(x, 1470, 230, 230));
  x := x + 230 + 240;
  Digit(M div 10, Main, 260, 1100, 2000, 240);
  x := x + 220;
  Digit(M mod 10, Main, 260, 1100, 2000, 240);
  if Sec then
  begin
    x := x + 320;
    Digit(S div 10, Accent, 1260, 550, 1000, 130);
    x := x + 110;
    Digit(S mod 10, Accent, 1260, 550, 1000, 130);
  end;
  if Ap <> '' then
  begin
    at := IfThen(Sec, x - 1210, x + 260);
    AddTxt(D, Accent, at, 260, 1210, 560, 560, Ap);
    if not Sec then
      x := x + 260 + 1210;
  end;
  x := x + 320;
  i := 0;
  D.S[i].P[0] := RoundBox(0, 0, x, 2520, 300);
  D.W := x;
  D.H := 2520;
end;

procedure Flip(var D: TTvDrawing; HH, M, S: Integer; Sec, H24: Boolean; const Ap: string; Main, Accent: LongWord);
var
  x: Integer;

  procedure Card(const T: string; Col: LongWord; const Small: string);
  begin
    Add(D, $F2111827, RoundBox(x, 0, 2500, 2400, 260));
    Add(D, $14FFFFFF, RoundBox(x, 0, 2500, 1200, 260));
    AddTxt(D, Col, x, 0, 2500, 2400, 1900, T);
    if Small <> '' then
      AddTxt(D, Accent, x + 100, 60, 700, 380, 300, Small);
    Add(D, $B3000000, Box(x, 1180, 2500, 40));
    x := x + 2500;
  end;

begin
  x := 0;
  if H24 then
    Card(Format('%.2d', [HH]), Main, Ap)
  else
    Card(IntToStr(HH), Main, Ap);
  x := x + 220;
  Card(Format('%.2d', [M]), Main, '');
  if Sec then
  begin
    x := x + 220;
    Card(Format('%.2d', [S]), Accent, '');
  end;
  D.W := x;
  D.H := 2400;
end;

function TvClockDraw(const Style: string; H, M, S: Integer; Sec, H24: Boolean; Main, Accent: LongWord): TTvDrawing;
var
  hh: Integer;
  ap: string;
begin
  Result.S := nil;
  Result.W := 1;
  Result.H := 1;
  hh := H;
  ap := '';
  if not H24 then
  begin
    hh := IfThen(H mod 12 = 0, 12, H mod 12);
    if H < 12 then
      ap := 'AM'
    else
      ap := 'PM';
  end;
  if Style = 'analog' then
    Analog(Result, H, M, S, Sec, Main, Accent)
  else if Style = 'led' then
    Led(Result, hh, M, S, Sec, H24, ap, Main, Accent)
  else
    Flip(Result, hh, M, S, Sec, H24, ap, Main, Accent);
end;

function TvBackDraw(const Style: string; Accent: LongWord): TTvDrawing;
const
  W = 19200;
  H = 10800;
  NX = 9;
  NY = 6;
  CUT: array[0..1, 0..5] of Integer = ((0, 1, 2, 1, 3, 2), (0, 1, 3, 0, 3, 2));
var
  seed: LongWord;
  i, j, k, n, x, y, q, a, t, c, cx, cy, row, col: Integer;
  u, v: Integer;
  cc: LongWord;
  p: TTvPts;
  gx, gy: array[0..(NX + 1) * (NY + 1) - 1] of Integer;
  vv: array[0..3] of Integer;
  a1, a2: Double;
  left: Boolean;

  function Rnd(N: Integer): Integer;
  begin
    seed := LongWord((QWord(seed) * 1103515245 + 12345) and $7FFFFFFF);
    Result := Integer(seed shr 8) mod N;
  end;

  procedure Ridge(C: LongWord; Base, M1, L1, M2, L2, Ph: Integer);
  var
    x, n: Integer;
    p: TTvPts;
  begin
    p := nil;
    SetLength(p, (W div 200 + 1) * 2 + 4);
    n := 0;
    x := 0;
    while x <= W do
    begin
      p[n] := x;
      p[n + 1] := R(Base + M1 * Sin(2 * Pi * (x + Ph) / L1) + M2 * Sin(2 * Pi * (x + 3 * Ph) / L2));
      n := n + 2;
      x := x + 200;
    end;
    p[n] := W;
    p[n + 1] := H;
    p[n + 2] := 0;
    p[n + 3] := H;
    Add(Result, C, p);
  end;

begin
  Result.W := W;
  Result.H := H;
  Result.S := nil;
  seed := 20261;
  if Style = 'waves' then
  begin
    Ridge($12FFFFFF, 5600, 900, 17000, 260, 7000, 0);
    Ridge(Al(Accent, $24), 6900, 760, 14000, 300, 5600, 4200);
    Ridge($14FFFFFF, 8100, 620, 11500, 220, 4700, 9100);
    Ridge(Al(Accent, $30), 9300, 420, 9800, 160, 3900, 2600);
  end
  else if Style = 'hills' then
  begin
    Add(Result, $0DFFFFFF, Circle(14800, 2600, 1700, 64));
    Add(Result, $33FFFFFF, Circle(14800, 2600, 1050, 64));
    Ridge($33000000, 7000, 900, 15000, 420, 4300, 1000);
    Ridge($4D000000, 8200, 760, 11000, 300, 3100, 5200);
    Ridge($66000000, 9400, 480, 13000, 260, 2700, 8300);
  end
  else if Style = 'hex' then
  begin
    for row := 0 to 9 do
      for col := 0 to 15 do
      begin
        cx := R(col * 760 * 1.7320508) + IfThen(Odd(row), 658, 0);
        cy := row * 760 * 3 div 2;
        k := Rnd(100);
        Add(Result, $14FFFFFF, Circle(cx, cy, 750, 6), Circle(cx, cy, 722, 6));
        if k < 12 then
          Add(Result, Al(Accent, $22), Circle(cx, cy, 700, 6))
        else if k < 22 then
          Add(Result, $0DFFFFFF, Circle(cx, cy, 700, 6));
      end;
  end
  else if Style = 'dots' then
  begin
    for row := 0 to 17 do
      for col := 0 to 31 do
      begin
        cc := $1FFFFFFF;
        if (row + col) mod 7 = 0 then
          cc := Al(Accent, $55);
        Add(Result, cc, Circle(300 + col * 600, 300 + row * 600, 24 + (col * 18 + row * 32) div 12, 12));
      end;
  end
  else if Style = 'rays' then
  begin
    i := 0;
    while i < 40 do
    begin
      a1 := 2 * Pi * i / 40;
      a2 := 2 * Pi * (i + 1) / 40;
      cc := $10FFFFFF;
      if i mod 8 = 0 then
        cc := Al(Accent, $1C);
      Add(Result, cc, Pts([9600, 11800, R(9600 + 24000 * Sin(a1)), R(11800 - 24000 * Cos(a1)), R(9600 + 24000 * Sin(a2)), R(11800 - 24000 * Cos(a2))]));
      i := i + 2;
    end;
  end
  else if Style = 'bokeh' then
  begin
    for i := 1 to 34 do
    begin
      x := Rnd(W);
      y := Rnd(H);
      q := 300 + Rnd(1300);
      a := 10 + Rnd(26);
      cc := $FFFFFF;
      if Rnd(3) = 0 then
        cc := Accent;
      Add(Result, Al(cc, a), Circle(x, y, q, 56));
      Add(Result, Al(cc, a), Circle(x, y, q, 56), Circle(x, y, q - 36, 56));
    end;
  end
  else if Style = 'stars' then
  begin
    for i := 1 to 190 do
    begin
      x := Rnd(W);
      y := Rnd(H);
      q := 8 + Rnd(18);
      Add(Result, Al($FFFFFF, 60 + Rnd(160)), Circle(x, y, q, 10));
    end;
    for i := 1 to 14 do
    begin
      x := Rnd(W);
      y := Rnd(H * 2 div 3);
      q := 60 + Rnd(70);
      t := q div 7;
      cc := $CCFFFFFF;
      if Rnd(2) = 0 then
        cc := Al(Accent, $CC);
      Add(Result, cc, Pts([x, y - q, x + t, y - t, x + q, y, x + t, y + t, x, y + q, x - t, y + t, x - q, y, x - t, y - t]));
    end;
  end
  else if Style = 'geo' then
  begin
    for j := 0 to NY do
      for i := 0 to NX do
      begin
        k := j * (NX + 1) + i;
        x := Rnd(1100) - 550;
        y := Rnd(1000) - 500;
        gx[k] := i * W div NX + IfThen((i = 0) or (i = NX), 0, x);
        gy[k] := j * H div NY + IfThen((j = 0) or (j = NY), 0, y);
      end;
    for j := 0 to NY - 1 do
      for i := 0 to NX - 1 do
      begin
        k := j * (NX + 1) + i;
        vv[0] := k;
        vv[1] := k + 1;
        vv[2] := k + NX + 1;
        vv[3] := k + NX + 2;
        c := IfThen(Rnd(2) = 0, 0, 1);
        for t := 0 to 1 do
        begin
          q := Rnd(40);
          if q < 14 then
            cc := Al(0, 8 + q * 3)
          else if q < 34 then
            cc := Al($FFFFFF, q - 10)
          else
            cc := Al(Accent, q);
          p := nil;
          SetLength(p, 6);
          for n := 0 to 2 do
          begin
            p[n * 2] := gx[vv[CUT[c, t * 3 + n]]];
            p[n * 2 + 1] := gy[vv[CUT[c, t * 3 + n]]];
          end;
          Add(Result, cc, p);
        end;
      end;
  end
  else if Style = 'blossom' then
    for i := 1 to 46 do
    begin
      left := Rnd(2) = 0;
      u := Rnd(1000);
      u := u * Rnd(1000) div 1000;
      v := Rnd(1000);
      v := v * Rnd(1000) div 1000;
      x := IfThen(left, u * 11, W - u * 11);
      y := IfThen(left, v * 9, H - v * 9);
      q := 130 + Rnd(300);
      a := 40 + Rnd(70);
      t := Rnd(43200);
      for j := 0 to 4 do
      begin
        a1 := 2 * Pi * (t + j * 8640) / 43200;
        Add(Result, Al(Accent, a), Circle(R(x + q * Sin(a1)), R(y - q * Cos(a1)), q * 5 div 8, 20));
      end;
      Add(Result, Al($FFFFFF, a), Circle(x, y, q div 3, 16));
    end;
end;

{$push}{$Q-}{$R-}
function TvDrawHash(const D: TTvDrawing): string;
var
  v: LongWord;
  i, j, k: Integer;

  procedure B(N: Integer);
  begin
    v := LongWord((v xor LongWord(N and 255)) * 16777619);
  end;

  procedure A(N: LongWord);
  begin
    B(N and 255);
    B(N shr 8 and 255);
    B(N shr 16 and 255);
    B(N shr 24);
  end;

begin
  v := $811C9DC5;
  A(LongWord(D.W));
  A(LongWord(D.H));
  for i := 0 to High(D.S) do
  begin
    A(D.S[i].Color);
    A(LongWord(D.S[i].Size));
    for j := 1 to Length(D.S[i].T) do
      A(Ord(D.S[i].T[j]));
    for j := 0 to High(D.S[i].P) do
    begin
      A(Length(D.S[i].P[j]));
      for k := 0 to High(D.S[i].P[j]) do
        A(LongWord(D.S[i].P[j][k]));
    end;
  end;
  Result := IntToHex(v, 8) + ' ' + IntToStr(Length(D.S));
end;
{$pop}

function TvThemes: TTvThemes;

  procedure T(const Id, Name, Accent, C1, C2, Tx, Ck: string);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Id := Id;
    Result[High(Result)].Name := Name;
    Result[High(Result)].Accent := Accent;
    Result[High(Result)].Color1 := C1;
    Result[High(Result)].Color2 := C2;
    Result[High(Result)].Text := Tx;
    Result[High(Result)].Clock := Ck;
  end;

begin
  Result := nil;
  T('blue', _('Xanh dương'), '#3D9BFF', '#0F172A', '#1D4ED8', '#FFFFFF', '#FFFFFF');
  T('night', _('Đêm'), '#FBBF24', '#020617', '#1E293B', '#F8FAFC', '#FDE68A');
  T('forest', _('Rừng'), '#A3E635', '#052E16', '#15803D', '#F7FEE7', '#D9F99D');
  T('ocean', _('Biển'), '#22D3EE', '#082F49', '#0E7490', '#ECFEFF', '#A5F3FC');
  T('sunset', _('Hoàng hôn'), '#FDBA74', '#4C1D95', '#C2410C', '#FFF7ED', '#FED7AA');
  T('tet', _('Tết'), '#FACC15', '#7F1D1D', '#B91C1C', '#FEF9C3', '#FDE047');
  T('rose', _('Hồng'), '#F9A8D4', '#500724', '#BE185D', '#FDF2F8', '#FBCFE8');
  T('violet', _('Tím'), '#C4B5FD', '#1E1B4B', '#6D28D9', '#F5F3FF', '#DDD6FE');
  T('coffee', _('Cà phê'), '#FCD34D', '#1C1917', '#78350F', '#FEF3C7', '#FDE68A');
  T('noel', _('Giáng sinh'), '#F87171', '#022C22', '#166534', '#F0FDF4', '#FECACA');
end;

function TvClockName(const Id: string): string;
begin
  case Id of
    'analog': Result := _('Kim');
    'led': Result := _('Đèn LED');
    'flip': Result := _('Thẻ lật');
  else
    Result := _('Số');
  end;
end;

function TvBackName(const Id: string): string;
begin
  case Id of
    'waves': Result := _('Sóng');
    'hills': Result := _('Đồi núi');
    'hex': Result := _('Tổ ong');
    'dots': Result := _('Chấm bi');
    'rays': Result := _('Tia sáng');
    'bokeh': Result := _('Đốm sáng');
    'stars': Result := _('Trời sao');
    'geo': Result := _('Khối đa giác');
    'blossom': Result := _('Hoa mai, hoa đào');
  else
    Result := _('Trơn');
  end;
end;

function TvFontName(const Id: string): string;
begin
  case Id of
    'modern': Result := _('Hiện đại') + ' (Be Vietnam Pro)';   {noi18n}
    'serif': Result := _('Sang trọng') + ' (Playfair Display)';   {noi18n}
    'round': Result := _('Tròn mềm') + ' (Quicksand)';   {noi18n}
    'hand': Result := _('Viết tay') + ' (Dancing Script)';   {noi18n}
    'poster': Result := _('Áp phích') + ' (Anton)';   {noi18n}
  else
    Result := _('Công nghệ') + ' (Chakra Petch)';   {noi18n}
  end;
end;

function TvDecorTest(const FN: string): string;
var
  f: TStringList;
  i, n: Integer;
  a: TStringArray;
  g: string;
begin
  Result := '';
  n := 0;
  f := TStringList.Create;
  try
    f.LoadFromFile(FN);
    for i := 0 to f.Count - 1 do
    begin
      a := Trim(f[i]).Split([' ']);
      if (Length(a) = 4) and (a[0] = 'back') then
        g := TvDrawHash(TvBackDraw(a[1], $FF3D9BFF))
      else if (Length(a) = 8) and (a[0] = 'clock') then
        g := TvDrawHash(TvClockDraw(a[1], StrToInt(a[2]), StrToInt(a[3]), StrToInt(a[4]), Odd(StrToInt(a[5])), StrToInt(a[5]) and 2 = 0, $FFF8FAFC, $FFFBBF24))
      else
        Continue;
      Inc(n);
      if g <> a[High(a) - 1] + ' ' + a[High(a)] then
        Result := Result + Trim(f[i]) + ' <> ' + g + '; ';
    end;
  finally
    f.Free;
  end;
  if n < 20 then
    Result := Result + 'decor: ' + IntToStr(n) + '; ';   {noi18n}
end;

end.

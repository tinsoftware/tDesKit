{ tDesKit – trao đổi khoá X25519 (RFC 7748), thuần Pascal, không phụ thuộc LCL.
  Số học trường mod 2^255-19 theo cách biểu diễn 16 × 16 bit (kiểu TweetNaCl, miền công cộng) – cùng cách với tkit_ed25519
  (unit đó là lõi chung tKit, không sửa – nên phần trường được viết lại ở đây).
  Dùng cho kênh mã hóa của Remote Desktop (tdk_proto): khoá tạm mỗi phiên + khoá định danh lâu dài của máy nhận kết nối. }
unit tdk_x25519;

{$mode objfpc}{$H+}
{$R-}{$Q-}

interface

{ Sk: khoá bí mật 32 byte (chuỗi byte) → khoá công khai 32 byte }
function X25519Public(const Sk: string): string;
{ bí mật chung 32 byte = Sk × Pk; '' nếu kết quả toàn 0 (khoá công khai xấu) }
function X25519Shared(const Sk, Pk: string): string;
{ kiểm thử theo vector RFC 7748 mục 5.2 và 6.1; '' = đạt }
function X25519SelfTest: string;

implementation

uses
  SysUtils, tdk_crypto;

type
  TGf = array[0..15] of Int64;

procedure Car(var o: TGf);
var
  i: Integer;
  c: Int64;
begin
  for i := 0 to 15 do
  begin
    o[i] := o[i] + (Int64(1) shl 16);
    c := SarInt64(o[i], 16);
    if i < 15 then
      o[i + 1] := o[i + 1] + c - 1
    else
      o[0] := o[0] + 38 * (c - 1);
    o[i] := o[i] - (c shl 16);
  end;
end;

procedure Sel(var p, q: TGf; b: Int64);
var
  i: Integer;
  t, c: Int64;
begin
  c := not (b - 1);
  for i := 0 to 15 do
  begin
    t := c and (p[i] xor q[i]);
    p[i] := p[i] xor t;
    q[i] := q[i] xor t;
  end;
end;

procedure Pack(out o: array of Byte; const n: TGf);
var
  i, j: Integer;
  b: Int64;
  m, t: TGf;
begin
  t := n;
  Car(t);
  Car(t);
  Car(t);
  for j := 0 to 1 do
  begin
    m[0] := t[0] - $ffed;
    for i := 1 to 14 do
    begin
      m[i] := t[i] - $ffff - (SarInt64(m[i - 1], 16) and 1);
      m[i - 1] := m[i - 1] and $ffff;
    end;
    m[15] := t[15] - $7fff - (SarInt64(m[14], 16) and 1);
    b := SarInt64(m[15], 16) and 1;
    m[14] := m[14] and $ffff;
    Sel(t, m, 1 - b);
  end;
  for i := 0 to 15 do
  begin
    o[2 * i] := Byte(t[i] and $ff);
    o[2 * i + 1] := Byte(SarInt64(t[i], 8) and $ff);
  end;
end;

procedure Unpack(out o: TGf; const n: array of Byte);
var
  i: Integer;
begin
  for i := 0 to 15 do
    o[i] := n[2 * i] + (Int64(n[2 * i + 1]) shl 8);
  o[15] := o[15] and $7fff;
end;

procedure FA(out o: TGf; const a, b: TGf);
var
  i: Integer;
begin
  for i := 0 to 15 do
    o[i] := a[i] + b[i];
end;

procedure FZ(out o: TGf; const a, b: TGf);
var
  i: Integer;
begin
  for i := 0 to 15 do
    o[i] := a[i] - b[i];
end;

procedure FM(out o: TGf; const a, b: TGf);
var
  i, j: Integer;
  t: array[0..30] of Int64;
begin
  for i := 0 to 30 do
    t[i] := 0;
  for i := 0 to 15 do
    for j := 0 to 15 do
      t[i + j] := t[i + j] + a[i] * b[j];
  for i := 0 to 14 do
    t[i] := t[i] + 38 * t[i + 16];
  for i := 0 to 15 do
    o[i] := t[i];
  Car(o);
  Car(o);
end;

procedure FSq(out o: TGf; const a: TGf);
begin
  FM(o, a, a);
end;

procedure Inv(out o: TGf; const i: TGf);
var
  c: TGf;
  a: Integer;
begin
  c := i;
  for a := 253 downto 0 do
  begin
    FSq(c, c);
    if (a <> 2) and (a <> 4) then
      FM(c, c, i);
  end;
  o := c;
end;

function ScalarMult(const Sk, Pk: string): string;
const
  C121665: TGf = ($DB41, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
var
  z: array[0..31] of Byte;
  pkb: array[0..31] of Byte;
  outb: array[0..31] of Byte;
  x, a, b, c, d, e, f: TGf;
  i: Integer;
  r: Int64;
begin
  for i := 0 to 31 do
  begin
    z[i] := Byte(Sk[i + 1]);
    pkb[i] := Byte(Pk[i + 1]);
  end;
  z[31] := (z[31] and 127) or 64;
  z[0] := z[0] and 248;
  Unpack(x, pkb);
  for i := 0 to 15 do
  begin
    b[i] := x[i];
    a[i] := 0;
    c[i] := 0;
    d[i] := 0;
  end;
  a[0] := 1;
  d[0] := 1;
  for i := 254 downto 0 do
  begin
    r := (z[i shr 3] shr (i and 7)) and 1;
    Sel(a, b, r);
    Sel(c, d, r);
    FA(e, a, c);
    FZ(a, a, c);
    FA(c, b, d);
    FZ(b, b, d);
    FSq(d, e);
    FSq(f, a);
    FM(a, c, a);
    FM(c, b, e);
    FA(e, a, c);
    FZ(a, a, c);
    FSq(b, a);
    FZ(c, d, f);
    FM(a, c, C121665);
    FA(a, a, d);
    FM(c, c, a);
    FM(a, d, f);
    FM(d, b, x);
    FSq(b, e);
    Sel(a, b, r);
    Sel(c, d, r);
  end;
  Inv(c, c);
  FM(a, a, c);
  Pack(outb, a);
  SetLength(Result, 32);
  Move(outb[0], Result[1], 32);
end;

function X25519Public(const Sk: string): string;
var
  base: string;
begin
  base := #9 + StringOfChar(#0, 31);
  Result := ScalarMult(Sk, base);
end;

function X25519Shared(const Sk, Pk: string): string;
var
  i: Integer;
  acc: Byte;
begin
  Result := '';
  if (Length(Sk) <> 32) or (Length(Pk) <> 32) then
    Exit;
  Result := ScalarMult(Sk, Pk);
  acc := 0;
  for i := 1 to 32 do
    acc := acc or Byte(Result[i]);
  if acc = 0 then
    Result := '';
end;

function X25519SelfTest: string;
var
  r: string;
begin
  Result := '';
  // RFC 7748 mục 5.2 – vector 1
  r := X25519Shared(HexToBin('a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4'),
    HexToBin('e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c'));
  if BinToHexStr(r) <> 'c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552' then
    Exit('X25519 RFC 7748 5.2');   {noi18n}
  // RFC 7748 mục 6.1 – Alice / Bob
  r := X25519Public(HexToBin('77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a'));
  if BinToHexStr(r) <> '8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a' then
    Exit('X25519 RFC 7748 6.1 public');   {noi18n}
  r := X25519Shared(HexToBin('5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb'),
    HexToBin('8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a'));
  if BinToHexStr(r) <> '4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742' then
    Exit('X25519 RFC 7748 6.1 shared');   {noi18n}
end;

end.

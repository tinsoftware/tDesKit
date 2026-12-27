{ tDesKit – mã hóa chuẩn, thuần Pascal (không thư viện ngoài, không phụ thuộc LCL):
  - ChaCha20-Poly1305 AEAD theo RFC 8439 (cùng cấp an toàn với AES-256-GCM; dùng trong TLS 1.3, WireGuard).
  - HMAC-SHA256 (RFC 2104) và PBKDF2-HMAC-SHA256 (RFC 8018) để đổi mật khẩu sao lưu thành khoá.
  - Bộ kiểm thử theo vector chính thức của RFC: SelfTest (CLI --selftest-crypto, CI).
  Chuỗi Pascal (AnsiString) dùng như mảng byte. }
unit tdk_crypto;

{$mode objfpc}{$H+}
{$R-}{$Q-}

interface

uses
  SysUtils;

{ khoá 32 byte, nonce 12 byte → bản mã + thẻ 16 byte cuối }
function AeadSeal(const Key, Nonce, Plain, Aad: string): string;
{ False nếu sai khoá / tệp bị sửa (thẻ không khớp) }
function AeadOpen(const Key, Nonce, Sealed, Aad: string; out Plain: string): Boolean;
function ChaCha20Xor(const Key, Nonce: string; Counter: LongWord; const Data: string): string;
function Poly1305Mac(const Key32, Msg: string): string;
function Sha256Raw(const S: string): string;
function HmacSha256(const Key, Msg: string): string;
function Pbkdf2Sha256(const Pass, Salt: string; Iter, DkLen: Integer): string;
function RandomBytes(N: Integer): string;
function HexToBin(const H: string): string;
function BinToHexStr(const B: string): string;
{ so sánh không lộ thời gian }
function SameBytes(const A, B: string): Boolean;
{ kiểm thử theo RFC 8439 / RFC 6070-style PBKDF2-SHA256; '' = đạt, ngược lại mô tả chỗ sai }
function SelfTest: string;

implementation

uses
  tkit_sha256;

function HexToBin(const H: string): string;
var
  i: Integer;
begin
  SetLength(Result, Length(H) div 2);
  for i := 1 to Length(Result) do
    Result[i] := Chr(StrToInt('$' + Copy(H, i * 2 - 1, 2)));
end;

function BinToHexStr(const B: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(B) do
    Result := Result + LowerCase(IntToHex(Ord(B[i]), 2));
end;

function SameBytes(const A, B: string): Boolean;
var
  i: Integer;
  d: Byte;
begin
  if Length(A) <> Length(B) then
    Exit(False);
  d := 0;
  for i := 1 to Length(A) do
    d := d or (Ord(A[i]) xor Ord(B[i]));
  Result := d = 0;
end;

{ ───────── SHA-256 / HMAC / PBKDF2 ───────── }

function Sha256Raw(const S: string): string;
begin
  Result := HexToBin(Sha256String(S));
end;

function HmacSha256(const Key, Msg: string): string;
var
  k, ipad, opad: string;
  i: Integer;
begin
  k := Key;
  if Length(k) > 64 then
    k := Sha256Raw(k);
  k := k + StringOfChar(#0, 64 - Length(k));
  SetLength(ipad, 64);
  SetLength(opad, 64);
  for i := 1 to 64 do
  begin
    ipad[i] := Chr(Ord(k[i]) xor $36);
    opad[i] := Chr(Ord(k[i]) xor $5C);
  end;
  Result := Sha256Raw(opad + Sha256Raw(ipad + Msg));
end;

function Pbkdf2Sha256(const Pass, Salt: string; Iter, DkLen: Integer): string;
var
  blk, i, j: Integer;
  u, t: string;
begin
  Result := '';
  blk := 1;
  while Length(Result) < DkLen do
  begin
    u := HmacSha256(Pass, Salt + Chr((blk shr 24) and $FF) + Chr((blk shr 16) and $FF) + Chr((blk shr 8) and $FF) + Chr(blk and $FF));
    t := u;
    for i := 2 to Iter do
    begin
      u := HmacSha256(Pass, u);
      for j := 1 to 32 do
        t[j] := Chr(Ord(t[j]) xor Ord(u[j]));
    end;
    Result := Result + t;
    Inc(blk);
  end;
  SetLength(Result, DkLen);
end;

function IfThenInt(C: Boolean; A, B: Integer): Integer;
begin
  if C then Result := A else Result := B;
end;

function RandomBytes(N: Integer): string;
var
  g: TGUID;
  {$IFDEF UNIX}
  h: THandle;
  k: Integer;
  {$ENDIF}
  got: Integer;
begin
  Result := '';
  {$IFDEF UNIX}
  // nguồn ngẫu nhiên của hệ điều hành
  // FileOpen / FileRead: không đổi biến toàn cục FileMode (Reset dùng nó – nhiều luồng gọi cùng lúc)
  h := FileOpen('/dev/urandom', fmOpenRead or fmShareDenyNone);
  if h <> THandle(-1) then
  begin
    SetLength(Result, N);
    got := 0;
    while got < N do
    begin
      k := FileRead(h, Result[got + 1], N - got);
      if k <= 0 then
        Break;
      Inc(got, k);
    end;
    FileClose(h);
    if got = N then
      Exit;
    Result := '';
  end;
  {$ENDIF}
  // Windows: CoCreateGuid dùng bộ sinh số ngẫu nhiên mật mã của hệ điều hành (GUID v4, 122 bit ngẫu nhiên / lần)
  while Length(Result) < N do
  begin
    CreateGUID(g);
    SetLength(Result, Length(Result) + SizeOf(g));
    Move(g, Result[Length(Result) - SizeOf(g) + 1], SizeOf(g));
  end;
  SetLength(Result, N);
  // trộn qua SHA-256 theo từng khối để dùng hết entropy, bỏ cấu trúc version / variant của GUID
  if N > 0 then
  begin
    got := 0;
    while got < N do
    begin
      Move(Sha256Raw(Result + IntToStr(got))[1], Result[got + 1], IfThenInt(N - got < 32, N - got, 32));
      Inc(got, 32);
    end;
  end;
end;

{ ───────── ChaCha20 (RFC 8439 mục 2.3–2.4) ───────── }

function Le32(const S: string; P: Integer): LongWord; inline;
begin
  Result := LongWord(Ord(S[P])) or (LongWord(Ord(S[P + 1])) shl 8) or (LongWord(Ord(S[P + 2])) shl 16) or (LongWord(Ord(S[P + 3])) shl 24);
end;

function RotL(X: LongWord; N: Integer): LongWord; inline;
begin
  Result := (X shl N) or (X shr (32 - N));
end;

procedure QR(var A, B, C, D: LongWord); inline;
begin
  A := A + B; D := RotL(D xor A, 16);
  C := C + D; B := RotL(B xor C, 12);
  A := A + B; D := RotL(D xor A, 8);
  C := C + D; B := RotL(B xor C, 7);
end;

procedure ChaChaBlock(const Key, Nonce: string; Counter: LongWord; out Blk: array of Byte);
var
  st, x: array[0..15] of LongWord;
  i: Integer;
begin
  st[0] := $61707865; st[1] := $3320646e; st[2] := $79622d32; st[3] := $6b206574;
  for i := 0 to 7 do
    st[4 + i] := Le32(Key, 1 + i * 4);
  st[12] := Counter;
  for i := 0 to 2 do
    st[13 + i] := Le32(Nonce, 1 + i * 4);
  x := st;
  for i := 1 to 10 do
  begin
    QR(x[0], x[4], x[8], x[12]); QR(x[1], x[5], x[9], x[13]); QR(x[2], x[6], x[10], x[14]); QR(x[3], x[7], x[11], x[15]);
    QR(x[0], x[5], x[10], x[15]); QR(x[1], x[6], x[11], x[12]); QR(x[2], x[7], x[8], x[13]); QR(x[3], x[4], x[9], x[14]);
  end;
  for i := 0 to 15 do
  begin
    x[i] := x[i] + st[i];
    Blk[i * 4] := x[i] and $FF;
    Blk[i * 4 + 1] := (x[i] shr 8) and $FF;
    Blk[i * 4 + 2] := (x[i] shr 16) and $FF;
    Blk[i * 4 + 3] := (x[i] shr 24) and $FF;
  end;
end;

function ChaCha20Xor(const Key, Nonce: string; Counter: LongWord; const Data: string): string;
var
  st, x: array[0..15] of LongWord;
  ks: array[0..63] of Byte absolute x;
  i, p, m: Integer;
  d: PByte;
begin
  Result := Data;
  if Result = '' then
    Exit;
  UniqueString(Result);   // một lần – ghi qua con trỏ (gán Result[i] gọi kiểm "chuỗi riêng" với từng byte, chậm với khung hình lớn)
  d := PByte(@Result[1]);
  // trạng thái dựng một lần cho cả tin (khoá / nonce không đổi), mỗi khối chỉ đổi bộ đếm – cùng phép tính với ChaChaBlock
  st[0] := $61707865; st[1] := $3320646e; st[2] := $79622d32; st[3] := $6b206574;
  for i := 0 to 7 do
    st[4 + i] := Le32(Key, 1 + i * 4);
  for i := 0 to 2 do
    st[13 + i] := Le32(Nonce, 1 + i * 4);
  p := 0;
  while p < Length(Data) do
  begin
    st[12] := Counter;
    x := st;
    for i := 1 to 10 do
    begin
      QR(x[0], x[4], x[8], x[12]); QR(x[1], x[5], x[9], x[13]); QR(x[2], x[6], x[10], x[14]); QR(x[3], x[7], x[11], x[15]);
      QR(x[0], x[5], x[10], x[15]); QR(x[1], x[6], x[11], x[12]); QR(x[2], x[7], x[8], x[13]); QR(x[3], x[4], x[9], x[14]);
    end;
    for i := 0 to 15 do
      x[i] := x[i] + st[i];   // máy little-endian (Poly1305 bên dưới cũng yêu cầu) → byte của x đúng thứ tự dòng khoá
    Inc(Counter);
    m := Length(Data) - p;
    if m >= 64 then
    begin
      for i := 0 to 15 do
        PLongWord(d + p)[i] := PLongWord(d + p)[i] xor x[i];
    end
    else
      for i := 0 to m - 1 do
        d[p + i] := d[p + i] xor ks[i];
    Inc(p, 64);
  end;
end;

{ ───────── Poly1305 (RFC 8439 mục 2.5 – kiểu poly1305-donna 26 bit) ───────── }

function Poly1305Mac(const Key32, Msg: string): string;
const
  M26 = $3FFFFFF;
var
  r0, r1, r2, r3, r4, s1, s2, s3, s4, h0, h1, h2, h3, h4, c, g0, g1, g2, g3, g4, mask, hibit: LongWord;
  d0, d1, d2, d3, d4, f: QWord;
  blk: string;
  p, n: Integer;
begin
  r0 := Le32(Key32, 1) and $3FFFFFF;
  r1 := (Le32(Key32, 4) shr 2) and $3FFFF03;
  r2 := (Le32(Key32, 7) shr 4) and $3FFC0FF;
  r3 := (Le32(Key32, 10) shr 6) and $3F03FFF;
  r4 := (Le32(Key32, 13) shr 8) and $00FFFFF;
  s1 := r1 * 5; s2 := r2 * 5; s3 := r3 * 5; s4 := r4 * 5;
  h0 := 0; h1 := 0; h2 := 0; h3 := 0; h4 := 0;
  p := 1;
  while p <= Length(Msg) do
  begin
    n := Length(Msg) - p + 1;
    if n >= 16 then
    begin
      // khối đủ 16 byte: đọc thẳng từ Msg (không cấp phát chuỗi tạm mỗi 16 byte)
      hibit := 1 shl 24;
      h0 := h0 + (Le32(Msg, p) and M26);
      h1 := h1 + ((Le32(Msg, p + 3) shr 2) and M26);
      h2 := h2 + ((Le32(Msg, p + 6) shr 4) and M26);
      h3 := h3 + ((Le32(Msg, p + 9) shr 6) and M26);
      h4 := h4 + ((Le32(Msg, p + 12) shr 8) or hibit);
    end
    else
    begin
      blk := Copy(Msg, p, n) + #1 + StringOfChar(#0, 15 - n);
      hibit := 0;
      h0 := h0 + (Le32(blk, 1) and M26);
      h1 := h1 + ((Le32(blk, 4) shr 2) and M26);
      h2 := h2 + ((Le32(blk, 7) shr 4) and M26);
      h3 := h3 + ((Le32(blk, 10) shr 6) and M26);
      h4 := h4 + ((Le32(blk, 13) shr 8) or hibit);
    end;
    Inc(p, 16);
    d0 := QWord(h0) * r0 + QWord(h1) * s4 + QWord(h2) * s3 + QWord(h3) * s2 + QWord(h4) * s1;
    d1 := QWord(h0) * r1 + QWord(h1) * r0 + QWord(h2) * s4 + QWord(h3) * s3 + QWord(h4) * s2;
    d2 := QWord(h0) * r2 + QWord(h1) * r1 + QWord(h2) * r0 + QWord(h3) * s4 + QWord(h4) * s3;
    d3 := QWord(h0) * r3 + QWord(h1) * r2 + QWord(h2) * r1 + QWord(h3) * r0 + QWord(h4) * s4;
    d4 := QWord(h0) * r4 + QWord(h1) * r3 + QWord(h2) * r2 + QWord(h3) * r1 + QWord(h4) * r0;
    c := LongWord(d0 shr 26); h0 := LongWord(d0) and M26;
    d1 := d1 + c; c := LongWord(d1 shr 26); h1 := LongWord(d1) and M26;
    d2 := d2 + c; c := LongWord(d2 shr 26); h2 := LongWord(d2) and M26;
    d3 := d3 + c; c := LongWord(d3 shr 26); h3 := LongWord(d3) and M26;
    d4 := d4 + c; c := LongWord(d4 shr 26); h4 := LongWord(d4) and M26;
    h0 := h0 + c * 5; c := h0 shr 26; h0 := h0 and M26;
    h1 := h1 + c;
  end;
  // rút gọn đầy đủ
  c := h1 shr 26; h1 := h1 and M26;
  h2 := h2 + c; c := h2 shr 26; h2 := h2 and M26;
  h3 := h3 + c; c := h3 shr 26; h3 := h3 and M26;
  h4 := h4 + c; c := h4 shr 26; h4 := h4 and M26;
  h0 := h0 + c * 5; c := h0 shr 26; h0 := h0 and M26;
  h1 := h1 + c;
  // h - p
  g0 := h0 + 5; c := g0 shr 26; g0 := g0 and M26;
  g1 := h1 + c; c := g1 shr 26; g1 := g1 and M26;
  g2 := h2 + c; c := g2 shr 26; g2 := g2 and M26;
  g3 := h3 + c; c := g3 shr 26; g3 := g3 and M26;
  g4 := h4 + c - (1 shl 26);
  mask := (g4 shr 31) - 1;
  g0 := g0 and mask; g1 := g1 and mask; g2 := g2 and mask; g3 := g3 and mask; g4 := g4 and mask;
  mask := not mask;
  h0 := (h0 and mask) or g0; h1 := (h1 and mask) or g1; h2 := (h2 and mask) or g2; h3 := (h3 and mask) or g3; h4 := (h4 and mask) or g4;
  h0 := h0 or (h1 shl 26);
  h1 := (h1 shr 6) or (h2 shl 20);
  h2 := (h2 shr 12) or (h3 shl 14);
  h3 := (h3 shr 18) or (h4 shl 8);
  // + s
  f := QWord(h0) + Le32(Key32, 17); h0 := LongWord(f);
  f := QWord(h1) + Le32(Key32, 21) + (f shr 32); h1 := LongWord(f);
  f := QWord(h2) + Le32(Key32, 25) + (f shr 32); h2 := LongWord(f);
  f := QWord(h3) + Le32(Key32, 29) + (f shr 32); h3 := LongWord(f);
  SetLength(Result, 16);
  Move(h0, Result[1], 4);
  Move(h1, Result[5], 4);
  Move(h2, Result[9], 4);
  Move(h3, Result[13], 4);
  {$IFDEF ENDIAN_BIG}
  {$ERROR Poly1305: cần máy little-endian}
  {$ENDIF}
end;

{ ───────── AEAD (RFC 8439 mục 2.8) ───────── }

function Le64Str(V: QWord): string;
var
  i: Integer;
begin
  SetLength(Result, 8);
  for i := 1 to 8 do
  begin
    Result[i] := Chr(V and $FF);
    V := V shr 8;
  end;
end;

function Pad16(N: Integer): string;
begin
  if N mod 16 = 0 then
    Result := ''
  else
    Result := StringOfChar(#0, 16 - N mod 16);
end;

function AeadTag(const Key, Nonce, Aad, Ct: string): string;
var
  blk: array[0..63] of Byte;
  otk: string;
begin
  ChaChaBlock(Key, Nonce, 0, blk);
  SetLength(otk, 32);
  Move(blk[0], otk[1], 32);
  Result := Poly1305Mac(otk, Aad + Pad16(Length(Aad)) + Ct + Pad16(Length(Ct)) + Le64Str(Length(Aad)) + Le64Str(Length(Ct)));
end;

function AeadSeal(const Key, Nonce, Plain, Aad: string): string;
var
  ct: string;
begin
  if (Length(Key) <> 32) or (Length(Nonce) <> 12) then
    raise Exception.Create('AEAD: khoá 32 byte, nonce 12 byte');   {noi18n}
  ct := ChaCha20Xor(Key, Nonce, 1, Plain);
  Result := ct + AeadTag(Key, Nonce, Aad, ct);
end;

function AeadOpen(const Key, Nonce, Sealed, Aad: string; out Plain: string): Boolean;
var
  ct, tag: string;
begin
  Plain := '';
  Result := False;
  if (Length(Key) <> 32) or (Length(Nonce) <> 12) or (Length(Sealed) < 16) then
    Exit;
  ct := Copy(Sealed, 1, Length(Sealed) - 16);
  tag := Copy(Sealed, Length(Sealed) - 15, 16);
  if not SameBytes(AeadTag(Key, Nonce, Aad, ct), tag) then
    Exit;
  Plain := ChaCha20Xor(Key, Nonce, 1, ct);
  Result := True;
end;

{ ───────── kiểm thử theo RFC ───────── }

function SelfTest: string;
var
  k, n, ct, pt, aad, outp: string;
  blk: array[0..63] of Byte;
  b: string;
  i: Integer;
begin
  Result := '';
  // RFC 8439 2.3.2 – khối ChaCha20
  k := '';
  for i := 0 to 31 do
    k := k + Chr(i);
  ChaChaBlock(k, HexToBin('000000090000004a00000000'), 1, blk);
  SetLength(b, 64);
  Move(blk[0], b[1], 64);
  if Copy(BinToHexStr(b), 1, 32) <> '10f1e7e4d13b5915500fdd1fa32071c4' then
    Exit('chacha20 block');   {noi18n}
  // RFC 8439 2.5.2 – Poly1305
  if BinToHexStr(Poly1305Mac(HexToBin('85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b'),
    'Cryptographic Forum Research Group')) <> 'a8061dc1305136c6c22b8baf0c0127a9' then
    Exit('poly1305');   {noi18n}
  // RFC 8439 2.8.2 – AEAD
  k := '';
  for i := $80 to $9F do
    k := k + Chr(i);
  n := HexToBin('070000004041424344454647');
  aad := HexToBin('50515253c0c1c2c3c4c5c6c7');
  pt := 'Ladies and Gentlemen of the class of ''99: If I could offer you only one tip for the future, sunscreen would be it.';
  ct := AeadSeal(k, n, pt, aad);
  if Copy(BinToHexStr(ct), 1, 32) <> 'd31a8d34648e60db7b86afbc53ef7ec2' then
    Exit('aead ciphertext');   {noi18n}
  if BinToHexStr(Copy(ct, Length(ct) - 15, 16)) <> '1ae10b594f09e26a7e902ecbd0600691' then
    Exit('aead tag');   {noi18n}
  if not AeadOpen(k, n, ct, aad, outp) or (outp <> pt) then
    Exit('aead open');   {noi18n}
  ct[5] := Chr(Ord(ct[5]) xor 1);
  if AeadOpen(k, n, ct, aad, outp) then
    Exit('aead tamper');   {noi18n}
  // PBKDF2-HMAC-SHA256 (vector chuẩn: "password" / "salt")
  if BinToHexStr(Pbkdf2Sha256('password', 'salt', 1, 32)) <> '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b' then
    Exit('pbkdf2 c=1');   {noi18n}
  if BinToHexStr(Pbkdf2Sha256('password', 'salt', 4096, 32)) <> 'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a' then
    Exit('pbkdf2 c=4096');   {noi18n}
end;

end.

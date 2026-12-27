{ tDesKit – giao thức Remote Desktop (tDK1): kênh TCP mã hóa đầu cuối, không phụ thuộc LCL.

  Bắt tay (chữ thường, chưa mã hóa – chỉ khoá công khai):
    máy điều khiển → máy được điều khiển: 'TDK1' · phiên bản · khoá tạm X25519 (32) · tên máy
    máy được điều khiển → máy điều khiển: 'TDK1' · phiên bản · khoá tạm (32) · khoá định danh lâu dài (32) · muối mật khẩu (16) · tên máy
    bí mật chung = X25519(tạm, tạm) ‖ X25519(tạm của máy điều khiển, định danh của máy được điều khiển)
    → khoá hai chiều riêng (HMAC-SHA256 trên bản ghi bắt tay). Máy điều khiển so mã nhận diện (băm khoá định danh) với
    máy đã tin (lần đầu: người dùng so với mã hiện trên máy kia) – chống giả mạo máy giữa đường.
  Xác thực: máy điều khiển gửi HMAC(PBKDF2(mật khẩu, muối), bản ghi bắt tay) – mật khẩu không đi trên mạng, mỗi phiên khác nhau.
  Sau bắt tay mọi tin: [độ dài 4 byte][ChaCha20-Poly1305(loại 1 byte + nội dung)], nonce = bộ đếm theo chiều,
  độ dài làm dữ liệu kèm (AAD) – sửa / phát lại / đảo thứ tự đều bị phát hiện. }
unit tdk_proto;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, ssockets, sockets;

const
  FIXED_PASS_MIN = 10;        // mật khẩu cố định tối thiểu (mật khẩu một lần luôn 8 ký tự) – máy điều khiển dựa vào đây để biết người dùng gõ mật khẩu cố định
  TDK_PORT = 47590;           // TCP – kết nối điều khiển
  TDK_DISCOVERY_PORT = 47591; // UDP – tìm máy tDesKit trong mạng nội bộ
  TDK_PROTO_VER = 1;
  MAX_FRAME = 8 * 1024 * 1024;
  PASS_ITER = 30000;

  { loại tin sau bắt tay }
  M_AUTH = 1;          // C→H: bằng chứng mật khẩu (32) + cờ (1: chỉ xem)
  M_AUTH_RESULT = 2;   // H→C: JSON {ok, wait, err, retry}
  M_ACCEPT = 3;        // H→C: JSON {name, os, ver, screens[], screen, perms{control, clipboard}}
  M_VIDEO_START = 4;   // H→C: JSON {w, h, fps, enc, screen}
  M_VIDEO = 5;         // H→C: luồng H.264 Annex B
  M_INPUT = 6;         // C→H: sự kiện chuột / phím (nhị phân, xem TInputKind)
  M_CONFIG = 7;        // C→H: JSON {screen, fps, quality, maxw}
  M_CLIP = 8;          // hai chiều: chữ UTF-8
  M_PING = 9;          // C→H: 8 byte thời điểm
  M_PONG = 10;         // H→C: trả lại 8 byte
  M_BYE = 11;          // hai chiều: lý do
  M_PERMS = 12;        // H→C: JSON {control, clipboard} – máy được điều khiển đổi / thu hồi quyền
  M_ERROR = 13;        // H→C: lỗi (VD không quay được màn hình)
  // mở rộng tương thích ngược (máy cũ bỏ qua loại tin lạ) – chỉ dùng khi máy kia báo khả năng trong M_ACCEPT "caps" (tdk_xfer)
  M_FILE_OFFER = 14;   // hai chiều: JSON {id, name, size} – bắt đầu gửi tệp
  M_FILE_DATA = 15;    // hai chiều: [id u32][dữ liệu ≤ 32 KB]
  M_FILE_END = 16;     // hai chiều: JSON {id, cancel?}
  M_FILE_ACK = 17;     // hai chiều: JSON {id, ok, err, path} – bên nhận báo đã lưu
  M_FILE_LIST = 18;    // C→H JSON {path} · H→C JSON {path, parent, items[{n, d, s, t}], err}
  M_FILE_GET = 19;     // C→H JSON {path} – xin lấy tệp; máy được điều khiển gửi lại bằng OFFER / DATA / END
  M_FILE_OP = 20;      // C→H JSON {op: mkdir | ren | del, path, name} · H→C JSON {ok, err, op, path, trash} (khả năng "fops")
  M_AUDIO = 22;        // H→C: trang Ogg / Opus – tiếng đang phát trên máy được điều khiển (khả năng "audio"; máy điều khiển bật bằng M_CONFIG "audio")
  M_VOICE = 23;        // hai chiều: trang Ogg / Opus giọng nói từ micro (đàm thoại – chỉ khi người máy được điều khiển đã bấm Nghe máy)
  M_TALK = 24;         // H→C: on | declined | off – trạng thái đàm thoại (máy điều khiển xin bằng M_CONFIG "talk")
  M_FILE_TREE = 25;    // C→H JSON {path} · H→C JSON {path, files[{r, s, m}], err} – mọi tệp dưới thư mục (đồng bộ, khả năng "sync")
  M_CHAT = 21;         // hai chiều: tin nhắn chữ UTF-8 ≤ 4 KB (khả năng "chat"); người xem trình chiếu không chat

  { sự kiện nhập trong M_INPUT – toạ độ chuẩn hoá 0..65535 trên màn hình đang xem }
  IN_MOVE = 1;         // x u16, y u16
  IN_BUTTON = 2;       // nút u8 (1 trái, 2 phải, 3 giữa), nhấn u8, x u16, y u16
  IN_WHEEL = 3;        // dy i16, dx i16 (120 = một nấc)
  IN_KEY = 4;          // mã phím ảo (kiểu Windows / LCL VK_*) u16, nhấn u8
  IN_TEXT = 5;         // chữ UTF-8 (đã qua bộ gõ của máy điều khiển, VD tiếng Việt)
  IN_RELEASE = 6;      // nhả mọi phím / nút đang giữ
  IN_SAS = 7;          // Ctrl+Alt+Del – chỉ máy chạy chế độ dịch vụ (khả năng "sas" trong M_ACCEPT)

type
  { kênh TCP; sau bắt tay mọi tin mã hóa }
  TSecConn = class
  private
    FSock: TSocketStream;
    FSendKey, FRecvKey: string;
    FSendCtr, FRecvCtr: QWord;
    FLock: TCriticalSection;
    FClosed: Boolean;
    FPeer: string;
    FLastErr: Integer;
    FWaitMs: Integer;   // chờ tối đa khi socket báo "chưa sẵn sàng" (non-blocking) – đọc theo hẹn giờ SO_RCVTIMEO
    FBytesIn, FBytesOut: Int64;
    FMaxIn: LongWord;   // khung nhận lớn nhất (máy được điều khiển: nhỏ cho tới khi xác thực xong)
    function Nonce(Ctr: QWord): string;
  public
    constructor Create(ASock: TSocketStream; const APeer: string);
    destructor Destroy; override;
    function ReadExact(out S: string; N: Integer): Boolean;
    function WriteAll(const S: string): Boolean;
    procedure SetKeys(const ASend, ARecv: string);
    { gửi một tin (an toàn khi nhiều luồng cùng gửi) }
    function Send(T: Byte; const Payload: string): Boolean;
    { gửi nếu không luồng nào đang gửi (không chờ khoá) – dùng khi đang giữ khoá khác (VD báo BYE lúc ngắt phiên từ giao diện) }
    function TrySend(T: Byte; const Payload: string): Boolean;
    { nhận một tin; False = đứt kết nối / hết giờ / dữ liệu bị sửa }
    function Recv(out T: Byte; out Payload: string): Boolean;
    procedure Close;
    property Peer: string read FPeer;
    { mã lỗi socket lần đọc / ghi hỏng cuối (0 = đóng bình thường) – ghi vào nhật ký để dò }
    property LastErr: Integer read FLastErr;
    property WaitMs: Integer read FWaitMs write FWaitMs;
    property MaxFrameIn: LongWord read FMaxIn write FMaxIn;
    property Closed: Boolean read FClosed;
    property BytesIn: Int64 read FBytesIn;
    property BytesOut: Int64 read FBytesOut;
    property Sock: TSocketStream read FSock;
  end;

  { định danh của máy nhận kết nối: khoá X25519 lâu dài + muối mật khẩu (DataDir/host.key, quyền 600) }
  THostIdentity = record
    Sk, Pk, Salt: string;
  end;

  THandshakeInfo = record
    PeerName: string;
    HostPk: string;        // khoá định danh của máy được điều khiển
    Salt: string;
    Transcript: string;    // SHA-256 bản ghi bắt tay – dùng cho bằng chứng mật khẩu
  end;

{ máy điều khiển: bắt tay, đặt khoá cho Conn }
function ClientHandshake(Conn: TSecConn; const MyName: string; out Info: THandshakeInfo; out Err: string): Boolean;
{ TDK_DEBUG=1: in từng bước kết nối ra stderr }
procedure Dbg(const S: string);
{ máy được điều khiển }
function HostHandshake(Conn: TSecConn; const Id: THostIdentity; const MyName: string; out Info: THandshakeInfo;
  out Err: string): Boolean;

{ khoá mật khẩu (PBKDF2) – tốn ~0,1–0,5 giây, tính một lần mỗi mật khẩu }
function PassKey(const Pass, Salt: string): string;
function AuthProof(const PKey, Transcript: string): string;
{ mã nhận diện máy dễ đọc: XXXX-XXXX-XXXX-XXXX (80 bit đầu SHA-256 của khoá định danh, base32) }
function Fingerprint(const Pk: string): string;
{ ID máy 9 chữ số (cho người dùng đọc / gõ) – tính từ khoá định danh, không chứa thông tin phần cứng:
  SHA-256("tdk1 id9" + khoá) → 64 bit đầu mod 10^9. Máy điều khiển gõ ID thì tự kiểm khoá máy kia khớp ID. }
function DeviceId(const Pk: string): string;
{ "123456789" → "123 456 789" }
function FormatId(const Id: string): string;
{ chuỗi người dùng gõ là ID 9 số (bỏ khoảng trắng / gạch) → Id; False nếu không phải }
function ParseDeviceId(const S: string; out Id: string): Boolean;
{ alias để gõ kết nối: 3–32 ký tự a-z, 0-9, '-' (có ít nhất một chữ, không đầu / cuối bằng '-'); chữ thường, '' nếu không hợp lệ }
function NormAlias(const S: string): string;
{ mật khẩu phiên ngẫu nhiên: 8 ký tự chữ thường + số, bỏ ký tự dễ nhầm (0 o 1 l i) – ~40 bit }
function NewSessionPassword: string;

function LoadOrCreateIdentity(out Id: THostIdentity; out Err: string): Boolean;

{ thư mục dữ liệu (host.key) được chép từ máy khác sang (so băm mã máy, chỉ trên máy này – không gửi đi) }
function IdentityMoved: Boolean;
{ tạo khoá định danh mới (ID mới) cho máy này; mật khẩu cố định cũ không dùng được nữa }
function RegenerateIdentity(out Err: string): Boolean;
{ giữ ID cũ: đánh dấu host.key thuộc máy này }
procedure ClaimIdentity;

{ máy đã tin (DataDir/known_hosts.txt: mã xác minh<TAB>tên<TAB>địa chỉ cuối<TAB>ID 9 số) }
function KnownHostName(const Fp: string): string;
function IsKnownHost(const Fp: string): Boolean;
{ khoá chung cho mọi lần đọc-sửa-ghi known_hosts.txt / saved_pass.dat / wake.txt – nhiều phiên (gửi nhiều máy, bảng nhiều máy,
  đồng bộ) ghi cùng lúc thì không mất mục / không ghi dở tệp }
procedure KnownFilesLock;
procedure KnownFilesUnlock;
{ mã xác minh của máy đã tin mang ID 9 số này ('' nếu chưa từng vào) – ID chỉ ~30 bit, máy khác có thể tạo khoá ra trùng ID }
function KnownFpOfId(const DevId: string): string;
procedure RememberHost(const Fp, Name, Addr: string; const DevId: string = '');
procedure ForgetHost(const Fp: string);
{ mật khẩu đã lưu của máy đã tin (DataDir/saved_pass.dat: mã xác minh<TAB>hex(nonce 12 + ChaCha20-Poly1305)). Khoá mã hóa =
  HMAC(SHA-256(khoá riêng host.key + băm mã máy)) – tệp chép sang máy khác không mở được; không bao giờ gửi đi. }
function SavedPassword(const Fp: string): string;
procedure SavePassword(const Fp, Pass: string);
procedure ForgetPassword(const Fp: string);
{ chuỗi người dùng gõ (IP[:cổng] / ID 9 số / tên máy) khớp máy đã tin có mật khẩu đã lưu → mật khẩu; '' nếu không }
function SavedPasswordFor(const Target: string): string;
{ như trên + mã xác minh của máy đã lưu mật khẩu – đặt làm ExpectFp: mật khẩu chỉ gửi cho đúng máy đó, không cho máy khác
  tình cờ / cố ý trả lời cùng địa chỉ, cùng tên hay cùng ID }
function SavedPasswordFor(const Target: string; out Fp: string): string;

{ ghép dữ liệu NHỊ PHÂN theo byte thô. Không dùng "+" cho dữ liệu nhị phân: trên Windows FPC có thể chuyển mã chuỗi giữa
  code page 1252 và UTF-8 khi hai chuỗi mang nhãn code page khác nhau → byte ≥ 0x80 của khoá bị đổi thành 2–3 byte. }
function BCat(const P: array of RawByteString): string;
{ chuỗi byte UTF-8 nhận từ mạng → gắn nhãn UTF-8 (không chuyển mã) trước khi đọc JSON / hiển thị }
function AsUtf8(const S: RawByteString): UTF8String;

{ số nguyên ↔ byte (little-endian) }
function U16(V: Integer): string;
function GetU16(const S: string; P: Integer): Integer;
function I16(V: Integer): string;
function GetI16(const S: string; P: Integer): Integer;

{ TCP: kết nối tới máy kia (tên miền / IP, chờ tối đa TimeoutMs); nil nếu lỗi }
function TcpConnect(const Host: string; Port: Integer; TimeoutMs: Integer; out Err: string): TSocketStream;
{ tách "máy:cổng" (IPv4 / tên miền; [IPv6]:cổng) }
procedure SplitHostPort(const S: string; out Host: string; out Port: Integer);
procedure TuneSocket(H: TSocket; SndBuf: Integer);
function SockSetTimeout(H: TSocket; Ms: Integer): Boolean;
function SockSetSendTimeout(H: TSocket; Ms: Integer): Boolean;
{ đặt socket về chế độ chặn (blocking) – xem TcpConnect }
procedure SockSetBlocking(H: TSocket);
{ ghi tệp bí mật (host.key, saved_pass.dat, remote.json…) an toàn: ghi .tmp (Unix: quyền 600 ngay từ lúc tạo – không có lúc người
  khác đọc được) rồi đổi tên đè lên – mất điện / đầy ổ giữa chừng không làm hỏng tệp cũ (mất host.key = đổi ID máy) }
function SaveFileSecure(const FN, Data: string): Boolean;

implementation

uses
  {$IFDEF UNIX}BaseUnix, {$ENDIF}resolve,
  tdk_crypto, tdk_x25519, tdk_sys, tdk_i18n, tkit_license;

const
  MAGIC = 'TDK1';

function BCat(const P: array of RawByteString): string;
var
  i, n, k: Integer;
begin
  n := 0;
  for i := 0 to High(P) do
    Inc(n, Length(P[i]));
  Result := '';
  SetLength(Result, n);
  k := 1;
  for i := 0 to High(P) do
    if Length(P[i]) > 0 then
    begin
      Move(P[i][1], Result[k], Length(P[i]));
      Inc(k, Length(P[i]));
    end;
end;

function AsUtf8(const S: RawByteString): UTF8String;
begin
  Result := '';
  SetLength(Result, Length(S));
  if S <> '' then
    Move(S[1], Result[1], Length(S));
end;

function U16(V: Integer): string;
begin
  Result := Chr(V and $FF) + Chr((V shr 8) and $FF);
end;

function GetU16(const S: string; P: Integer): Integer;
begin
  if P + 1 > Length(S) then
    Exit(0);
  Result := Ord(S[P]) or (Ord(S[P + 1]) shl 8);
end;

function I16(V: Integer): string;
begin
  Result := U16(Word(SmallInt(V)));
end;

function GetI16(const S: string; P: Integer): Integer;
begin
  Result := SmallInt(Word(GetU16(S, P)));
end;

function U32(V: LongWord): string;
begin
  Result := Chr(V and $FF) + Chr((V shr 8) and $FF) + Chr((V shr 16) and $FF) + Chr((V shr 24) and $FF);
end;

function GetU32(const S: string; P: Integer): LongWord;
begin
  Result := LongWord(Ord(S[P])) or (LongWord(Ord(S[P + 1])) shl 8) or (LongWord(Ord(S[P + 2])) shl 16) or
    (LongWord(Ord(S[P + 3])) shl 24);
end;

{ ---------------- TSecConn ---------------- }

constructor TSecConn.Create(ASock: TSocketStream; const APeer: string);
begin
  FSock := ASock;
  FPeer := APeer;
  FWaitMs := 20000;
  FLock := TCriticalSection.Create;
end;

destructor TSecConn.Destroy;
begin
  Close;
  FreeAndNil(FSock);
  FLock.Free;
  inherited Destroy;
end;

procedure TSecConn.Close;
begin
  if FClosed then
    Exit;
  FClosed := True;
  if FSock <> nil then
    fpshutdown(FSock.Handle, 2);   // gỡ luồng đang chờ đọc / ghi
end;

function TSecConn.Nonce(Ctr: QWord): string;
var
  i: Integer;
begin
  SetLength(Result, 12);
  for i := 1 to 4 do
    Result[i] := #0;
  for i := 0 to 7 do
    Result[5 + i] := Chr((Ctr shr (8 * i)) and $FF);
end;

{ socket báo "chưa có dữ liệu / chưa gửi được" (non-blocking) – chờ rồi thử lại, không coi là đứt }
function WouldBlock(E: Integer): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := E = 10035;   // WSAEWOULDBLOCK
  {$ELSE}
  Result := (E = 11) or (E = 35);   // EAGAIN (Linux) / EWOULDBLOCK (BSD, macOS)
  {$ENDIF}
end;

function TSecConn.ReadExact(out S: string; N: Integer): Boolean;
var
  got, r, e: Integer;
  t0: QWord;
begin
  S := '';
  Result := False;
  if FClosed or (N < 0) then
    Exit;
  SetLength(S, N);
  got := 0;
  t0 := GetTickCount64;
  while got < N do
  begin
    e := 0;
    try
      r := FSock.Read(S[got + 1], N - got);
      if r < 0 then
        e := SocketError;
    except
      r := -1;
      e := -1;
    end;
    if (r < 0) and WouldBlock(e) and not FClosed and (GetTickCount64 - t0 < QWord(FWaitMs)) then
    begin
      Sleep(2);
      Continue;
    end;
    if r <= 0 then
    begin
      FLastErr := e;
      S := '';
      Exit;
    end;
    Inc(got, r);
  end;
  Inc(FBytesIn, N);
  Result := True;
end;

function TSecConn.WriteAll(const S: string): Boolean;
var
  sent, r, e: Integer;
  t0: QWord;
begin
  Result := False;
  if FClosed then
    Exit;
  sent := 0;
  t0 := GetTickCount64;
  while sent < Length(S) do
  begin
    e := 0;
    try
      r := FSock.Write(S[sent + 1], Length(S) - sent);
      if r < 0 then
        e := SocketError;
    except
      r := -1;
      e := -1;
    end;
    if (r < 0) and WouldBlock(e) and not FClosed and (GetTickCount64 - t0 < 20000) then
    begin
      Sleep(2);
      Continue;
    end;
    if r <= 0 then
    begin
      FLastErr := e;
      Exit;
    end;
    Inc(sent, r);
  end;
  Inc(FBytesOut, Length(S));
  Result := True;
end;

procedure TSecConn.SetKeys(const ASend, ARecv: string);
begin
  FSendKey := ASend;
  FRecvKey := ARecv;
  FSendCtr := 0;
  FRecvCtr := 0;
end;

function TSecConn.Send(T: Byte; const Payload: string): Boolean;
var
  hdr, sealed: string;
begin
  Result := False;
  if FClosed or (FSendKey = '') then
    Exit;
  FLock.Enter;
  try
    hdr := U32(Length(Payload) + 1 + 16);
    sealed := AeadSeal(FSendKey, Nonce(FSendCtr), BCat([Chr(T), Payload]), hdr);
    Inc(FSendCtr);
    Result := WriteAll(BCat([hdr, sealed]));
  finally
    FLock.Leave;
  end;
  if not Result then
    Close;
end;

function TSecConn.TrySend(T: Byte; const Payload: string): Boolean;
var
  hdr, sealed: string;
begin
  Result := False;
  if FClosed or (FSendKey = '') or not FLock.TryEnter then
    Exit;
  try
    // chỉ dùng cho tin chào ngay trước khi đóng (Kick / Disconnect, thường từ giao diện): hạn gửi ngắn – bộ đệm đầy thì bỏ,
    // không để giao diện (đang giữ khoá máy chủ) chờ mạng
    if FSock <> nil then
      SockSetSendTimeout(FSock.Handle, 300);
    hdr := U32(Length(Payload) + 1 + 16);
    sealed := AeadSeal(FSendKey, Nonce(FSendCtr), BCat([Chr(T), Payload]), hdr);
    Inc(FSendCtr);
    Result := WriteAll(BCat([hdr, sealed]));
  finally
    FLock.Leave;
  end;
end;

function TSecConn.Recv(out T: Byte; out Payload: string): Boolean;
var
  hdr, body, plain: string;
  n: LongWord;
begin
  Result := False;
  T := 0;
  Payload := '';
  if FRecvKey = '' then
    Exit;
  if not ReadExact(hdr, 4) then
    Exit;
  n := GetU32(hdr, 1);
  if (n < 17) or (n > MAX_FRAME) or ((FMaxIn > 0) and (n > FMaxIn)) then
  begin
    Close;
    Exit;
  end;
  if not ReadExact(body, n) then
    Exit;
  if not AeadOpen(FRecvKey, Nonce(FRecvCtr), body, hdr, plain) then
  begin
    Close;   // dữ liệu bị sửa / sai khoá → cắt ngay
    Exit;
  end;
  Inc(FRecvCtr);
  T := Ord(plain[1]);
  Payload := Copy(plain, 2, MaxInt);
  Result := True;
end;

{ ---------------- bắt tay ---------------- }

function CleanName(const S: string): string;
begin
  Result := Trim(S);
  if Length(Result) > 64 then
    Result := Copy(Result, 1, 64);
end;

function DeriveKeys(const Ee, Es, Th: string; IsClient: Boolean; out SendK, RecvK: string): Boolean;
var
  k, c2h, h2c: string;
begin
  Result := (Ee <> '') and (Es <> '');
  if not Result then
    Exit;
  k := HmacSha256(BCat([Ee, Es]), BCat(['tdk1 keys', Th]));
  c2h := HmacSha256(k, 'c2h');
  h2c := HmacSha256(k, 'h2c');
  if IsClient then
  begin
    SendK := c2h;
    RecvK := h2c;
  end
  else
  begin
    SendK := h2c;
    RecvK := c2h;
  end;
end;

procedure Dbg(const S: string);
begin
  if GetEnvironmentVariable('TDK_DEBUG') = '1' then
  try
    WriteLn(StdErr, FormatDateTime('hh:nn:ss.zzz', Now), ' [tdk] ', S);   {noi18n}
    Flush(StdErr);
  except
  end;
end;

function ClientHandshake(Conn: TSecConn; const MyName: string; out Info: THandshakeInfo; out Err: string): Boolean;
var
  esk, epk, hello, r, he, nm, ee, es, sk, rk: string;
  n: Integer;
begin
  Result := False;
  Err := '';
  Info := Default(THandshakeInfo);
  Dbg('client: keygen');   {noi18n}
  esk := RandomBytes(32);
  epk := X25519Public(esk);
  nm := CleanName(MyName);
  hello := BCat([MAGIC, Chr(TDK_PROTO_VER), epk, Chr(Length(nm)), nm]);
  Dbg(Format('client: cp default=%d epk=%d nm=%d hello=%d', [DefaultSystemCodePage, StringCodePage(epk), StringCodePage(nm),
    StringCodePage(hello)]));   {noi18n}
  Dbg('client: send hello ' + IntToStr(Length(hello)) + ' B, handle ' + IntToStr(Conn.Sock.Handle));   {noi18n}
  if not Conn.WriteAll(hello) then
  begin
    Dbg('client: send failed ' + IntToStr(Conn.LastErr));   {noi18n}
    Err := 'send';   {noi18n}
    Exit;
  end;
  Dbg('client: hello sent, wait reply');   {noi18n}
  // 'TDK1' ver he(32) hs(32) salt(16) len name
  if not Conn.ReadExact(r, 4 + 1 + 32 + 32 + 16 + 1) then
  begin
    Dbg('client: no reply ' + IntToStr(Conn.LastErr));   {noi18n}
    Err := 'no-reply';   {noi18n}
    Exit;
  end;
  if Copy(r, 1, 4) <> MAGIC then
  begin
    Err := 'not-tdeskit';   {noi18n}
    Exit;
  end;
  if Ord(r[5]) <> TDK_PROTO_VER then
  begin
    Err := 'version';   {noi18n}
    Exit;
  end;
  he := Copy(r, 6, 32);
  Info.HostPk := Copy(r, 38, 32);
  Info.Salt := Copy(r, 70, 16);
  n := Ord(r[86]);
  nm := '';
  if (n > 0) and not Conn.ReadExact(nm, n) then
  begin
    Err := 'no-reply';   {noi18n}
    Exit;
  end;
  Info.PeerName := nm;
  r := BCat([r, nm]);
  Info.Transcript := Sha256Raw(BCat([hello, r]));
  ee := X25519Shared(esk, he);
  es := X25519Shared(esk, Info.HostPk);
  if not DeriveKeys(ee, es, Info.Transcript, True, sk, rk) then
  begin
    Err := 'bad-key';   {noi18n}
    Exit;
  end;
  Conn.SetKeys(sk, rk);
  Result := True;
end;

function HostHandshake(Conn: TSecConn; const Id: THostIdentity; const MyName: string; out Info: THandshakeInfo;
  out Err: string): Boolean;
var
  r, ce, nm, esk, epk, reply, ee, es, sk, rk: string;
  n: Integer;
begin
  Result := False;
  Err := '';
  Info := Default(THandshakeInfo);
  Dbg('host: wait hello, handle ' + IntToStr(Conn.Sock.Handle));   {noi18n}
  if not Conn.ReadExact(r, 4 + 1 + 32 + 1) then
  begin
    Dbg('host: no hello ' + IntToStr(Conn.LastErr));   {noi18n}
    Err := 'no-hello';   {noi18n}
    Exit;
  end;
  if (Copy(r, 1, 4) <> MAGIC) or (Ord(r[5]) <> TDK_PROTO_VER) then
  begin
    Err := 'not-tdeskit';   {noi18n}
    Exit;
  end;
  ce := Copy(r, 6, 32);
  n := Ord(r[38]);
  nm := '';
  if (n > 0) and not Conn.ReadExact(nm, n) then
  begin
    Err := 'no-hello';   {noi18n}
    Exit;
  end;
  Info.PeerName := nm;
  r := BCat([r, nm]);
  esk := RandomBytes(32);
  epk := X25519Public(esk);
  nm := CleanName(MyName);
  reply := BCat([MAGIC, Chr(TDK_PROTO_VER), epk, Id.Pk, Id.Salt, Chr(Length(nm)), nm]);
  if not Conn.WriteAll(reply) then
  begin
    Err := 'send';   {noi18n}
    Exit;
  end;
  Info.HostPk := Id.Pk;
  Info.Salt := Id.Salt;
  Info.Transcript := Sha256Raw(BCat([r, reply]));
  ee := X25519Shared(esk, ce);
  es := X25519Shared(Id.Sk, ce);
  if not DeriveKeys(ee, es, Info.Transcript, False, sk, rk) then
  begin
    Err := 'bad-key';   {noi18n}
    Exit;
  end;
  Conn.SetKeys(sk, rk);
  Result := True;
end;

function PassKey(const Pass, Salt: string): string;
begin
  Result := Pbkdf2Sha256(BCat([Pass]), BCat(['tdk1 pass', Salt]), PASS_ITER, 32);
end;

function AuthProof(const PKey, Transcript: string): string;
begin
  Result := HmacSha256(PKey, BCat(['tdk1 auth', Transcript]));
end;

const
  B32 = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';   // 32 ký tự, bỏ I O 0 1

function Fingerprint(const Pk: string): string;
var
  h: string;
  bits, nb, i, k: Integer;
  acc: QWord;
begin
  h := Sha256Raw(BCat(['tdk1 id', Pk]));
  Result := '';
  acc := 0;
  nb := 0;
  k := 0;
  for i := 1 to 10 do
  begin
    acc := (acc shl 8) or Ord(h[i]);
    Inc(nb, 8);
    while nb >= 5 do
    begin
      bits := (acc shr (nb - 5)) and 31;
      Dec(nb, 5);
      Result := Result + B32[bits + 1];
      Inc(k);
      if (k mod 4 = 0) and (k < 16) then
        Result := Result + '-';
    end;
  end;
end;

function NewSessionPassword: string;
const
  A = 'abcdefghjkmnpqrstuvwxyz23456789';
var
  r: string;
  i: Integer;
begin
  r := RandomBytes(8);
  Result := '';
  for i := 1 to 8 do
    Result := Result + A[(Ord(r[i]) mod Length(A)) + 1];
end;

function DeviceId(const Pk: string): string;
var
  h: string;
  v: QWord;
  i: Integer;
begin
  h := Sha256Raw(BCat(['tdk1 id9', Pk]));
  v := 0;
  for i := 1 to 8 do
    v := (v shl 8) or Ord(h[i]);
  Result := Format('%.9d', [v mod 1000000000]);
end;

function FormatId(const Id: string): string;
begin
  if Length(Id) = 9 then
    Result := Copy(Id, 1, 3) + ' ' + Copy(Id, 4, 3) + ' ' + Copy(Id, 7, 3)
  else
    Result := Id;
end;

function ParseDeviceId(const S: string; out Id: string): Boolean;
var
  i: Integer;
begin
  Id := '';
  for i := 1 to Length(S) do
    case S[i] of
      '0'..'9': Id := Id + S[i];
      ' ', '-', #9: ;
    else
      begin
        Id := '';
        Exit(False);
      end;
    end;
  Result := Length(Id) = 9;
  if not Result then
    Id := '';
end;

function NormAlias(const S: string): string;
var
  i: Integer;
  letter: Boolean;
begin
  Result := LowerCase(Trim(S));
  if (Length(Result) < 3) or (Length(Result) > 32) or (Result[1] = '-') or (Result[Length(Result)] = '-') then
    Exit('');
  letter := False;
  for i := 1 to Length(Result) do
  begin
    if not (Result[i] in ['a'..'z', '0'..'9', '-']) then
      Exit('');
    if Result[i] in ['a'..'z'] then
      letter := True;
  end;
  if not letter then
    Result := '';   // toàn chữ số dễ nhầm với ID máy
end;

function IdFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'host.key';
end;

{ băm mã máy – chỉ so trên máy này }
function MachineTag: string;
begin
  Result := Sha256Raw(BCat(['tdk1 machine', LowerCase(KitRawMachineId)]));
end;

function ReadIdFile: string;
var
  fs: TFileStream;
begin
  Result := '';
  if not FileExists(IdFile) then
    Exit;
  try
    fs := TFileStream.Create(IdFile, fmOpenRead or fmShareDenyNone);
    try
      SetLength(Result, fs.Size);
      if fs.Size > 0 then
        fs.ReadBuffer(Result[1], fs.Size);
    finally
      fs.Free;
    end;
  except
    Result := '';
  end;
end;

var
  GKnownLock: TCriticalSection;

procedure KnownFilesLock;
begin
  GKnownLock.Enter;
end;

procedure KnownFilesUnlock;
begin
  GKnownLock.Leave;
end;

function SaveFileSecure(const FN, Data: string): Boolean;
var
  h: THandle;
  tmp: string;
  n: LongInt;
begin
  Result := False;
  // tệp tạm riêng mỗi lần ghi (hai luồng cùng ghi một tệp không dùng chung ".tmp" rồi đổi tên một tệp đang viết dở)
  tmp := FN + '.' + LowerCase(BinToHexStr(RandomBytes(4))) + '.tmp';   {noi18n}
  ForceDirectories(ExtractFileDir(FN));
  SysUtils.DeleteFile(tmp);   // .tmp cũ còn sót có thể mang quyền rộng hơn – tạo mới
  {$IFDEF UNIX}
  h := FileCreate(tmp, fmShareExclusive, &600);
  {$ELSE}
  h := FileCreate(tmp);
  {$ENDIF}
  if h = THandle(-1) then
    Exit;
  try
    n := 0;
    if Data <> '' then
      n := FileWrite(h, Data[1], Length(Data));
  finally
    FileClose(h);
  end;
  if n <> Length(Data) then
  begin
    SysUtils.DeleteFile(tmp);
    Exit;
  end;
  // Unix: rename đè nguyên tử; Windows: RenameFile không đè → xoá bản cũ rồi đổi tên (bản mới đã nằm đủ trong .tmp)
  Result := RenameFile(tmp, FN);
  if not Result and FileExists(FN) and SysUtils.DeleteFile(FN) then
    Result := RenameFile(tmp, FN);
  if not Result then
    SysUtils.DeleteFile(tmp);
end;

function WriteIdFile(const Raw: string; out Err: string): Boolean;
begin
  Err := '';
  try
    Result := SaveFileSecure(IdFile, Raw);
    if not Result then
      Err := Format(_('Không ghi được tệp %s.'), [IdFile]);
  except
    on E: Exception do
    begin
      Err := E.Message;
      Result := False;
    end;
  end;
end;

{ host.key: khoá bí mật (32) + muối mật khẩu (16) + băm mã máy (32) }
function LoadOrCreateIdentity(out Id: THostIdentity; out Err: string): Boolean;
var
  raw: string;
begin
  Result := False;
  Err := '';
  Id := Default(THostIdentity);
  raw := ReadIdFile;
  if Length(raw) = 48 then
  begin
    raw := raw + MachineTag;   // tệp kiểu cũ (chưa có băm mã máy) – ghi thêm
    WriteIdFile(raw, Err);
  end;
  if Length(raw) <> 80 then
  begin
    raw := RandomBytes(32) + RandomBytes(16) + MachineTag;
    if not WriteIdFile(raw, Err) then
      Exit;
  end;
  Id.Sk := Copy(raw, 1, 32);
  Id.Salt := Copy(raw, 33, 16);
  Id.Pk := X25519Public(Id.Sk);
  Result := True;
end;

function IdentityMoved: Boolean;
var
  raw: string;
begin
  raw := ReadIdFile;
  Result := (Length(raw) = 80) and not SameBytes(Copy(raw, 49, 32), MachineTag);
end;

procedure ClaimIdentity;
var
  raw, e: string;
begin
  raw := ReadIdFile;
  if Length(raw) >= 48 then
    WriteIdFile(Copy(raw, 1, 48) + MachineTag, e);
end;

function RegenerateIdentity(out Err: string): Boolean;
begin
  Result := WriteIdFile(RandomBytes(32) + RandomBytes(16) + MachineTag, Err);
end;

{ ---------------- máy đã tin ---------------- }

function KnownFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'known_hosts.txt';
end;

function LoadKnown: TStringList;
begin
  Result := TStringList.Create;
  if FileExists(KnownFile) then
  try
    Result.LoadFromFile(KnownFile);
  except
    Result.Clear;
  end;
end;

function KnownIndex(L: TStringList; const Fp: string): Integer;
var
  i: Integer;
begin
  for i := 0 to L.Count - 1 do
    if Copy(L[i], 1, Length(Fp) + 1) = Fp + #9 then
      Exit(i);
  Result := -1;
end;

function KnownHostName(const Fp: string): string;
var
  L: TStringList;
  i: Integer;
  p: TStringArray;
begin
  Result := '';
  L := LoadKnown;
  try
    i := KnownIndex(L, Fp);
    if i >= 0 then
    begin
      p := L[i].Split([#9]);
      if Length(p) > 1 then
        Result := p[1];
    end;
  finally
    L.Free;
  end;
end;

function IsKnownHost(const Fp: string): Boolean;
var
  L: TStringList;
begin
  L := LoadKnown;
  try
    Result := KnownIndex(L, Fp) >= 0;
  finally
    L.Free;
  end;
end;

function KnownFpOfId(const DevId: string): string;
var
  L: TStringList;
  i: Integer;
  p: TStringArray;
begin
  Result := '';
  if DevId = '' then
    Exit;
  L := LoadKnown;
  try
    for i := 0 to L.Count - 1 do
    begin
      p := L[i].Split([#9]);
      if (Length(p) > 3) and (p[3] = DevId) then
        Exit(p[0]);
    end;
  finally
    L.Free;
  end;
end;

procedure RememberHost(const Fp, Name, Addr: string; const DevId: string);
var
  L: TStringList;
  i: Integer;
  ln: string;
begin
  KnownFilesLock;
  try
    L := LoadKnown;
    try
      ln := Fp + #9 + StringReplace(Name, #9, ' ', [rfReplaceAll]) + #9 + Addr + #9 + DevId;
      i := KnownIndex(L, Fp);
      if i >= 0 then
        L[i] := ln
      else
        L.Add(ln);
      try
        SaveFileSecure(KnownFile, L.Text);
      except
      end;
    finally
      L.Free;
    end;
  finally
    KnownFilesUnlock;
  end;
end;

procedure ForgetHost(const Fp: string);
var
  L: TStringList;
  i: Integer;
begin
  KnownFilesLock;
  try
    ForgetPassword(Fp);
    L := LoadKnown;
    try
      i := KnownIndex(L, Fp);
      if i >= 0 then
      begin
        L.Delete(i);
        try
          SaveFileSecure(KnownFile, L.Text);
        except
        end;
      end;
    finally
      L.Free;
    end;
  finally
    KnownFilesUnlock;
  end;
end;

{ ---------------- mật khẩu đã lưu ---------------- }

function PassFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'saved_pass.dat';
end;

function PassStoreKey: string;
var
  raw, err: string;
  id: THostIdentity;
begin
  raw := ReadIdFile;
  if Length(raw) < 32 then
  begin
    LoadOrCreateIdentity(id, err);
    raw := ReadIdFile;
  end;
  if Length(raw) < 32 then
    Exit('');
  Result := HmacSha256(Sha256Raw(BCat([Copy(raw, 1, 32), MachineTag])), 'tdk1 saved-pass');   {noi18n}
end;

function LoadPassList: TStringList;
begin
  Result := TStringList.Create;
  if FileExists(PassFile) then
  try
    Result.LoadFromFile(PassFile);
  except
    Result.Clear;
  end;
end;

procedure StorePassList(L: TStringList);
begin
  try
    SaveFileSecure(PassFile, L.Text);
  except
  end;
end;

function SavedPassword(const Fp: string): string;
var
  L: TStringList;
  i: Integer;
  k, b: string;
begin
  Result := '';
  if Fp = '' then
    Exit;
  L := LoadPassList;
  try
    i := KnownIndex(L, Fp);
    if i < 0 then
      Exit;
    k := PassStoreKey;
    b := HexToBin(Copy(L[i], Length(Fp) + 2, MaxInt));
    if (k = '') or (Length(b) < 12 + 16) then
      Exit;
    if not AeadOpen(k, Copy(b, 1, 12), Copy(b, 13, MaxInt), Fp, Result) then
      Result := '';
  finally
    L.Free;
  end;
end;

procedure SavePassword(const Fp, Pass: string);
var
  L: TStringList;
  i: Integer;
  k, n, ln: string;
begin
  KnownFilesLock;
  try
    if (Fp = '') or (Pass = '') then
      Exit;
    k := PassStoreKey;
    if k = '' then
      Exit;
    n := RandomBytes(12);
    ln := Fp + #9 + BinToHexStr(BCat([n, AeadSeal(k, n, Pass, Fp)]));
    L := LoadPassList;
    try
      i := KnownIndex(L, Fp);
      if i >= 0 then
        L[i] := ln
      else
        L.Add(ln);
      StorePassList(L);
    finally
      L.Free;
    end;
  finally
    KnownFilesUnlock;
  end;
end;

procedure ForgetPassword(const Fp: string);
var
  L: TStringList;
  i: Integer;
begin
  KnownFilesLock;
  try
    L := LoadPassList;
    try
      i := KnownIndex(L, Fp);
      if i >= 0 then
      begin
        L.Delete(i);
        StorePassList(L);
      end;
    finally
      L.Free;
    end;
  finally
    KnownFilesUnlock;
  end;
end;

function SavedPasswordFor(const Target: string): string;
var
  fp: string;
begin
  Result := SavedPasswordFor(Target, fp);
end;

function SavedPasswordFor(const Target: string; out Fp: string): string;
var
  L: TStringList;
  i: Integer;
  p: TStringArray;
  t, id, a: string;
begin
  Result := '';
  Fp := '';
  t := LowerCase(Trim(Target));
  if t = '' then
    Exit;
  if not ParseDeviceId(t, id) then
    id := '';
  L := LoadKnown;
  try
    for i := 0 to L.Count - 1 do
    begin
      p := L[i].Split([#9]);
      if Length(p) < 3 then
        Continue;
      a := LowerCase(p[2]);
      if ((id <> '') and (Length(p) > 3) and (p[3] = id)) or (a = t) or (a = t + ':' + IntToStr(TDK_PORT)) or
        SameText(p[1], t) then
      begin
        Result := SavedPassword(p[0]);
        if Result <> '' then
        begin
          Fp := p[0];
          Exit;
        end;
      end;
    end;
  finally
    L.Free;
  end;
end;

{ ---------------- socket ---------------- }

procedure TuneSocket(H: TSocket; SndBuf: Integer);
var
  one: LongInt;
begin
  one := 1;
  fpsetsockopt(H, 6 {IPPROTO_TCP}, 1 {TCP_NODELAY}, @one, SizeOf(one));
  if SndBuf > 0 then
    fpsetsockopt(H, SOL_SOCKET, SO_SNDBUF, @SndBuf, SizeOf(SndBuf));
end;

function SockSetTimeout(H: TSocket; Ms: Integer): Boolean;
{$IFDEF WINDOWS}
var
  v: LongWord;
begin
  v := Ms;
  Result := fpsetsockopt(H, SOL_SOCKET, SO_RCVTIMEO, @v, SizeOf(v)) = 0;
  SockSetSendTimeout(H, 20000);   // WriteAll bỏ cuộc sau 20 giây – socket chặn cần hạn gửi thì mới tới được chỗ kiểm
end;
{$ELSE}
var
  tv: TTimeVal;
begin
  tv.tv_sec := Ms div 1000;
  tv.tv_usec := (Ms mod 1000) * 1000;
  Result := fpsetsockopt(H, SOL_SOCKET, SO_RCVTIMEO, @tv, SizeOf(tv)) = 0;
  SockSetSendTimeout(H, 20000);
end;
{$ENDIF}

function SockSetSendTimeout(H: TSocket; Ms: Integer): Boolean;
{$IFDEF WINDOWS}
var
  v: LongWord;
begin
  v := Ms;
  Result := fpsetsockopt(H, SOL_SOCKET, SO_SNDTIMEO, @v, SizeOf(v)) = 0;
end;
{$ELSE}
var
  tv: TTimeVal;
begin
  tv.tv_sec := Ms div 1000;
  tv.tv_usec := (Ms mod 1000) * 1000;
  Result := fpsetsockopt(H, SOL_SOCKET, SO_SNDTIMEO, @tv, SizeOf(tv)) = 0;
end;
{$ENDIF}

procedure SplitHostPort(const S: string; out Host: string; out Port: Integer);
var
  t: string;
  p: Integer;
begin
  t := Trim(S);
  Port := TDK_PORT;
  if (t <> '') and (t[1] = '[') then
  begin
    p := Pos(']', t);
    Host := Copy(t, 2, p - 2);
    if (p > 0) and (Copy(t, p + 1, 1) = ':') then
      Port := StrToIntDef(Copy(t, p + 2, 10), TDK_PORT);
    Exit;
  end;
  p := Pos(':', t);
  if (p > 0) and (Pos(':', Copy(t, p + 1, MaxInt)) = 0) then
  begin
    Host := Copy(t, 1, p - 1);
    Port := StrToIntDef(Copy(t, p + 1, 10), TDK_PORT);
  end
  else
    Host := t;
end;

{$IFDEF WINDOWS}
function ioctlsocket_(s: TSocket; cmd: LongInt; argp: PLongWord): LongInt; stdcall; external 'ws2_32.dll' name 'ioctlsocket';
{$ENDIF}

procedure SockSetBlocking(H: TSocket);
{$IFDEF WINDOWS}
var
  v: LongWord;
begin
  v := 0;
  ioctlsocket_(H, LongInt($8004667E) {FIONBIO}, @v);
end;
{$ELSE}
var
  fl: cint;
begin
  fl := FpFcntl(H, F_GETFL, 0);
  if (fl >= 0) and ((fl and O_NONBLOCK) <> 0) then
    FpFcntl(H, F_SETFL, fl and not O_NONBLOCK);
end;
{$ENDIF}

{$IFDEF WINDOWS}
type
  TWsaSet = record
    Count: LongWord;
    Sock: array[0..63] of PtrUInt;
  end;
  TWsaTime = record
    Sec, USec: LongInt;
  end;

function wsaSelect(n: LongInt; r, w, e: Pointer; const T: TWsaTime): LongInt; stdcall; external 'ws2_32.dll' name 'select';
{$ENDIF}

{ chờ kết nối đang mở (non-blocking) xong: True = đã nối }
function WaitConnected(H: TSocket; Ms: Integer): Boolean;
{$IFDEF WINDOWS}
var
  w, e: TWsaSet;
  tv: TWsaTime;
begin
  w := Default(TWsaSet);
  w.Count := 1;
  w.Sock[0] := PtrUInt(H);
  e := w;
  tv.Sec := Ms div 1000;
  tv.USec := (Ms mod 1000) * 1000;
  // nối xong: nằm trong w; bị từ chối: nằm trong e
  Result := (wsaSelect(0, nil, @w, @e, tv) > 0) and (w.Count > 0);
end;
{$ELSE}
var
  f: tpollfd;
  e: LongInt;
  len: TSockLen;
begin
  f.fd := H;
  f.events := POLLOUT;
  f.revents := 0;
  Result := False;
  if fpPoll(@f, 1, Ms) <= 0 then
    Exit;
  e := -1;
  len := SizeOf(e);
  Result := (fpgetsockopt(H, SOL_SOCKET, SO_ERROR, @e, @len) = 0) and (e = 0);
end;
{$ENDIF}

{ tự nối có hẹn giờ: máy không trả lời thì bỏ sau TimeoutMs (kiểu chờ thường mất ~20 giây trên Windows, vài phút trên Linux).
  Không dùng nhánh hẹn giờ của ssockets: FPC 3.2.2 trên Windows để socket lại ở chế độ non-blocking. }
function TcpConnect(const Host: string; Port: Integer; TimeoutMs: Integer; out Err: string): TSocketStream;
var
  h: TSocket;
  a: Sockets.TInetSockAddr;
  ip: Sockets.in_addr;
  r: THostResolver;
  {$IFDEF WINDOWS}v: LongWord;{$ENDIF}
begin
  Result := nil;
  Err := '';
  ip := StrToNetAddr(Host);
  if ip.s_addr = 0 then
  begin
    r := THostResolver.Create(nil);
    try
      if r.NameLookup(Host) then
        ip := HostToNet(r.HostAddress);
    finally
      r.Free;
    end;
  end;
  if ip.s_addr = 0 then
  begin
    Err := Format(_('Không tìm thấy máy "%s".'), [Host]);
    Exit;
  end;
  FillChar(a, SizeOf(a), 0);
  a.sin_family := AF_INET;
  a.sin_port := htons(Port);
  a.sin_addr := ip;
  h := fpSocket(AF_INET, SOCK_STREAM, 0);
  if h = TSocket(-1) then
  begin
    Err := 'socket';   {noi18n}
    Exit;
  end;
  {$IFDEF WINDOWS}
  v := 1;
  ioctlsocket_(h, LongInt($8004667E) {FIONBIO}, @v);
  {$ELSE}
  FpFcntl(h, F_SETFL, FpFcntl(h, F_GETFL, 0) or O_NONBLOCK);
  {$ENDIF}
  if (fpConnect(h, @a, SizeOf(a)) <> 0) and not WaitConnected(h, TimeoutMs) then
  begin
    CloseSocket(h);
    Err := Format(_('Không nối được tới %s:%d.'), [Host, Port]);
    Exit;
  end;
  SockSetBlocking(h);
  TuneSocket(h, 0);
  Result := TSocketStream.Create(h);
end;

initialization
  GKnownLock := TCriticalSection.Create;

finalization
  GKnownLock.Free;

end.

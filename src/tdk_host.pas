{ tDesKit – máy được điều khiển (Host) của Remote Desktop. Không phụ thuộc LCL (giao diện và tDesKit-cli --host dùng chung).
  - Nghe TCP (mặc định 47590) – chỉ khi chủ máy bật "Cho phép điều khiển máy này"; trả lời tìm máy trong LAN (UDP 47591).
  - Mỗi kết nối một luồng: bắt tay mã hóa (tdk_proto) → kiểm mật khẩu (sai 5 lần → khoá địa chỉ đó 60 giây, tăng dần) →
    hỏi chủ máy Chấp nhận / Từ chối (mật khẩu một lần) hoặc vào thẳng (mật khẩu cố định + đã bật truy cập không người trực) →
    gửi hình (ffmpeg quay màn hình → H.264 độ trễ thấp) và nhận chuột / phím nếu đã cấp quyền điều khiển.
  - Quyền kiểm tra ở máy này với từng tin (không tin máy kia); thu hồi được bất cứ lúc nào; mất kết nối → nhả mọi phím.
  - Giao diện hỏi trạng thái theo bộ đếm giờ (Sessions, PendingId, PopLog, PopClip) – luồng nền không gọi ngược vào giao diện. }
unit tdk_host;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, Process, sockets, ssockets, tdk_proto, tdk_capture, tdk_capproc, tdk_xfer, tdk_relay, tdk_audio, tdk_wol;

type
  THostOpts = record
    Name: string;               // tên hiển thị (VD "Mac mini phòng IT")
    Alias: string;              // alias để gõ kết nối trong LAN (NormAlias), '' = không có
    Port: Integer;
    AllowControl: Boolean;      // mặc định cho phiên mới
    AllowClipboard: Boolean;
    Unattended: Boolean;        // mật khẩu cố định vào thẳng không cần bấm Chấp nhận
    AutoAccept: Boolean;        // (dòng lệnh) mật khẩu đúng là vào – chủ máy đã tự chạy --host
    Fps: Integer;
    Quality: Integer;           // 0 nhanh · 1 cân bằng · 2 nét
    Listen: Boolean;            // bật nhận kết nối khi mở app
    RememberPass: Boolean;      // (máy điều khiển) lưu mã hóa mật khẩu cố định của máy kia sau khi vào được
    Relay: Boolean;             // cho phép kết nối qua Internet bằng ID (máy chủ chuyển tiếp – tdk_relay), mặc định tắt
    AllowAudio: Boolean;        // cho máy điều khiển nghe tiếng đang phát trên máy này (mặc định bật; máy điều khiển tự tắt được)
    TalkAuto: Boolean;          // (dòng lệnh --talk-accept) tự nhận đàm thoại – chủ máy đã chủ động chạy; giao diện luôn hỏi
    HwEnc: Boolean;             // mã hóa hình bằng card đồ hoạ khi có (NVENC / Quick Sync / AMF), mặc định tắt – không được thì x264
  end;

  TSessState = (ssHandshake, ssWaiting, ssActive, ssClosed);

  TSessionInfo = record
    Id: Integer;
    Addr, Name: string;
    State: TSessState;
    Started: TDateTime;
    Control, Clipboard, ViewOnly: Boolean;
    Kbps: Integer;
    Screen: Integer;
    Viewer: Boolean;          // người xem trình chiếu (chỉ xem, mã tham gia)
  end;
  TSessionInfos = array of TSessionInfo;

  { đàm thoại: 0 không · 1 máy kia đang gọi, chờ người dùng máy này · 2 đang nói chuyện }
  TTalkInfo = record
    SessId, State: Integer;
    Peer: string;
  end;
  TTalkInfos = array of TTalkInfo;

  { tin nhắn trong phiên (chat) – Mine = chủ máy này gõ }
  TChatMsg = record
    SessId: Integer;
    Who, Text: string;
    Mine: Boolean;
    At: TDateTime;
  end;

  { một dòng lịch sử kết nối (DataDir/history.csv) }
  THistRec = record
    Start, Stop: TDateTime;
    Name, Addr, Result: string;
  end;
  THistRecs = array of THistRec;

  THostServer = class;

  { luồng ffmpeg quay màn hình → H.264 → gửi qua Conn }
  TVideoPump = class(TThread)
  private
    FConn: TSecConn;
    FRect: TCapRect;
    FFps, FQuality, FMaxW, FScreen: Integer;
    FProc: TCapProc;
    FProcLock: TCriticalSection;   // StopPump (luồng phiên) ↔ luồng bơm cùng đụng FProc; cũng giữ FPendClip
    FPendClip: string;
    FHasClip: Boolean;
    FStopFlag: Boolean;
    FErr, FLastMsg, FDesk: string;
    FDeskSwitch: Boolean;
    FAllowHw: Boolean;
    procedure SetProc(P: TCapProc);
    procedure FreeProc;
    function Launch(out OW, OH: Integer; out Enc: string): Boolean;
    procedure ReadErr;
    function Stream: Boolean;
    procedure Report(const Msg: string);
    procedure Nap(Ms: Integer);
  protected
    procedure Execute; override;
    { nơi nhận hình: một phiên (mặc định) hoặc nhiều người xem (TSharePump) }
    function Alive: Boolean; virtual;
    function EmitStart(const J: string): Boolean; virtual;
    function EmitVideo(const S: string): Boolean; virtual;
  public
    { clipboard chờ gửi kèm khung hình kế (BroadcastClip) }
    procedure PostClip(const S: string);
  protected
    procedure EmitError(const M: string); virtual;
  public
    constructor Create(AConn: TSecConn; const R: TCapRect; AFps, AQuality, AMaxW, AScreen: Integer);
    destructor Destroy; override;
    procedure StopPump;
  end;

  THostOutMsg = record
    T: Byte;
    P: string;
  end;

  { người xem trình chiếu: hàng đợi gửi riêng – mạng chậm thì bỏ bớt, bắt lại ở khung khoá sau }
  TShareViewer = class(TThread)
  private
    FConn: TSecConn;
    FLock: SyncObjs.TCriticalSection;
    FEv: TEvent;
    FQ: array of THostOutMsg;
    FBytes: Int64;
    FSynced, FDead: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(AConn: TSecConn);
    destructor Destroy; override;
    procedure Put(T: Byte; const P: string);
    procedure Feed(const S: string);
    procedure Restart(const VStart: string);
  end;

  { một bộ mã hoá dùng chung cho mọi người xem (thay vì mỗi người một ffmpeg) }
  TSharePump = class(TVideoPump)
  private
    FViewers: TList;
    FVLock: SyncObjs.TCriticalSection;
    FVStart: string;
  protected
    function Alive: Boolean; override;
    function EmitStart(const J: string): Boolean; override;
    function EmitVideo(const S: string): Boolean; override;
    procedure EmitError(const M: string); override;
  public
    constructor Create(const R: TCapRect; AFps, AQuality, AScreen, AMaxW: Integer);
    destructor Destroy; override;
    procedure Subscribe(AConn: TSecConn);
    procedure Unsubscribe(AConn: TSecConn);
    function ViewerCount: Integer;
  end;

  TSessionThread = class(TThread)
  private
    FServer: THostServer;
    FSock: TSocket;
    FConn: TSecConn;
    FPump: TVideoPump;
    FInfo: TSessionInfo;
    FDecided: Integer;        // 0 chưa · 1 chấp nhận · 2 từ chối
    FKick: Boolean;
    FStaleCut: Boolean;   // đã bị cắt vì kẹt ở bước bắt tay (ReapStale)
    FScreens: TMonitorList;
    FAllScr: Boolean;         // đang xem tất cả màn hình (desktop ảo)
    FOutChat: TStringList;    // tin nhắn chủ máy chờ gửi (THostServer.SendChat, dưới FLock) – luồng phiên gửi
    FResult: string;          // ghi lịch sử: ok · denied · password · blocked
    FAudio: TAudioPump;       // tiếng máy này → máy điều khiển (khi máy kia bật "audio" trong M_CONFIG và chủ máy cho)
    FAudioReq: Boolean;       // máy kia muốn nghe tiếng (tạm tắt khi đàm thoại để không vọng tiếng)
    FTalk: Integer;           // TTalkInfo.State
    FTalkAnswer: Integer;     // giao diện trả lời (dưới FLock): 0 chưa · 1 nghe máy · 2 từ chối / kết thúc
    FMic: TAudioPump;         // micro máy này → máy kia
    FVoice: TAudioPlayer;     // giọng máy kia → loa máy này
    FVoiceAt: QWord;          // lần cuối mở bộ phát giọng mới (giới hạn tần suất)
    FCfgFps, FCfgQuality, FCfgMaxW, FCfgScreen: Integer;
    FLastBytes: Int64;
    FLastTick: QWord;
    FViewer: Boolean;         // phiên người xem trình chiếu
    FXfer: TXferBook;         // tệp nhận / gửi trong phiên (tdk_xfer)
    FSenders: TList;          // TXferSender đang gửi tệp máy kia xin lấy
    FPermsDirty: Boolean;     // chủ máy vừa đổi quyền (SetPerms, dưới FLock) – luồng phiên gửi M_PERMS
    function SendMsg(T: Byte; const P: string): Boolean;
    procedure HandleFile(T: Byte; const P: string);
    procedure StartPump;
    procedure StopPumpWait;
    procedure HandleInput(const P: string);
    procedure HandleConfig(const P: string);
    function CurMon: TMonitorInfo;
    function SendAudio(const S: string): Boolean;
    function SendVoice(const S: string): Boolean;
    procedure SetAudio(On: Boolean);
    procedure TalkRequest(Want: Boolean);
    procedure TalkStart;
    procedure TalkStop(const Why: string; Closing: Boolean = False);
    procedure TalkPoll;
    function MapX(N: Integer): Integer;
    function MapY(N: Integer): Integer;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: THostServer; ASock: TSocket; const AAddr: string; AId: Integer);
    destructor Destroy; override;
    procedure Kick;
    procedure SendPerms;
  end;

  TListenThread = class(TThread)
  private
    FServer: THostServer;
    FSock: TSocket;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: THostServer; ASock: TSocket);
  end;

  TDiscoveryThread = class(TThread)
  private
    FServer: THostServer;
    FSock: TSocket;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: THostServer);
    procedure StopIt;
  end;

  TFailRec = record
    Addr: string;
    Count: Integer;
    Until_: QWord;
  end;

  THostServer = class
  private
    FLock: TCriticalSection;
    FOpts: THostOpts;
    FId: THostIdentity;
    FListenSock: TSocket;
    FListener: TListenThread;
    FDisco: TDiscoveryThread;
    FSessions: TList;
    FNextId: Integer;
    FSessKey, FFixedKey, FPresentKey: string;
    FShare: TSharePump;
    FRelay: TRelayHost;
    FFails: array of TFailRec;
    FFailTicks: array[0..63] of QWord;   // lần sai mật khẩu gần đây (mọi địa chỉ)
    FFailPos: Integer;
    FLog, FClipIn: TStringList;
    FChat: array of TChatMsg;
    FChatBase: Integer;   // số thứ tự tuyệt đối của FChat[0] (tin cũ bị bỏ bớt)
    FHasUi: Boolean;
    FRunning: Boolean;
    procedure RelaySync;
    procedure AddLog(const S: string);
    function IsBlocked(const Addr: string; out RetrySec: Integer): Boolean;
    procedure RecordFail(const Addr: string);
    function RecentFails: Integer;
    procedure ClearFail(const Addr: string);
    procedure CompactFails;
    procedure Reap;
    { số phiên chưa xác thực xong từ địa chỉ này (gọi khi đang giữ FLock) }
    function PreAuthCount(const Addr: string): Integer;
    { cắt phiên kẹt ở bước bắt tay quá 60 giây (kẻ xấu nhỏ giọt từng byte để chiếm chỗ; người thật trả lời hộp xác minh máy kịp) – luồng tìm máy gọi mỗi ~0,5 giây }
    procedure ReapStale;
    procedure EvictPreAuth;
  public
    constructor Create;
    destructor Destroy; override;
    { chat: luồng phiên ghi tin nhận (AddChat); giao diện đọc theo số thứ tự tuyệt đối, gửi bằng SendChat (False = phiên không còn) }
    procedure AddChat(SessId: Integer; const Who, Text: string; Mine: Boolean);
    function ChatCount: Integer;
    function ChatGet(I: Integer): TChatMsg;
    function SendChat(SessId: Integer; const Text: string): Boolean;
    { đàm thoại: giao diện đọc phiên đang gọi / đang nói và trả lời (Ok = nghe máy; False = từ chối / kết thúc) }
    function Talks: TTalkInfos;
    procedure AnswerTalk(SessId: Integer; Ok: Boolean);
    { có giao diện để người dùng bấm Nghe máy (tdk_remote đặt True); CLI / dịch vụ: không – đàm thoại bị từ chối trừ khi TalkAuto }
    property HasUi: Boolean read FHasUi write FHasUi;
    function Start(const AOpts: THostOpts; out Err: string): Boolean;
    procedure Stop;
    procedure SetOpts(const AOpts: THostOpts);
    { mật khẩu một lần ('' = tắt) / khoá mật khẩu cố định (PassKey – '' = không có) }
    procedure SetSessionPassword(const P: string);
    procedure SetFixedKey(const K: string);
    function Sessions: TSessionInfos;
    { phiên đầu tiên đang chờ chủ máy chấp nhận; -1 nếu không có }
    function PendingId: Integer;
    procedure Decide(AId: Integer; Accept, Control, Clip: Boolean);
    procedure SetPerms(AId: Integer; Control, Clip: Boolean);
    procedure Kick(AId: Integer);
    procedure KickAll;
    procedure BroadcastClip(const S: string);
    function PopClip(out S: string): Boolean;
    function PopLog(out S: string): Boolean;
    function ActiveCount: Integer;
    { trình chiếu màn hình Screen cho nhiều người xem (chỉ xem, vào bằng mã tham gia Code, không cần bấm Chấp nhận) }
    function StartPresent(const Code: string; Screen, Quality: Integer; out Err: string; ForTv: Boolean = False): Boolean;
    procedure StopPresent;
    function Presenting: Boolean;
    function ViewerCount: Integer;
    { kết nối đến từ máy chủ chuyển tiếp (đầu socket nội bộ) – như một kết nối TCP thường; Addr = "Internet <IP>" }
    procedure AdoptSocket(S: TSocket; const Addr: string);
    { kết nối qua Internet: 0 tắt · 1 đang nối · 2 online · 3 lỗi (đang thử lại) }
    function RelayState(out Err: string): Integer;
    property Running: Boolean read FRunning;
    property Identity: THostIdentity read FId;
    property Opts: THostOpts read FOpts;
  end;

function DefaultHostOpts: THostOpts;
function MachineName: string;
{ remote.json – cài đặt Remote Desktop; mật khẩu cố định chỉ lưu khoá PBKDF2 đã mã hóa bằng khoá của máy }
function LoadHostOpts: THostOpts;
procedure SaveHostOpts(const O: THostOpts);
function LoadFixedKey: string;
procedure SaveFixedPassword(const Pass: string);
procedure ClearFixedPassword;
function HasFixedPassword: Boolean;
{ địa chỉ IPv4 của máy này (để người kia nhập) }
function LocalAddresses: TStringArray;
{ lịch sử kết nối tới máy này: thêm một dòng / đọc (mới nhất trước); không ghi mật khẩu, nội dung }
procedure AppendHistory(Start, Stop: TDateTime; const Name, Addr, Res: string);
function LoadHistory: THistRecs;
procedure ClearHistory;
function HistoryResultText(const Res: string): string;
{ tham số ffmpeg: quay vùng R → H.264 độ trễ thấp ra stdout; OW / OH = kích thước gửi đi }
function HostVideoArgs(const R: TCapRect; Fps, Quality, MaxW: Integer; out OW, OH: Integer;
  UseDda: Boolean = False; MonIdx: Integer = 0; const HwCodec: string = ''): TStringArray;
{ bộ mã hóa H.264 bằng card đồ hoạ ffmpeg dùng được trên máy này (h264_nvenc / h264_qsv / h264_amf), '' = không có – thử thật một lần, nhớ kết quả }
function ProbeHwEncoder: string;
var
  { THostOpts.HwEnc của máy chủ đang chạy – bơm hình đọc (bản ghi đơn giản, không cần khoá) }
  GHwEnc: Boolean = False;

implementation

uses
  {$IFDEF UNIX}Unix, BaseUnix,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Math, StrUtils, fpjson, jsonparser, tdk_netif, tdk_sys, tdk_tools, tdk_crypto, tdk_input, tdk_i18n, tdk_brand;

function FailKey(const Addr: string): string; forward;

function DefaultHostOpts: THostOpts;
begin
  Result := Default(THostOpts);
  Result.Name := MachineName;
  Result.Port := TDK_PORT;
  Result.AllowControl := True;
  Result.AllowClipboard := False;
  Result.AllowAudio := True;
  Result.Unattended := False;
  Result.RememberPass := True;
  Result.Fps := 30;
  Result.Quality := 1;
end;

function MachineName: string;
begin
  {$IFDEF WINDOWS}
  Result := SysUtils.GetEnvironmentVariable('COMPUTERNAME');
  {$ELSE}
  Result := GetHostName;
  {$ENDIF}
  if Result = '' then
    Result := 'tDesKit';   {noi18n}
end;

function OptsFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'remote.json';
end;

function ReadJsonFile(const FN: string): TJSONObject;
var
  L: TStringList;
  d: TJSONData;
begin
  Result := nil;
  if not FileExists(FN) then
    Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(FN);
      d := GetJSON(L.Text);
      if d is TJSONObject then
        Result := TJSONObject(d)
      else
        d.Free;
    except
      Result := nil;
    end;
  finally
    L.Free;
  end;
end;

procedure WriteJsonFile(const FN: string; O: TJSONObject);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    L.Text := O.FormatJSON;
    try
      SaveFileSecure(FN, L.Text);   // ghi .tmp quyền 600 rồi đổi tên – không hỏng remote.json khi mất điện
    except
    end;
  finally
    L.Free;
  end;
end;

function LoadHostOpts: THostOpts;
var
  o: TJSONObject;
begin
  Result := DefaultHostOpts;
  o := ReadJsonFile(OptsFile);
  if o = nil then
    Exit;
  try
    Result.Name := o.Get('name', Result.Name);
    Result.Alias := NormAlias(o.Get('alias', ''));
    Result.Port := o.Get('port', Result.Port);
    Result.AllowControl := o.Get('allowControl', Result.AllowControl);
    Result.AllowClipboard := o.Get('allowClipboard', Result.AllowClipboard);
    Result.AllowAudio := o.Get('allowAudio', Result.AllowAudio);   {noi18n}
    Result.Unattended := o.Get('unattended', Result.Unattended);
    Result.RememberPass := o.Get('rememberPass', Result.RememberPass);   {noi18n}
    Result.Relay := o.Get('relay', Result.Relay);   {noi18n}
    Result.HwEnc := o.Get('hwenc', Result.HwEnc);   {noi18n}
    Result.Fps := o.Get('fps', Result.Fps);
    Result.Quality := o.Get('quality', Result.Quality);
    Result.Listen := o.Get('listen', Result.Listen);
  finally
    o.Free;
  end;
  if (Result.Port < 1) or (Result.Port > 65535) then
    Result.Port := TDK_PORT;
end;

procedure SaveHostOpts(const O: THostOpts);
var
  j: TJSONObject;
begin
  j := ReadJsonFile(OptsFile);
  if j = nil then
    j := TJSONObject.Create;
  try
    j.Strings['name'] := O.Name;
    j.Strings['alias'] := NormAlias(O.Alias);
    j.Integers['port'] := O.Port;
    j.Booleans['allowControl'] := O.AllowControl;
    j.Booleans['allowClipboard'] := O.AllowClipboard;
    j.Booleans['allowAudio'] := O.AllowAudio;   {noi18n}
    j.Booleans['unattended'] := O.Unattended;
    j.Booleans['rememberPass'] := O.RememberPass;   {noi18n}
    j.Booleans['relay'] := O.Relay;   {noi18n}
    j.Booleans['hwenc'] := O.HwEnc;   {noi18n}
    j.Integers['fps'] := O.Fps;
    j.Integers['quality'] := O.Quality;
    j.Booleans['listen'] := O.Listen;
    WriteJsonFile(OptsFile, j);
  finally
    j.Free;
  end;
end;

function StoreKey: string;
var
  id: THostIdentity;
  e: string;
begin
  Result := '';
  if LoadOrCreateIdentity(id, e) then
    Result := Sha256Raw(BCat(['tdk1 store', id.Sk]));
end;

function LoadFixedKey: string;
var
  o: TJSONObject;
  enc, n, plain: string;
begin
  Result := '';
  o := ReadJsonFile(OptsFile);
  if o = nil then
    Exit;
  try
    enc := o.Get('fixedPass', '');
  finally
    o.Free;
  end;
  if Length(enc) < 2 * (12 + 16 + 32) then
    Exit;
  enc := HexToBin(enc);
  n := Copy(enc, 1, 12);
  if AeadOpen(StoreKey, n, Copy(enc, 13, MaxInt), 'tdk1 fixed', plain) and (Length(plain) = 32) then
    Result := plain;
end;

procedure SaveFixedPassword(const Pass: string);
var
  j: TJSONObject;
  id: THostIdentity;
  e, n: string;
begin
  if not LoadOrCreateIdentity(id, e) then
    Exit;
  j := ReadJsonFile(OptsFile);
  if j = nil then
    j := TJSONObject.Create;
  try
    n := RandomBytes(12);
    j.Strings['fixedPass'] := BinToHexStr(BCat([n, AeadSeal(StoreKey, n, PassKey(Pass, id.Salt), 'tdk1 fixed')]));
    WriteJsonFile(OptsFile, j);
  finally
    j.Free;
  end;
end;

procedure ClearFixedPassword;
var
  j: TJSONObject;
begin
  j := ReadJsonFile(OptsFile);
  if j = nil then
    Exit;
  try
    j.Delete('fixedPass');
    WriteJsonFile(OptsFile, j);
  finally
    j.Free;
  end;
end;

function HasFixedPassword: Boolean;
begin
  Result := LoadFixedKey <> '';
end;

{ tên máy kia tự khai lúc bắt tay: bỏ ký tự điều khiển, tối đa 64 byte – hiện ở danh sách phiên, nhật ký, lịch sử }
function PeerLabel(const S: string): string;
var
  i: Integer;
begin
  Result := Copy(Trim(S), 1, 64);
  for i := 1 to Length(Result) do
    if Ord(Result[i]) < 32 then
      Result[i] := ' ';
end;

function HistFile: string;
begin
  Result := DataDir + 'history.csv';   {noi18n}
end;

{ ô CSV trong ngoặc kép; mọi ký tự điều khiển (CR, LF, tab…) thành dấu cách – tên máy kia tự khai, không được chèn dòng giả vào lịch sử }
function CsvQ(const S: string): string;
var
  i: Integer;
  t: string;
begin
  t := Copy(S, 1, 128);
  for i := 1 to Length(t) do
    if Ord(t[i]) < 32 then
      t[i] := ' ';
  Result := '"' + StringReplace(t, '"', '""', [rfReplaceAll]) + '"';
end;

var
  GHistLock: SyncObjs.TCriticalSection = nil;

function FileUtilSize(const F: string): Int64;
var
  sr: TSearchRec;
begin
  Result := 0;
  if FindFirst(F, faAnyFile, sr) = 0 then
  begin
    Result := sr.Size;
    SysUtils.FindClose(sr);
  end;
end;

procedure AppendHistory(Start, Stop: TDateTime; const Name, Addr, Res: string);
var
  f: TextFile;
  sl: TStringList;
  fn, ln: string;
  fs: TFormatSettings;
  sz: Int64;
  i: Integer;
begin
  fn := HistFile;
  fs := DefaultFormatSettings;
  fs.DateSeparator := '-';
  fs.TimeSeparator := ':';
  ln := FormatDateTime('yyyy-mm-dd hh:nn:ss', Start, fs) + ',' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Stop, fs) + ',' +   {noi18n}
    CsvQ(Name) + ',' + CsvQ(Addr) + ',' + Res;
  GHistLock.Enter;
  try
    try
      // quá ~1 MB: giữ nửa sau
      if FileExists(fn) and (FileUtilSize(fn) > 1024 * 1024) then
      begin
        sl := TStringList.Create;
        try
          sl.LoadFromFile(fn);
          // giữ khoảng 512 KB mới nhất (theo byte – không ghi lại cả tệp mỗi lần thêm)
          sz := 0;
          i := sl.Count;
          while (i > 0) and (sz + Length(sl[i - 1]) + 2 <= 512 * 1024) do
          begin
            Dec(i);
            Inc(sz, Length(sl[i]) + 2);
          end;
          while i > 0 do   // bỏ các dòng cũ hơn
          begin
            sl.Delete(0);
            Dec(i);
          end;
          sl.SaveToFile(fn);
        finally
          sl.Free;
        end;
      end;
      AssignFile(f, fn);
      if FileExists(fn) then
        Append(f)
      else
        Rewrite(f);
      WriteLn(f, ln);
      CloseFile(f);
    except
    end;
  finally
    GHistLock.Leave;
  end;
end;

{ tách một dòng CSV (ô có thể trong ngoặc kép, "" = một ") }
function CsvSplit(const L: string): TStringArray;
var
  i: Integer;
  cur: string;
  q: Boolean;
begin
  Result := nil;
  cur := '';
  q := False;
  i := 1;
  while i <= Length(L) do
  begin
    if q then
    begin
      if L[i] = '"' then
      begin
        if (i < Length(L)) and (L[i + 1] = '"') then
        begin
          cur := cur + '"';
          Inc(i);
        end
        else
          q := False;
      end
      else
        cur := cur + L[i];
    end
    else if L[i] = '"' then
      q := True
    else if L[i] = ',' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := cur;
      cur := '';
    end
    else
      cur := cur + L[i];
    Inc(i);
  end;
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := cur;
end;

function LoadHistory: THistRecs;
var
  sl: TStringList;
  i: Integer;
  a: TStringArray;
  fs: TFormatSettings;
begin
  Result := nil;
  if not FileExists(HistFile) then
    Exit;
  fs := DefaultFormatSettings;
  fs.DateSeparator := '-';
  fs.TimeSeparator := ':';
  fs.ShortDateFormat := 'yyyy-mm-dd';   {noi18n}
  fs.LongTimeFormat := 'hh:nn:ss';   {noi18n}
  sl := TStringList.Create;
  GHistLock.Enter;
  try
    try
      sl.LoadFromFile(HistFile);
    except
    end;
  finally
    GHistLock.Leave;
  end;
  try
    for i := sl.Count - 1 downto 0 do
    begin
      a := CsvSplit(sl[i]);
      if Length(a) < 5 then
        Continue;
      SetLength(Result, Length(Result) + 1);
      with Result[High(Result)] do
      begin
        Start := StrToDateTimeDef(a[0], 0, fs);
        Stop := StrToDateTimeDef(a[1], 0, fs);
        Name := a[2];
        Addr := a[3];
        Result := a[4];
      end;
    end;
  finally
    sl.Free;
  end;
end;

procedure ClearHistory;
begin
  GHistLock.Enter;
  try
    SysUtils.DeleteFile(HistFile);
  finally
    GHistLock.Leave;
  end;
end;

function HistoryResultText(const Res: string): string;
begin
  if Res = 'ok' then Result := _('Đã điều khiển / xem')   {noi18n}
  else if Res = 'viewer' then Result := _('Xem trình chiếu')   {noi18n}
  else if Res = 'denied' then Result := _('Bị từ chối')   {noi18n}
  else if Res = 'password' then Result := _('Sai mật khẩu')   {noi18n}
  else if Res = 'blocked' then Result := _('Bị khoá (sai nhiều lần)')   {noi18n}
  else Result := Res;
end;

function LocalAddresses: TStringArray;
var
  n: TNetIfs;
  i: Integer;
begin
  n := LocalNets;
  SetLength(Result, Length(n));
  for i := 0 to High(n) do
    Result[i] := n[i].Addr;
end;

var
  GHwProbe: string = '?';   // '?' chưa thử · '' không có · tên bộ mã hóa
  GHwBad: Boolean = False;  // đã chạy thử trong phiên mà không ra hình → thôi dùng tới khi mở lại app

{ tham số bộ mã hóa card đồ hoạ – dùng chung cho chạy thật và bước thử (ProbeHwEncoder): độ trễ thấp nhất, không khung B,
  chèn lại SPS / PPS ở mỗi khung khoá (như repeat-headers của x264) }
function HwEncArgs(const C, Crf, MaxR, Bufs: string; Fps: Integer): TStringArray;
begin
  if C = 'h264_nvenc' then   {noi18n}
    Result := ['-c:v', C, '-preset', 'p1', '-tune', 'ull', '-zerolatency', '1', '-rc', 'vbr', '-cq', Crf, '-b:v', '0',
      '-maxrate', MaxR, '-bufsize', Bufs, '-g', IntToStr(Fps * 2), '-bf', '0', '-bsf:v', 'dump_extra=freq=keyframe']   {noi18n}
  else if C = 'h264_qsv' then   {noi18n}
    Result := ['-c:v', C, '-preset', 'veryfast', '-b:v', MaxR, '-maxrate', MaxR, '-bufsize', Bufs, '-look_ahead', '0',
      '-low_power', '1', '-g', IntToStr(Fps * 2), '-bf', '0', '-bsf:v', 'dump_extra=freq=keyframe']   {noi18n}
  else
    Result := ['-c:v', C, '-usage', 'ultralowlatency', '-quality', 'speed', '-rc', 'vbr_peak', '-b:v', MaxR,
      '-maxrate', MaxR, '-bufsize', Bufs, '-g', IntToStr(Fps * 2), '-bf', '0', '-bsf:v', 'dump_extra=freq=keyframe'];   {noi18n}
end;

function ProbeHwEncoder: string;
var
  c: TStringArray;
  i: Integer;
  p: TProcess;
  t0: QWord;
begin
  if GHwProbe <> '?' then
    Exit(GHwProbe);
  GHwProbe := '';
  {$IFDEF WINDOWS}
  c := ['h264_nvenc', 'h264_qsv', 'h264_amf'];   {noi18n}
  {$ELSE}
  c := ['h264_nvenc'];   {noi18n}
  {$ENDIF}
  {$IFDEF DARWIN}
  c := nil;   // macOS đã dùng h264_videotoolbox
  {$ENDIF}
  for i := 0 to High(c) do
  begin
    p := TProcess.Create(nil);
    try
      p.Executable := FFmpegExe;
      p.Parameters.AddStrings(['-hide_banner', '-nostdin', '-loglevel', 'error', '-f', 'lavfi', '-i', 'color=c=black:s=320x240:r=10',   {noi18n}
        '-frames:v', '5', '-vf', 'format=nv12']);   {noi18n}
      p.Parameters.AddStrings(HwEncArgs(c[i], '25', '8M', '2M', 10));   // đúng tham số lúc chạy thật   {noi18n}
      p.Parameters.AddStrings(['-f', 'null', '-']);   {noi18n}
      p.Options := [poNoConsole];
      p.ShowWindow := swoHIDE;
      try
        p.Execute;
      except
        Continue;
      end;
      t0 := GetTickCount64;
      while p.Running and (GetTickCount64 - t0 < 8000) do
        Sleep(50);
      if p.Running then
        p.Terminate(1)
      else if p.ExitStatus = 0 then
      begin
        GHwProbe := c[i];
        Break;
      end;
    finally
      p.Free;
    end;
  end;
  Result := GHwProbe;
end;

function HostVideoArgs(const R: TCapRect; Fps, Quality, MaxW: Integer; out OW, OH: Integer;
  UseDda: Boolean; MonIdx: Integer; const HwCodec: string): TStringArray;
var
  inp: TStringArray;
  flt, vf, crf, maxr, bufs: string;
  i: Integer;
begin
  if Fps < 5 then
    Fps := 5;
  if Fps > 60 then
    Fps := 60;
  if (HwCodec <> '') and ((MaxW <= 0) or (MaxW > 4096)) then
    MaxW := 4096;   // giới hạn chiều ngang của bộ mã hóa H.264 trên card
  if (MaxW > 0) and (R.W > MaxW) then
  begin
    OW := EvenDown(MaxW);
    OH := EvenDown(Round(R.H * MaxW / R.W));
  end
  else
  begin
    OW := EvenDown(R.W);
    OH := EvenDown(R.H);
  end;
  if UseDda then
    inp := DdaInputArgs(MonIdx, CapRect(0, 0, 0, 0), Fps, True, flt)
  else
    inp := CaptureInputArgs(R, Fps, True, flt);
  if HwCodec <> '' then
    vf := 'scale=' + IntToStr(OW) + ':' + IntToStr(OH) + ':flags=bicubic,format=nv12'   {noi18n}
  else
    vf := 'scale=' + IntToStr(OW) + ':' + IntToStr(OH) + ':flags=bicubic,format=yuv420p';
  if flt <> '' then
    vf := flt + ',' + vf;
  case Quality of
    0: begin crf := '30'; maxr := '3M'; bufs := '1M'; end;
    2: begin crf := '20'; maxr := '20M'; bufs := '4M'; end;
  else
    begin crf := '25'; maxr := '8M'; bufs := '2M'; end;
  end;
  Result := ['-hide_banner', '-nostdin', '-loglevel', 'error'];
  for i := 0 to High(inp) do
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := inp[i];
  end;
  Result := Concat(Result, ['-an', '-vf', vf]);
  if HwCodec <> '' then
    Result := Concat(Result, HwEncArgs(HwCodec, crf, maxr, bufs, Fps))
  else
  {$IFDEF DARWIN}
  Result := Concat(Result, ['-c:v', 'h264_videotoolbox', '-realtime', '1', '-b:v', maxr, '-g', IntToStr(Fps * 2)]);
  {$ELSE}
  Result := Concat(Result, ['-c:v', 'libx264', '-preset', 'ultrafast', '-tune', 'zerolatency', '-crf', crf,
    '-maxrate', maxr, '-bufsize', bufs, '-g', IntToStr(Fps * 2), '-keyint_min', IntToStr(Fps),
    '-x264-params', 'repeat-headers=1']);
  {$ENDIF}
  Result := Concat(Result, ['-flush_packets', '1', '-f', 'h264', 'pipe:1']);
end;

{ khả năng của máy này gửi kèm M_ACCEPT (mở rộng tương thích ngược – máy cũ bỏ qua):
  sas = gửi được Ctrl+Alt+Del (chế độ dịch vụ) · file = nhận / gửi tệp · svc = đang chạy chế độ dịch vụ }
function HostCaps: string;
begin
  Result := 'file,fdir,fops,chat,allscr,sync';   {noi18n}   // fdir: nhận "dir" / "rel" trong OFFER, lấy cả thư mục · allscr: màn hình số N = tất cả
  if ServiceAgentMode then
    Result := Result + ',svc,sas';   {noi18n}
end;

{ ---------------- TVideoPump ---------------- }

constructor TVideoPump.Create(AConn: TSecConn; const R: TCapRect; AFps, AQuality, AMaxW, AScreen: Integer);
begin
  FConn := AConn;
  FRect := R;
  FFps := AFps;
  FQuality := AQuality;
  FMaxW := AMaxW;
  FScreen := AScreen;
  FProcLock := SyncObjs.TCriticalSection.Create;
  FAllowHw := AConn <> nil;   // TSharePump (trình chiếu) tạo với AConn = nil → x264
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TVideoPump.Destroy;
begin
  FreeProc;
  FProcLock.Free;
  inherited Destroy;
end;

function TVideoPump.Alive: Boolean;
begin
  Result := not FConn.Closed;
end;

function TVideoPump.EmitStart(const J: string): Boolean;
begin
  Result := FConn.Send(M_VIDEO_START, J);
end;

procedure TVideoPump.PostClip(const S: string);
begin
  FProcLock.Enter;
  FPendClip := S;
  FHasClip := True;
  FProcLock.Leave;
end;

function TVideoPump.EmitVideo(const S: string): Boolean;
var
  c: string;
  has: Boolean;
begin
  FProcLock.Enter;
  has := FHasClip;
  c := FPendClip;
  FHasClip := False;
  FPendClip := '';
  FProcLock.Leave;
  if has then
    FConn.Send(M_CLIP, c);
  Result := FConn.Send(M_VIDEO, S);
end;

procedure TVideoPump.EmitError(const M: string);
begin
  FConn.Send(M_ERROR, M);
end;

var
  GCapMode: Integer = 0;   // 0 chưa biết · 1 Desktop Duplication chạy được · 2 chỉ gdigrab

procedure TVideoPump.StopPump;
begin
  FStopFlag := True;
  FProcLock.Enter;
  try
    if FProc <> nil then
      FProc.Kill;
  finally
    FProcLock.Leave;
  end;
end;

procedure TVideoPump.SetProc(P: TCapProc);
begin
  FProcLock.Enter;
  FProc := P;
  FProcLock.Leave;
end;

procedure TVideoPump.FreeProc;
var
  p: TCapProc;
begin
  FProcLock.Enter;
  p := FProc;
  FProc := nil;
  FProcLock.Leave;
  if p <> nil then
  begin
    p.Kill;
    p.Free;
  end;
end;

procedure TVideoPump.ReadErr;
var
  buf: array[0..4095] of Byte;
  n: Integer;
  s: string;
begin
  if FProc = nil then
    Exit;
  while FProc.ErrAvail > 0 do
  begin
    n := FProc.ErrRead(buf, SizeOf(buf));
    if n <= 0 then
      Break;
    SetLength(s, n);
    Move(buf, s[1], n);
    FErr := FErr + s;
    if Length(FErr) > 3000 then
      FErr := Copy(FErr, Length(FErr) - 1500, 1600);
  end;
end;

procedure TVideoPump.Nap(Ms: Integer);
var
  t0: QWord;
begin
  t0 := GetTickCount64;
  while not FStopFlag and not Terminated and Alive and (GetTickCount64 - t0 < QWord(Ms)) do
    Sleep(50);
end;

{ gửi thông báo cho máy điều khiển – chỉ khi khác lần trước (thử lại mỗi vài giây không làm nhiễu) }
procedure TVideoPump.Report(const Msg: string);
begin
  if Msg = FLastMsg then
    Exit;
  FLastMsg := Msg;
  EmitError(Msg);
end;

{ chạy ffmpeg: Windows thử Desktop Duplication (ddagrab – pixel thật) trước, không được thì gdigrab; True khi đã có byte hình đầu }
function TVideoPump.Launch(out OW, OH: Integer; out Enc: string): Boolean;
var
  args: TStringArray;
  e: string;
  i, modes, attempt, pass: Integer;
  useDda: Boolean;
  t0: QWord;
  hw: string;
begin
  Result := False;
  Enc := 'x264';   {noi18n}
  // card đồ hoạ (tuỳ chọn, mặc định tắt): chỉ phiên điều khiển thường – trình chiếu cần khung khoá đúng kiểu x264 cho người xem vào giữa chừng
  hw := '';
  if GHwEnc and not GHwBad and FAllowHw then
    hw := ProbeHwEncoder;
  {$IFDEF WINDOWS}
  modes := 2;
  {$ELSE}
  modes := 1;
  {$ENDIF}
  FErr := '';
  for pass := 0 to 1 do
  begin
  if (pass = 1) and (hw = '') then
    Break;
  if pass = 1 then
    hw := '';   // card đồ hoạ không ra hình → thử x264; x264 chạy được thì mới coi là lỗi card (không phải lỗi chụp)
  if FScreen < 0 then
    modes := 1;
  for attempt := 1 to modes do
  begin
    // thử Desktop Duplication trước – trừ khi lần trước chỉ gdigrab chạy được (máy này / phiên RDP không có DDA)
    useDda := (modes = 2) and ((attempt = 1) = (GCapMode <> 2)) and (FScreen >= 0);   // tất cả màn hình (-1): chỉ gdigrab
    args := HostVideoArgs(FRect, FFps, FQuality, FMaxW, OW, OH, useDda, FScreen, hw);
    // chế độ dịch vụ: chạy ffmpeg trên desktop đang nhận nhập (Default / Winlogon – màn hình khoá, đăng nhập, UAC)
    if ServiceAgentMode then
    begin
      FDesk := InputDesktopName;
      if FDesk = '' then
        FDesk := 'Default';   {noi18n}
      SetProc(TCapProc.Create('winsta0\' + FDesk));   {noi18n}
    end
    else
      SetProc(TCapProc.Create(''));
    FProc.Exe := FFmpegExe;
    for i := 0 to High(args) do
      FProc.Args.Add(args[i]);
    if not useDda then
      FFmpegEnv(FProc.Env);
    if not FProc.Start(e) then
    begin
      FErr := FErr + e + LineEnding;
      FreeProc;
      Continue;
    end;
    // chờ khung hình đầu (Desktop Duplication tối đa 3 giây, gdigrab 6 giây); ffmpeg thoát trước đó = cách chụp này không chạy lúc này
    t0 := GetTickCount64;
    while not FStopFlag and FProc.Running and (FProc.OutAvail = 0) and (GetTickCount64 - t0 < QWord(IfThen(useDda, 3000, 6000))) do
      Sleep(20);
    if not FStopFlag and (FProc.OutAvail > 0) then
    begin
      if useDda then Enc := 'dda' else Enc := 'gdi';   {noi18n}
      if FScreen >= 0 then
        GCapMode := IfThen(useDda, 1, 2);   // lần sau thử cách vừa chạy được trước (tất cả màn hình không tính – chỉ có gdigrab)
      {$IFDEF DARWIN}
      Enc := 'videotoolbox';   {noi18n}
      {$ENDIF}
      if hw <> '' then
        Enc := Enc + '+' + Copy(hw, 6, MaxInt);   // VD gdi+nvenc   {noi18n}
      if pass = 1 then
        GHwBad := True;   // chụp được, chỉ card không mã hóa được → các phiên sau dùng x264
      Exit(True);
    end;
    ReadErr;
    FreeProc;
    if FStopFlag then
      Exit;
  end;
  end;
end;

{ chuyển byte hình ffmpeg → M_VIDEO tới khi dừng / mất kết nối (False) hoặc ffmpeg tự thoát (True – VD màn hình vừa khoá) }
function TVideoPump.Stream: Boolean;
var
  buf: array[0..65535] of Byte;
  n: Integer;
  s, d: string;
  tDesk: QWord;
begin
  Result := False;
  FErr := '';
  tDesk := GetTickCount64;
  while not FStopFlag and not Terminated do
  begin
    // chế độ dịch vụ: màn hình vừa khoá / mở khoá / hiện UAC → desktop đổi → chạy lại ffmpeg trên desktop mới
    if ServiceAgentMode and (GetTickCount64 - tDesk >= 400) then
    begin
      tDesk := GetTickCount64;
      d := InputDesktopName;
      if (d <> '') and not SameText(d, FDesk) then
      begin
        FDeskSwitch := True;
        Exit(True);
      end;
    end;
    n := FProc.OutAvail;
    if n > 0 then
    begin
      if n > SizeOf(buf) then
        n := SizeOf(buf);
      n := FProc.OutRead(buf, n);
      if n > 0 then
      begin
        SetLength(s, n);
        Move(buf, s[1], n);
        if not EmitVideo(s) then
          Exit;
      end;
    end
    else
    begin
      ReadErr;
      if not FProc.Running then
      begin
        ReadErr;
        Exit(True);
      end;
      Sleep(2);
    end;
  end;
end;

procedure TVideoPump.Execute;
var
  ow, oh: Integer;
  enc, why, code, msg: string;
  again: Boolean;
begin
  if FFmpegExe = '' then
  begin
    EmitError(_('Máy được điều khiển chưa có ffmpeg – mở tDesKit trên máy đó để tải về.'));
    Exit;
  end;
  // không bỏ cuộc khi chưa chụp được (màn hình khoá, hộp thoại UAC, phiên RDP ngắt…): báo rõ lý do rồi thử lại mỗi 3 giây
  while not FStopFlag and not Terminated and Alive do
  try
    if not DesktopReady(why, code) then
    begin
      Report(why + ' ' + _('tDesKit tự thử lại…'));
      Nap(3000);
      Continue;
    end;
    again := False;
    if Launch(ow, oh, enc) then
    try
      FLastMsg := '';
      if not EmitStart(Format('{"w":%d,"h":%d,"fps":%d,"screen":%d,"enc":"%s"}',   {noi18n}
        [ow, oh, FFps, FScreen, enc])) then
        Exit;
      again := Stream;
    finally
      FreeProc;
    end
    else
      again := True;
    if not again or FStopFlag then
      Exit;
    if FDeskSwitch then
    begin
      FDeskSwitch := False;   // đổi desktop: chạy lại ngay, không báo lỗi
      Continue;
    end;
    // ffmpeg không chạy / vừa dừng: xem lại trạng thái màn hình để báo đúng nguyên nhân
    if not DesktopReady(why, code) then
      msg := why
    else
    begin
      msg := _('Không quay được màn hình máy này.');
      if Pos('access denied', LowerCase(FErr)) + Pos('error 5)', FErr) > 0 then   {noi18n}
        msg := msg + ' ' + _('Windows từ chối quyền chụp: màn hình có thể đang khoá, tắt hoặc ở chế độ ngủ, hoặc máy đang được mở qua Remote Desktop của Windows mà cửa sổ đó bị thu nhỏ / đã đóng.')
      else
        msg := msg + ' ' + Trim(Copy(FErr, 1, 400));
      // phiên RDP đang mở nhưng không chụp được = cửa sổ Remote Desktop bị thu nhỏ (Windows ngừng vẽ) – thẻ [rdp] để máy điều khiển
      // hiện nút "Giữ hình khi thu nhỏ RDP" (máy bản cũ hiện cả thẻ, vẫn đọc được)
      if code = 'rdp' then   {noi18n}
        msg := '[rdp] ' + _('Máy này đang chạy trong phiên Remote Desktop mà cửa sổ Remote Desktop đang thu nhỏ – Windows ngừng vẽ màn hình nên không có hình.') + ' ' +   {noi18n}
          _('Mở lại cửa sổ đó; hoặc trên máy đang mở Remote Desktop bấm "Giữ hình RDP" (thanh phiên tDesKit) rồi mở lại Remote Desktop; hoặc cài Chế độ dịch vụ Windows trên máy này.');
    end;
    Report(msg + ' ' + _('tDesKit tự thử lại…'));
    Nap(3000);
  except
    // ngoại lệ bất ngờ (tạo tiến trình, đọc ống…): báo máy kia rồi thử lại – không để luồng hình chết im (màn hình đứng mà không lý do)
    on E: Exception do
    begin
      FreeProc;
      Report(_('Không quay được màn hình máy này.') + ' ' + E.Message + ' ' + _('tDesKit tự thử lại…'));
      Nap(3000);
    end;
  end;
end;

{ ---------------- TSessionThread ---------------- }

constructor TSessionThread.Create(AServer: THostServer; ASock: TSocket; const AAddr: string; AId: Integer);
begin
  FServer := AServer;
  FSock := ASock;
  FInfo.Id := AId;
  FInfo.Addr := AAddr;
  FInfo.State := ssHandshake;
  FInfo.Started := Now;
  FCfgFps := AServer.FOpts.Fps;
  FCfgQuality := AServer.FOpts.Quality;
  FCfgMaxW := 1920;
  FCfgScreen := 0;
  FOutChat := TStringList.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TSessionThread.Destroy;
begin
  FreeAndNil(FOutChat);
  FreeAndNil(FConn);
  inherited Destroy;
end;

procedure TSessionThread.Kick;
begin
  FKick := True;
  if FConn <> nil then
  begin
    // báo lý do nếu gửi được ngay – không chờ (Kick chạy khi đang giữ khoá máy chủ, thường từ giao diện)
    if FInfo.State = ssActive then
      FConn.TrySend(M_BYE, 'kicked');   {noi18n}
    FConn.Close;
  end;
end;

procedure TSessionThread.SendPerms;
begin
  if (FConn <> nil) and (FInfo.State = ssActive) then
    FConn.Send(M_PERMS, Format('{"control":%s,"clipboard":%s}',
      [BoolToStr(FInfo.Control and not FInfo.ViewOnly, 'true', 'false'), BoolToStr(FInfo.Clipboard, 'true', 'false')]));   {noi18n}
end;

procedure TSessionThread.StartPump;
var
  r: TCapRect;
  np: TVideoPump;
begin
  StopPumpWait;
  if Length(FScreens) = 0 then
    FScreens := ListMonitors;
  if Length(FScreens) = 0 then
  begin
    FConn.Send(M_ERROR, _('Không đọc được màn hình của máy này.'));
    Exit;
  end;
  // số màn hình = số lượng màn hình → tất cả (desktop ảo, chụp gdigrab / x11grab một khung)
  FAllScr := (FCfgScreen = Length(FScreens)) and (Length(FScreens) > 1);
  if not FAllScr and ((FCfgScreen < 0) or (FCfgScreen > High(FScreens))) then
    FCfgScreen := 0;
  if FAllScr then
    r := VirtualDesktop(FScreens)
  else
    r := MonitorRect(FScreens[FCfgScreen]);
  FServer.FLock.Enter;
  FInfo.Screen := FCfgScreen;
  FServer.FLock.Leave;
  if FAllScr then
    np := TVideoPump.Create(FConn, r, FCfgFps, FCfgQuality, Max(FCfgMaxW, 2560), -1)
  else
    np := TVideoPump.Create(FConn, r, FCfgFps, FCfgQuality, FCfgMaxW, FCfgScreen);
  FServer.FLock.Enter;
  FPump := np;
  FServer.FLock.Leave;
end;

procedure TSessionThread.StopPumpWait;
var
  p: TVideoPump;
begin
  if FPump = nil then
    Exit;
  // gỡ khỏi phiên dưới khoá máy chủ trước (BroadcastClip đọc FPump dưới khoá đó), rồi mới dừng / giải phóng ngoài khoá
  FServer.FLock.Enter;
  p := FPump;
  FPump := nil;
  FServer.FLock.Leave;
  p.StopPump;
  p.WaitFor;
  p.Free;
end;

function TSessionThread.CurMon: TMonitorInfo;
var
  r: TCapRect;
begin
  if FAllScr then
  begin
    r := VirtualDesktop(FScreens);
    Result.X := r.X;
    Result.Y := r.Y;
    Result.W := r.W;
    Result.H := r.H;
    Result.Primary := False;
    Result.Name := '';
  end
  else
    Result := FScreens[FInfo.Screen];
end;

function TSessionThread.MapX(N: Integer): Integer;
var
  m: TMonitorInfo;
begin
  m := CurMon;
  Result := m.X + Round(N * (m.W - 1) / 65535);
end;

function TSessionThread.MapY(N: Integer): Integer;
var
  m: TMonitorInfo;
begin
  m := CurMon;
  Result := m.Y + Round(N * (m.H - 1) / 65535);
end;

procedure TSessionThread.HandleInput(const P: string);
var
  k: Integer;
begin
  if (P = '') or not FInfo.Control or FInfo.ViewOnly or (Length(FScreens) = 0) then
    Exit;   // không có quyền điều khiển: bỏ qua (kiểm ở máy này, không tin máy kia)
  k := Ord(P[1]);
  case k of
    IN_MOVE:
      if Length(P) >= 5 then
        InjectMove(MapX(GetU16(P, 2)), MapY(GetU16(P, 4)));
    IN_BUTTON:
      if Length(P) >= 7 then
      begin
        InjectMove(MapX(GetU16(P, 4)), MapY(GetU16(P, 6)));
        InjectButton(Ord(P[2]), P[3] <> #0);
      end;
    IN_WHEEL:
      if Length(P) >= 5 then
        InjectWheel(GetI16(P, 2), GetI16(P, 4));
    IN_KEY:
      if Length(P) >= 4 then
        InjectKey(GetU16(P, 2), P[4] <> #0);
    IN_TEXT:
      InjectText(Copy(P, 2, 4096));
    IN_RELEASE:
      InjectReleaseAll;
    IN_SAS:
      if InjectSAS then
        FServer.AddLog(Format(_('%s (%s) gửi Ctrl+Alt+Del'), [FInfo.Name, FInfo.Addr]))
      else
        FConn.Send(M_ERROR, _('Ctrl+Alt+Del chỉ gửi được khi máy kia chạy tDesKit ở chế độ dịch vụ Windows.'));
  end;
end;

procedure TSessionThread.HandleConfig(const P: string);
var
  d: TJSONData;
  o: TJSONObject;
  sc, fps, q, mw: Integer;
  au, tk: Boolean;
begin
  if FViewer then
    Exit;   // người xem trình chiếu dùng chung hình của người trình chiếu
  try
    d := GetJSON(AsUtf8(P));
  except
    Exit;
  end;
  try
    if not (d is TJSONObject) then
      Exit;
    o := TJSONObject(d);
    sc := o.Get('screen', FCfgScreen);
    fps := o.Get('fps', FCfgFps);
    q := o.Get('quality', FCfgQuality);
    mw := o.Get('maxw', FCfgMaxW);
    au := o.Get('audio', False);   {noi18n}
    tk := o.Get('talk', False);   {noi18n}
  finally
    d.Free;
  end;
  FAudioReq := au;
  if FTalk <> 2 then
    SetAudio(au);
  TalkRequest(tk);
  if mw < 320 then
    mw := 320;
  if (sc <> FCfgScreen) or (fps <> FCfgFps) or (q <> FCfgQuality) or (mw <> FCfgMaxW) or (FPump = nil) then
  begin
    InjectReleaseAll;
    FCfgScreen := sc;
    FCfgFps := fps;
    FCfgQuality := q;
    FCfgMaxW := mw;
    StartPump;
  end;
end;

function TSessionThread.SendVoice(const S: string): Boolean;
begin
  Result := (FConn <> nil) and FConn.Send(M_VOICE, S);
end;

{ máy kia xin / thôi đàm thoại (M_CONFIG "talk"); chỉ mở micro khi người dùng máy này bấm Nghe máy (hoặc chủ máy chạy CLI --talk-accept) }
procedure TSessionThread.TalkRequest(Want: Boolean);
begin
  if FViewer then
    Exit;
  if Want and (FTalk = 0) then
  begin
    FServer.FLock.Enter;
    FTalkAnswer := 0;
    FTalk := 1;
    FServer.FLock.Leave;
    FServer.AddLog(Format(_('%s muốn đàm thoại với bạn'), [FInfo.Name]));
    // dịch vụ Windows / không có ai bấm: không tự mở micro
    if not FServer.FOpts.TalkAuto and (ServiceAgentMode or not FServer.FHasUi) then
      TalkStop('declined');   {noi18n}
  end
  else if not Want and (FTalk <> 0) then
    TalkStop('off');   {noi18n}
end;

procedure TSessionThread.TalkStart;
begin
  SetAudio(False);   // không gửi tiếng loa trong lúc đàm thoại – tiếng máy kia phát ra loa sẽ vọng ngược lại
  FMic := TAudioPump.Create(@SendVoice, True);
  FServer.FLock.Enter;
  FTalk := 2;
  FServer.FLock.Leave;
  FConn.Send(M_TALK, 'on');   {noi18n}
  FServer.AddLog(Format(_('Đang đàm thoại với %s – micro máy này đang bật'), [FInfo.Name]));
end;

procedure TSessionThread.TalkStop(const Why: string; Closing: Boolean);
begin
  if FMic <> nil then
  begin
    FMic.StopPump;
    FMic.WaitFor;
    FreeAndNil(FMic);
  end;
  if FVoice <> nil then
  begin
    FVoice.StopPlayer;
    FVoice.WaitFor;
    FreeAndNil(FVoice);
  end;
  if FTalk = 2 then
    FServer.AddLog(Format(_('Đã kết thúc đàm thoại với %s'), [FInfo.Name]))
  else if FTalk = 1 then
    FServer.AddLog(Format(_('Đã từ chối đàm thoại với %s'), [FInfo.Name]));
  FServer.FLock.Enter;
  FTalk := 0;
  FTalkAnswer := 0;
  FServer.FLock.Leave;
  if (FConn <> nil) and not FConn.Closed then
    FConn.Send(M_TALK, Why);
  if not Closing then   // phiên đang đóng: không mở lại tiếng loa (ffmpeg + WASAPI) chỉ để tắt ngay sau đó
    SetAudio(FAudioReq);
end;

{ luồng phiên: xem giao diện đã trả lời / bấm Kết thúc chưa }
procedure TSessionThread.TalkPoll;
var
  ans: Integer;
begin
  if FTalk = 0 then
    Exit;
  FServer.FLock.Enter;
  ans := FTalkAnswer;
  FTalkAnswer := 0;
  FServer.FLock.Leave;
  if FServer.FOpts.TalkAuto and (FTalk = 1) then
    ans := 1;
  // micro không mở được / ffmpeg dừng (máy không có micro…) → kết thúc, không để giao diện báo "micro đang bật" sai
  if (FTalk = 2) and (FMic <> nil) and FMic.Finished then
  begin
    if FMic.Err <> '' then
      FServer.AddLog(_('Không mở được micro: ') + Copy(Trim(FMic.Err), 1, 200));
    TalkStop('off');   {noi18n}
    Exit;
  end;
  if (ans = 1) and (FTalk = 1) then
    TalkStart
  else if ans = 2 then
    TalkStop(IfThen(FTalk = 1, 'declined', 'off'));   {noi18n}
end;

function TSessionThread.SendAudio(const S: string): Boolean;
begin
  Result := (FConn <> nil) and FConn.Send(M_AUDIO, S);
end;

{ bật / tắt luồng tiếng – chỉ khi chủ máy cho và máy này thu được tiếng; gọi ở luồng phiên }
procedure TSessionThread.SetAudio(On: Boolean);
begin
  On := On and FServer.FOpts.AllowAudio and not FViewer and AudioCaptureAvailable;
  if On and (FAudio <> nil) and FAudio.Finished then
  begin
    FAudio.WaitFor;
    FreeAndNil(FAudio);   // luồng cũ đã dừng (ffmpeg / thiết bị lỗi) – mở lại
  end;
  if On and (FAudio = nil) then
    FAudio := TAudioPump.Create(@SendAudio)
  else if not On and (FAudio <> nil) then
  begin
    FAudio.StopPump;
    FAudio.WaitFor;
    FreeAndNil(FAudio);
  end;
end;

function JsonStr(const S: string): string;
begin
  Result := '"' + StringToJSONString(S) + '"';
end;

procedure TSessionThread.Execute;
var
  info: THandshakeInfo;
  err, p, proof, proof2, scr, acc: string;
  t: Byte;
  retry, i, k: Integer;
  okSess, okFixed, autoIn, permsNow: Boolean;
  waitStart: QWord;
  lst: TMonitorList;
  cn: Integer;
  chatL: TStringList;
  capAu, wol: string;
begin
  chatL := nil;
  try
    SockSetBlocking(FSock);
    SockSetTimeout(FSock, 15000);
    TuneSocket(FSock, 256 * 1024);   // bộ đệm gửi nhỏ – mạng chậm thì ffmpeg chờ, không dồn hình cũ
    FConn := TSecConn.Create(TSocketStream.Create(FSock), FInfo.Addr);
    if not HostHandshake(FConn, FServer.FId, FServer.FOpts.Name, info, err) then
    begin
      FServer.AddLog(Format(_('%s: bắt tay thất bại (%s)'), [FInfo.Addr, err + ' / ' + IntToStr(FConn.LastErr)]));
      Exit;
    end;
    FServer.FLock.Enter;
    FInfo.Name := PeerLabel(info.PeerName);
    FServer.FLock.Leave;
    FConn.MaxFrameIn := 4096;   // trước khi xác thực: M_AUTH chỉ vài trăm byte – không cấp 8 MB cho người lạ
    if not FConn.Recv(t, p) or (t <> M_AUTH) or (Length(p) < 33) then
      Exit;
    if FServer.IsBlocked(FailKey(FInfo.Addr), retry) then
    begin
      FResult := 'blocked';   {noi18n}
      FConn.Send(M_AUTH_RESULT, Format('{"ok":false,"err":"blocked","retry":%d}', [retry]));   {noi18n}
      FServer.AddLog(Format(_('%s: đang bị khoá vì nhập sai mật khẩu nhiều lần'), [FInfo.Addr]));
      Sleep(500);
      Exit;
    end;
    proof := Copy(p, 1, 32);
    proof2 := Copy(p, 34, 32);
    if Length(proof2) <> 32 then
      proof2 := '';
    FInfo.ViewOnly := (Ord(p[33]) and 1) <> 0;
    FServer.FLock.Enter;
    try
      // bằng chứng 1: mật khẩu như đã gõ · bằng chứng 2 (nếu có): chữ thường – mật khẩu một lần không phân biệt hoa thường
      okSess := (FServer.FSessKey <> '') and (SameBytes(proof, AuthProof(FServer.FSessKey, info.Transcript)) or
        ((proof2 <> '') and SameBytes(proof2, AuthProof(FServer.FSessKey, info.Transcript))));
      okFixed := (FServer.FFixedKey <> '') and SameBytes(proof, AuthProof(FServer.FFixedKey, info.Transcript));
      autoIn := FServer.FOpts.AutoAccept or (okFixed and FServer.FOpts.Unattended);
      FInfo.Control := FServer.FOpts.AllowControl;
      FInfo.Clipboard := FServer.FOpts.AllowClipboard;
      // mã tham gia trình chiếu: chỉ xem, vào thẳng (chủ máy đã chủ động trình chiếu)
      if not (okSess or okFixed) and (FServer.FPresentKey <> '') and (SameBytes(proof, AuthProof(FServer.FPresentKey, info.Transcript)) or
        ((proof2 <> '') and SameBytes(proof2, AuthProof(FServer.FPresentKey, info.Transcript)))) then
      begin
        FViewer := True;
        FInfo.Viewer := True;
        FInfo.ViewOnly := True;
        FInfo.Control := False;
        FInfo.Clipboard := False;
        autoIn := True;
      end;
    finally
      FServer.FLock.Leave;
    end;
    if not (okSess or okFixed or FViewer) then
    begin
      // hai bằng chứng (như gõ + chữ thường) = hai lần đoán → tính hai lần sai
      FServer.RecordFail(FailKey(FInfo.Addr));
      if proof2 <> '' then
        FServer.RecordFail(FailKey(FInfo.Addr));
      FResult := 'password';   {noi18n}
      FServer.AddLog(Format(_('%s (%s): sai mật khẩu'), [FInfo.Addr, FInfo.Name]));
      Sleep(800);   // làm chậm dò mật khẩu
      if FServer.RecentFails >= 10 then
        Sleep(4000);   // nhiều địa chỉ cùng dò (đổi IP liên tục) – chậm hẳn lại, vẫn giữ chỗ nên không mở thêm được
      FConn.Send(M_AUTH_RESULT, '{"ok":false,"err":"password"}');   {noi18n}
      Sleep(200);
      Exit;
    end;
    // chỉ mật khẩu thật (một lần / cố định) mới xoá đếm sai – mã tham gia trình chiếu được phát cho nhiều người xem,
    // nếu cũng xoá thì kẻ dò chen một lần vào xem giữa các lần đoán là vô hiệu khoá dò mật khẩu
    if okSess or okFixed then
      FServer.ClearFail(FInfo.Addr);
    if not autoIn then
    begin
      FConn.Send(M_AUTH_RESULT, Format('{"ok":true,"wait":true,"fixed":%s}', [BoolToStr(okFixed and not okSess, 'true', 'false')]));   {noi18n}
      FServer.FLock.Enter;
      FInfo.State := ssWaiting;
      FServer.FLock.Leave;
      FServer.AddLog(Format(_('%s (%s) xin điều khiển máy này – chờ chấp nhận'), [FInfo.Name, FInfo.Addr]));
      waitStart := GetTickCount64;
      while (FDecided = 0) and not FKick and not Terminated and (GetTickCount64 - waitStart < 60000) do
        Sleep(100);
      if FDecided <> 1 then
      begin
        FResult := 'denied';   {noi18n}
        FConn.Send(M_BYE, 'denied');   {noi18n}
        FServer.AddLog(Format(_('%s (%s): không được chấp nhận'), [FInfo.Name, FInfo.Addr]));
        Sleep(200);
        Exit;
      end;
    end
    else
      FConn.Send(M_AUTH_RESULT, Format('{"ok":true,"wait":false,"fixed":%s}', [BoolToStr(okFixed and not okSess, 'true', 'false')]));   {noi18n}
    // vào phiên
    lst := ListMonitors;
    FScreens := lst;
    scr := '';
    for i := 0 to High(lst) do
    begin
      if scr <> '' then
        scr := scr + ',';
      scr := scr + Format('{"x":%d,"y":%d,"w":%d,"h":%d,"primary":%s}',
        [lst[i].X, lst[i].Y, lst[i].W, lst[i].H, BoolToStr(lst[i].Primary, 'true', 'false')]);   {noi18n}
    end;
    // pactl / COM – không chạy khi đang giữ khoá máy chủ
    if not FViewer and FServer.FOpts.AllowAudio and AudioCaptureAvailable then capAu := ',audio' else capAu := '';   {noi18n}
    // MAC của máy này cho Wake-on-LAN – chỉ người đã vào được (không gửi người xem trình chiếu)
    if FViewer then wol := '' else wol := LocalWakeSpec;
    if not FViewer then capAu := capAu + ',talk';   {noi18n}
    FServer.FLock.Enter;
    FInfo.State := ssActive;
    FConn.MaxFrameIn := 0;
    FInfo.Started := Now;
    acc := Format('{"name":%s,"os":"%s","ver":"%s","screens":[%s],"control":%s,"clipboard":%s,"caps":"%s","wol":"%s"}',
      [JsonStr(FServer.FOpts.Name), OSName, AppVersion, scr, BoolToStr(FInfo.Control and not FInfo.ViewOnly, 'true', 'false'),
       BoolToStr(FInfo.Clipboard, 'true', 'false'), IfThen(FViewer, 'present', HostCaps + capAu), wol]);   {noi18n}
    FServer.FLock.Leave;
    if FViewer then FResult := 'viewer' else FResult := 'ok';   {noi18n}
    if not FConn.Send(M_ACCEPT, acc) then
      Exit;
    if FViewer then
    begin
      FServer.AddLog(Format(_('%s (%s) đang xem trình chiếu'), [FInfo.Name, FInfo.Addr]));
      FServer.FLock.Enter;
      if FServer.FShare <> nil then
        FServer.FShare.Subscribe(FConn);
      FServer.FLock.Leave;
    end
    else
    begin
      FServer.AddLog(Format(_('%s (%s) đang xem / điều khiển máy này'), [FInfo.Name, FInfo.Addr]));
      StartPump;
    end;
    SockSetTimeout(FSock, 20000);   // máy kia gửi ping mỗi 2 giây
    FLastTick := GetTickCount64;
    while not FKick and not Terminated do
    begin
      if not FConn.Recv(t, p) then
        Break;
      case t of
        M_INPUT: HandleInput(p);
        M_FILE_OFFER, M_FILE_DATA, M_FILE_END, M_FILE_ACK, M_FILE_LIST, M_FILE_GET, M_FILE_OP, M_FILE_TREE: HandleFile(t, p);
        M_CONFIG: HandleConfig(p);
        M_PING: FConn.Send(M_PONG, p);
        M_CLIP:
          if FInfo.Clipboard and (Length(p) <= 1024 * 1024) then
          begin
            FServer.FLock.Enter;
            FServer.FClipIn.Clear;   // chỉ giữ bản mới nhất (PopClip dùng bản cuối) – CLI / dịch vụ không ai lấy thì không phình mãi
            FServer.FClipIn.Add(p);
            FServer.FLock.Leave;
          end;
        M_VOICE:
          // giọng máy kia: chỉ phát khi đang đàm thoại (người dùng máy này đã đồng ý)
          if (FTalk = 2) and (p <> '') and (Length(p) <= 64 * 1024) then
          begin
            if IsAudioStreamStart(p) and AudioRestartAllowed(FVoiceAt) then
            begin
              if FVoice <> nil then
              begin
                FVoice.StopPlayer;
                FVoice.WaitFor;
                FreeAndNil(FVoice);
              end;
              FVoice := TAudioPlayer.Create;
            end;
            if FVoice <> nil then
              FVoice.Feed(p);
          end;
        M_CHAT:
          if not FViewer and (p <> '') and (Length(p) <= 4096) then
            FServer.AddChat(FInfo.Id, FInfo.Name, p, False);
        M_BYE: Break;
      end;
      TalkPoll;
      // chủ máy vừa đổi quyền (SetPerms) – báo máy kia
      FServer.FLock.Enter;
      permsNow := FPermsDirty;
      FPermsDirty := False;
      FServer.FLock.Leave;
      if permsNow then
        SendPerms;
      // chủ máy vừa bỏ tích "Cho … nghe âm thanh" → dừng ngay
      if (FAudio <> nil) and not FServer.FOpts.AllowAudio then
        SetAudio(False);
      // tin nhắn chủ máy gõ (giao diện) – gửi ở luồng phiên, không gửi khi đang giữ khoá máy chủ
      FServer.FLock.Enter;
      try
        cn := FOutChat.Count;
        if cn > 0 then
        begin
          chatL := TStringList.Create;
          chatL.Assign(FOutChat);
          FOutChat.Clear;
        end;
      finally
        FServer.FLock.Leave;
      end;
      if cn > 0 then
      try
        for k := 0 to chatL.Count - 1 do
          FConn.Send(M_CHAT, chatL[k]);
      finally
        FreeAndNil(chatL);
      end;
      if GetTickCount64 - FLastTick >= 1000 then
      begin
        FServer.FLock.Enter;
        FInfo.Kbps := Round((FConn.BytesOut - FLastBytes) * 8 / (GetTickCount64 - FLastTick));
        FServer.FLock.Leave;
        FLastBytes := FConn.BytesOut;
        FLastTick := GetTickCount64;
      end;
    end;
    FServer.AddLog(Format(_('%s (%s) đã ngắt kết nối'), [FInfo.Name, FInfo.Addr]));
  finally
    if FConn <> nil then
      FConn.Close;   // cắt trước: luồng gửi hình / tệp đang kẹt vì máy kia mất mạng được gỡ ra ngay, không phải chờ
    if FViewer then
    begin
      FServer.FLock.Enter;
      if FServer.FShare <> nil then
        FServer.FShare.Unsubscribe(FConn);
      FServer.FLock.Leave;
    end
    else
      InjectReleaseAll;
    if FTalk <> 0 then
      TalkStop('off', True);   {noi18n}
    SetAudio(False);
    StopPumpWait;
    if FSenders <> nil then
    begin
      for k := 0 to FSenders.Count - 1 do
      begin
        TXferSender(FSenders[k]).Cancel;
        TXferSender(FSenders[k]).WaitFor;
        TXferSender(FSenders[k]).Free;
      end;
      FreeAndNil(FSenders);
    end;
    FreeAndNil(FXfer);
    if FConn <> nil then
      FConn.Close
    else
      CloseSocket(FSock);
    if FResult <> '' then
      AppendHistory(FInfo.Started, Now, FInfo.Name, FInfo.Addr, FResult);
    FServer.FLock.Enter;
    FInfo.State := ssClosed;
    FServer.FLock.Leave;
  end;
end;

function TSessionThread.SendMsg(T: Byte; const P: string): Boolean;
begin
  Result := (FConn <> nil) and FConn.Send(T, P);
end;

function JsonPath(const P: string; const Key: string = 'path'): string;
var
  d: TJSONData;
begin
  Result := '';
  try
    d := GetJSON(AsUtf8(P));
    try
      if d is TJSONObject then
        Result := TJSONObject(d).Get(Key, '');
    finally
      d.Free;
    end;
  except
  end;
end;

{ truyền tệp (tdk_xfer) – chỉ khi phiên đang có quyền điều khiển (kiểm ở máy này với từng tin) }
procedure TSessionThread.HandleFile(T: Byte; const P: string);
var
  jobs: TXferJobs;
  k: Integer;
  op: string;
  done, trashed: Boolean;
  id: LongWord;
  err, path, root, req: string;
  d: TJSONData;
  ok: Boolean;
  snd: TXferSender;
begin
  ok := FInfo.Control and not FInfo.ViewOnly;
  if FXfer = nil then
  begin
    FXfer := TXferBook.Create(DefaultRecvDir(ServiceAgentMode));
    // máy kia chọn thư mục đích (cửa sổ Tệp hai cột); dịch vụ (LocalSystem) chỉ trong Public
    if ServiceAgentMode then
      FXfer.SetAnyDir(ExtractFileDir(ExtractFileDir(ExcludeTrailingPathDelimiter(DefaultRecvDir(True)))))
    else
      FXfer.SetAnyDir('');
  end;
  // chế độ dịch vụ chạy bằng LocalSystem → chỉ cho duyệt / lấy tệp trong thư mục Public (không vượt quyền người dùng)
  root := '';
  if ServiceAgentMode then
    root := ExtractFileDir(ExtractFileDir(ExcludeTrailingPathDelimiter(DefaultRecvDir(True))));
  case T of
    M_FILE_OFFER:
      if not ok then
        FConn.Send(M_FILE_ACK, '{"id":0,"ok":false,"err":"perm"}')   {noi18n}
      else if not FXfer.OnOffer(P, id, err) then
        FConn.Send(M_FILE_ACK, Format('{"id":%d,"ok":false,"err":%s}', [id, JsonStr(err)]));   {noi18n}
    M_FILE_DATA:
      if ok then
        FXfer.OnData(P);
    M_FILE_END:
      if FXfer.OnEnd(P, id, path, err) then
      begin
        FConn.Send(M_FILE_ACK, Format('{"id":%d,"ok":true,"path":%s}', [id, JsonStr(path)]));   {noi18n}
        FServer.AddLog(Format(_('Nhận tệp từ %s (%s): %s'), [FInfo.Name, FInfo.Addr, path]));
      end
      else if id <> 0 then
        FConn.Send(M_FILE_ACK, Format('{"id":%d,"ok":false,"err":%s}', [id, JsonStr(err)]));   {noi18n}
    M_FILE_ACK:
      try
        d := GetJSON(AsUtf8(P));
        try
          if d is TJSONObject then
            FXfer.Finish(TJSONObject(d).Get('id', Int64(0)), TJSONObject(d).Get('ok', False), TJSONObject(d).Get('err', ''), '');
        finally
          d.Free;
        end;
      except
      end;
    M_FILE_LIST:
      if not ok then
        FConn.Send(M_FILE_LIST, '{"path":"","items":[],"err":"perm"}')   {noi18n}
      else
        FConn.Send(M_FILE_LIST, DirListJson(JsonPath(P), root));
    M_FILE_TREE:
      if not ok then
        FConn.Send(M_FILE_TREE, '{"path":"","files":[],"err":"perm"}')   {noi18n}
      else
        FConn.Send(M_FILE_TREE, TreeListJson(JsonPath(P), root));
    M_FILE_OP:
      begin
        // tạo thư mục / đổi tên / xoá (cửa sổ Tệp); Windows bản thường xoá vào Thùng rác, dịch vụ (LocalSystem) chỉ trong Public
        op := JsonPath(P, 'op');
        req := JsonPath(P);
        if not ok then
          FConn.Send(M_FILE_OP, '{"ok":false,"err":"perm"}')   {noi18n}
        else if op = 'del' then   {noi18n}
          // không cho xoá tệp từ xa (kể cả máy điều khiển bản cũ / dòng lệnh) – chỉ người dùng máy này xoá được
          FConn.Send(M_FILE_OP, Format('{"ok":false,"err":%s,"op":"del","path":%s}', [JsonStr(_('Không cho xoá tệp từ xa – chỉ người dùng máy này xoá được.')), JsonStr(req)]))   {noi18n}
        else
        begin
          done := XferFileOp(op, req, JsonPath(P, 'name'), root, not ServiceAgentMode, err, trashed);
          FConn.Send(M_FILE_OP, Format('{"ok":%s,"err":%s,"op":%s,"path":%s,"trash":%s}', [BoolToStr(done, 'true', 'false'),   {noi18n}
            JsonStr(err), JsonStr(op), JsonStr(req), BoolToStr(trashed, 'true', 'false')]));   {noi18n}
          if done then
            FServer.AddLog(Format(_('%s (%s) – tệp: %s %s'), [FInfo.Name, FInfo.Addr, op, req]));
        end;
      end;
    M_FILE_GET:
      begin
        req := ExcludeTrailingPathDelimiter(JsonPath(P));
        if not ok or (req = '') or not (FileExists(req) or DirectoryExists(req)) or
          not InRoot(req, root) then   // dịch vụ: chỉ trong Public, từ chối cả junction / symlink bên trong (không chỉ so chữ)
        begin
          FConn.Send(M_ERROR, _('Không lấy được tệp này.'));
          Exit;
        end;
        // tệp hoặc cả thư mục; "dir" = thư mục đích bên máy kia (nó tự kiểm), gửi trả nguyên trong OFFER
        jobs := nil;
        XferCollect(FXfer, req, JsonPath(P, 'dir'), $80000000, jobs);   // tách dãy số với tệp máy kia gửi sang
        if Length(jobs) = 0 then
        begin
          FConn.Send(M_ERROR, _('Thư mục trống.'));
          Exit;
        end;
        if FSenders = nil then
          FSenders := TList.Create;
        // dọn luồng gửi đã xong (lấy về nhiều lần trong một phiên không dồn luồng)
        for k := FSenders.Count - 1 downto 0 do
          if TXferSender(FSenders[k]).Finished then
          begin
            TXferSender(FSenders[k]).Free;
            FSenders.Delete(k);
          end;
        snd := TXferSender.CreateJobs(FXfer, @SendMsg, jobs);
        FSenders.Add(snd);
        FServer.AddLog(Format(_('%s (%s) lấy tệp: %s'), [FInfo.Name, FInfo.Addr, req]));
      end;
  end;
end;

{ ---------------- trình chiếu cho nhiều người xem (SHARE › Trình chiếu) ---------------- }

{ vị trí bắt đầu SPS (NAL 7) trong đoạn H.264 Annex B – người xem mới bắt đầu từ đây (repeat-headers: SPS/PPS trước mỗi khung khoá) }
function FindSps(const S: string): Integer;
var
  i: Integer;
begin
  for i := 1 to Length(S) - 3 do
    if (S[i] = #0) and (S[i + 1] = #0) and (S[i + 2] = #1) and ((Ord(S[i + 3]) and $1F) = 7) then
    begin
      if (i > 1) and (S[i - 1] = #0) then
        Exit(i - 1);
      Exit(i);
    end;
  Result := 0;
end;

constructor TShareViewer.Create(AConn: TSecConn);
begin
  FConn := AConn;
  FLock := SyncObjs.TCriticalSection.Create;
  FEv := TEvent.Create(nil, False, False, '');
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TShareViewer.Destroy;
begin
  Terminate;
  FEv.SetEvent;
  WaitFor;
  FEv.Free;
  FLock.Free;
  inherited Destroy;
end;

procedure TShareViewer.Put(T: Byte; const P: string);
begin
  FLock.Enter;
  try
    SetLength(FQ, Length(FQ) + 1);
    FQ[High(FQ)].T := T;
    FQ[High(FQ)].P := P;
    Inc(FBytes, Length(P));
  finally
    FLock.Leave;
  end;
  FEv.SetEvent;
end;

procedure TShareViewer.Restart(const VStart: string);
begin
  FLock.Enter;
  FQ := nil;
  FBytes := 0;
  FSynced := False;
  FLock.Leave;
  Put(M_VIDEO_START, VStart);
end;

procedure TShareViewer.Feed(const S: string);
var
  off: Integer;
  lag: Boolean;
begin
  FLock.Enter;
  lag := FBytes > 4 * 1024 * 1024;
  if lag then
  begin
    // mạng người xem chậm: bỏ phần chưa gửi, bắt lại ở khung khoá sau (không làm chậm người khác)
    FQ := nil;
    FBytes := 0;
    FSynced := False;
  end;
  if not FSynced then
  begin
    off := FindSps(S);
    if off = 0 then
    begin
      FLock.Leave;
      Exit;
    end;
    FSynced := True;
    FLock.Leave;
    Put(M_VIDEO, Copy(S, off, MaxInt));
    Exit;
  end;
  FLock.Leave;
  Put(M_VIDEO, S);
end;

procedure TShareViewer.Execute;
var
  q: array of THostOutMsg;
  i: Integer;
begin
  while not Terminated do
  begin
    FEv.WaitFor(200);
    FLock.Enter;
    q := FQ;
    FQ := nil;
    FBytes := 0;
    FLock.Leave;
    for i := 0 to High(q) do
      if Terminated or not FConn.Send(q[i].T, q[i].P) then
      begin
        FDead := True;
        Break;
      end;
    if FDead then
      Break;
  end;
end;

constructor TSharePump.Create(const R: TCapRect; AFps, AQuality, AScreen, AMaxW: Integer);
begin
  FViewers := TList.Create;
  FVLock := SyncObjs.TCriticalSection.Create;
  inherited Create(nil, R, AFps, AQuality, AMaxW, AScreen);
end;

destructor TSharePump.Destroy;
var
  i: Integer;
begin
  for i := 0 to FViewers.Count - 1 do
    TShareViewer(FViewers[i]).Free;
  FViewers.Free;
  FVLock.Free;
  inherited Destroy;
end;

function TSharePump.Alive: Boolean;
begin
  Result := True;
end;

function TSharePump.EmitStart(const J: string): Boolean;
var
  i: Integer;
begin
  FVLock.Enter;
  try
    FVStart := J;
    for i := 0 to FViewers.Count - 1 do
      TShareViewer(FViewers[i]).Restart(J);
  finally
    FVLock.Leave;
  end;
  Result := True;
end;

function TSharePump.EmitVideo(const S: string): Boolean;
var
  i: Integer;
begin
  FVLock.Enter;
  try
    for i := 0 to FViewers.Count - 1 do
      TShareViewer(FViewers[i]).Feed(S);
  finally
    FVLock.Leave;
  end;
  Result := True;
end;

procedure TSharePump.EmitError(const M: string);
var
  i: Integer;
begin
  FVLock.Enter;
  try
    for i := 0 to FViewers.Count - 1 do
      TShareViewer(FViewers[i]).Put(M_ERROR, M);
  finally
    FVLock.Leave;
  end;
end;

procedure TSharePump.Subscribe(AConn: TSecConn);
var
  v: TShareViewer;
begin
  v := TShareViewer.Create(AConn);
  FVLock.Enter;
  try
    if FVStart <> '' then
      v.Restart(FVStart);
    FViewers.Add(v);
  finally
    FVLock.Leave;
  end;
end;

procedure TSharePump.Unsubscribe(AConn: TSecConn);
var
  i: Integer;
  v: TShareViewer;
begin
  v := nil;
  FVLock.Enter;
  try
    for i := FViewers.Count - 1 downto 0 do
      if TShareViewer(FViewers[i]).FConn = AConn then
      begin
        v := TShareViewer(FViewers[i]);
        FViewers.Delete(i);
      end;
  finally
    FVLock.Leave;
  end;
  v.Free;
end;

function TSharePump.ViewerCount: Integer;
begin
  FVLock.Enter;
  Result := FViewers.Count;
  FVLock.Leave;
end;

{ ---------------- THostServer: trình chiếu ---------------- }

function THostServer.StartPresent(const Code: string; Screen, Quality: Integer; out Err: string; ForTv: Boolean): Boolean;
var
  lst: TMonitorList;
  e: string;
  mw: Integer;
begin
  Result := False;
  Err := '';
  if not FRunning then
  begin
    Err := _('Bật nhận kết nối trước khi trình chiếu.');
    Exit;
  end;
  if Length(Trim(Code)) < 4 then
  begin
    Err := _('Mã tham gia cần ít nhất 4 ký tự.');
    Exit;
  end;
  StopPresent;
  lst := ListMonitors;
  if Length(lst) = 0 then
  begin
    Err := _('Không đọc được màn hình của máy này.');
    Exit;
  end;
  if (Screen < 0) or (Screen > High(lst)) then
    Screen := 0;
  if (FId.Salt = '') and not LoadOrCreateIdentity(FId, e) then
  begin
    Err := e;
    Exit;
  end;
  FLock.Enter;
  FPresentKey := PassKey(LowerCase(Trim(Code)), FId.Salt);
  FLock.Leave;
  // nhiều TV chỉ giải mã được tới 1920×1080: màn hình 16:10 hoặc dọc phải thu nhỏ vừa cả chiều cao
  mw := 1920;
  if ForTv and (lst[Screen].H > 0) then
    mw := Min(mw, Int64(1080) * lst[Screen].W div lst[Screen].H);
  FShare := TSharePump.Create(MonitorRect(lst[Screen]), 20, Quality, Screen, mw);
  AddLog(_('Bắt đầu trình chiếu màn hình này.'));
  Result := True;
end;

procedure THostServer.StopPresent;
var
  i: Integer;
  sp: TSharePump;
begin
  FLock.Enter;
  FPresentKey := '';
  try
    for i := 0 to FSessions.Count - 1 do
      if TSessionThread(FSessions[i]).FViewer then
        TSessionThread(FSessions[i]).Kick;
  finally
    FLock.Leave;
  end;
  if FShare <> nil then
  begin
    // chờ các phiên người xem rời (tự bỏ đăng ký) rồi dừng bộ mã hoá dùng chung
    for i := 1 to 30 do
    begin
      if FShare.ViewerCount = 0 then
        Break;
      Sleep(50);
    end;
    // gỡ FShare khỏi máy chủ dưới khoá trước (phiên người xem bỏ đăng ký dưới khoá) rồi mới dừng, giải phóng
    FLock.Enter;
    sp := FShare;
    FShare := nil;
    FLock.Leave;
    sp.StopPump;
    sp.WaitFor;
    sp.Free;
    AddLog(_('Đã dừng trình chiếu.'));
  end;
end;

function THostServer.Presenting: Boolean;
begin
  Result := FShare <> nil;
end;

function THostServer.ViewerCount: Integer;
begin
  if FShare = nil then
    Result := 0
  else
    Result := FShare.ViewerCount;
end;

{ ---------------- TListenThread ---------------- }

constructor TListenThread.Create(AServer: THostServer; ASock: TSocket);
begin
  FServer := AServer;
  FSock := ASock;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TListenThread.Execute;
var
  addr: TInetSockAddr;
  len: TSockLen;
  c: TSocket;
  s: TSessionThread;
  ip: string;
begin
  while not Terminated do
  begin
    len := SizeOf(addr);
    c := fpaccept(FSock, @addr, @len);
    if Terminated then
    begin
      if c >= 0 then
        CloseSocket(c);
      Break;
    end;
    if c < 0 then
    begin
      Sleep(50);
      Continue;
    end;
    ip := NetAddrToStr(addr.sin_addr);
    FServer.FLock.Enter;
    try
      try
        FServer.Reap;
        FServer.ReapStale;   // ở đây nữa – luồng tìm máy (UDP) có thể không chạy nếu cổng 47591 bận
        // chưa xác thực: ≤ 3 mỗi địa chỉ; tổng đầy thì cắt kết nối chưa xác thực CŨ NHẤT (không từ chối người mới – vài IP
        // giữ chỗ cũng không chặn được người có mật khẩu)
        FServer.EvictPreAuth;
        if (FServer.FSessions.Count >= IfThen(FServer.FShare <> nil, 60, 8)) or (FServer.PreAuthCount(ip) >= 3) then
        begin
          CloseSocket(c);   // quá nhiều kết nối cùng lúc / một địa chỉ mở nhiều kết nối chưa xác thực
          Continue;
        end;
        Inc(FServer.FNextId);
        s := TSessionThread.Create(FServer, c, ip, FServer.FNextId);
        FServer.FSessions.Add(s);
      except
        // không tạo được luồng (hết tài nguyên…): bỏ kết nối này, vẫn nghe tiếp – không để luồng nghe chết im
        // (giao diện vẫn báo "đang nhận kết nối" mà không ai vào được)
        CloseSocket(c);
      end;
    finally
      FServer.FLock.Leave;
    end;
  end;
end;

{ ---------------- TDiscoveryThread ---------------- }

constructor TDiscoveryThread.Create(AServer: THostServer);
begin
  FServer := AServer;
  FSock := -1;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TDiscoveryThread.StopIt;
begin
  Terminate;
  if FSock >= 0 then
  begin
    fpshutdown(FSock, 2);
    CloseSocket(FSock);
    FSock := -1;
  end;
end;

function Ip4Num(const S: string; out V: LongWord): Boolean;
var
  p: TStringArray;
  i, b: Integer;
begin
  V := 0;
  p := Trim(S).Split(['.']);
  if Length(p) <> 4 then
    Exit(False);
  for i := 0 to 3 do
  begin
    b := StrToIntDef(p[i], -1);
    if (b < 0) or (b > 255) then
      Exit(False);
    V := (V shl 8) or LongWord(b);
  end;
  Result := True;
end;

{ chỉ trả lời gói tìm máy từ mạng nội bộ: dải riêng, link-local, CGNAT / VPN 100.64/10, loopback, hoặc cùng mạng con một card
  máy này – máy lỡ có IP công khai không thành "loa" khuếch đại / lộ tên, ID cho cả Internet }
function LocalSource(Src: LongWord; const Nets: TNetIfs): Boolean;
var
  i, t: Integer;
  a, b, mask: LongWord;
begin
  Result := ((Src shr 24) = 10) or ((Src shr 24) = 127) or ((Src shr 20) = $AC1) or ((Src shr 16) = $C0A8) or
    ((Src shr 16) = $A9FE) or ((Src shr 22) = (100 shl 2) or 1);
  if Result then
    Exit;
  for i := 0 to High(Nets) do
    if Ip4Num(Nets[i].Addr, a) and Ip4Num(Nets[i].Bcast, b) then
    begin
      t := 0;
      while (t < 32) and (((b shr t) and 1) = 1) do
        Inc(t);
      if (t = 0) or (t >= 32) then
        Continue;
      mask := not ((LongWord(1) shl t) - 1);
      if (Src and mask) = (a and mask) then
        Exit(True);
    end;
end;

procedure TDiscoveryThread.Execute;
var
  nets: TNetIfs;
  netsAt: QWord;
  addr, from: TInetSockAddr;
  len: TSockLen;
  buf: array[0..511] of Char;
  n: Integer;
  one: LongInt;
  reply: string;
begin
  FSock := fpsocket(AF_INET, SOCK_DGRAM, 0);
  if FSock < 0 then
    Exit;
  one := 1;
  {$IFNDEF WINDOWS}
  fpsetsockopt(FSock, SOL_SOCKET, SO_REUSEADDR, @one, SizeOf(one));
  {$ENDIF}
  FillChar(addr, SizeOf(addr), 0);
  addr.sin_family := AF_INET;
  addr.sin_port := htons(TDK_DISCOVERY_PORT);
  addr.sin_addr.s_addr := 0;
  if fpbind(FSock, @addr, SizeOf(addr)) <> 0 then
    Exit;   // cổng bận (một phiên khác) – bỏ qua, vẫn nhập IP được
  SockSetTimeout(FSock, 500);
  netsAt := 0;
  while not Terminated do
  begin
    FServer.ReapStale;
    len := SizeOf(from);
    n := fprecvfrom(FSock, @buf, SizeOf(buf), 0, @from, @len);
    if Terminated then
      Break;
    if (n >= 5) and (Copy(string(buf), 1, 5) = 'TDK?1') then
    begin
      if (netsAt = 0) or (GetTickCount64 - netsAt > 60000) then
      begin
        nets := LocalNets;
        netsAt := GetTickCount64;
      end;
      if not LocalSource(ntohl(from.sin_addr.s_addr), nets) then
        Continue;
      FServer.FLock.Enter;
      try
        reply := Format('{"app":"tDesKit","name":%s,"id":"%s","alias":"%s","fp":"%s","port":%d,"os":"%s","ver":"%s","present":%s}',
          [JsonStr(FServer.FOpts.Name), DeviceId(FServer.FId.Pk), FServer.FOpts.Alias, Fingerprint(FServer.FId.Pk),
           FServer.FOpts.Port, OSName, AppVersion, BoolToStr(FServer.FShare <> nil, 'true', 'false')]);   {noi18n}
      finally
        FServer.FLock.Leave;
      end;
      fpsendto(FSock, @reply[1], Length(reply), 0, @from, len);
    end;
  end;
end;

{ ---------------- THostServer ---------------- }

constructor THostServer.Create;
begin
  FLock := SyncObjs.TCriticalSection.Create;
  FSessions := TList.Create;
  FLog := TStringList.Create;
  FClipIn := TStringList.Create;
  FListenSock := -1;
  FOpts := DefaultHostOpts;
end;

destructor THostServer.Destroy;
begin
  Stop;
  FSessions.Free;
  FLog.Free;
  FClipIn.Free;
  FLock.Free;
  inherited Destroy;
end;

function THostServer.Talks: TTalkInfos;
var
  i: Integer;
begin
  Result := nil;
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if (FTalk <> 0) and not Finished then
        begin
          SetLength(Result, Length(Result) + 1);
          Result[High(Result)].SessId := FInfo.Id;
          Result[High(Result)].State := FTalk;
          Result[High(Result)].Peer := FInfo.Name;
        end;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.AnswerTalk(SessId: Integer; Ok: Boolean);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if FInfo.Id = SessId then
          if Ok then FTalkAnswer := 1 else FTalkAnswer := 2;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.AddChat(SessId: Integer; const Who, Text: string; Mine: Boolean);
begin
  FLock.Enter;
  try
    if Length(FChat) >= 2000 then
    begin
      FChat := Copy(FChat, 1000, MaxInt);   // giữ 1000 tin gần nhất; số thứ tự tuyệt đối không đổi
      Inc(FChatBase, 1000);
    end;
    SetLength(FChat, Length(FChat) + 1);
    FChat[High(FChat)].SessId := SessId;
    FChat[High(FChat)].Who := Who;
    FChat[High(FChat)].Text := Text;
    FChat[High(FChat)].Mine := Mine;
    FChat[High(FChat)].At := Now;
  finally
    FLock.Leave;
  end;
end;

function THostServer.ChatCount: Integer;
begin
  FLock.Enter;
  Result := FChatBase + Length(FChat);   // số thứ tự tuyệt đối của tin kế tiếp
  FLock.Leave;
end;

function THostServer.ChatGet(I: Integer): TChatMsg;
begin
  FLock.Enter;
  try
    // I là số thứ tự tuyệt đối; tin đã bị bỏ bớt (I < FChatBase) → bản ghi rỗng (SessId = 0), bên gọi bỏ qua
    if (I >= FChatBase) and (I - FChatBase < Length(FChat)) then
      Result := FChat[I - FChatBase]
    else
      Result := Default(TChatMsg);
  finally
    FLock.Leave;
  end;
end;

function THostServer.SendChat(SessId: Integer; const Text: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  if (Text = '') or (Length(Text) > 4096) then
    Exit;
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if (FInfo.Id = SessId) and (FInfo.State = ssActive) and not FViewer and not Finished then
        begin
          FOutChat.Add(Text);
          Result := True;
        end;
  finally
    FLock.Leave;
  end;
  if Result then
    AddChat(SessId, '', Text, True);
end;

procedure THostServer.AddLog(const S: string);
begin
  FLock.Enter;
  try
    FLog.Add(FormatDateTime('hh:nn:ss', Now) + '  ' + S);
    while FLog.Count > 200 do
      FLog.Delete(0);
  finally
    FLock.Leave;
  end;
end;

function THostServer.PopLog(out S: string): Boolean;
begin
  FLock.Enter;
  try
    Result := FLog.Count > 0;
    if Result then
    begin
      S := FLog[0];
      FLog.Delete(0);
    end;
  finally
    FLock.Leave;
  end;
end;

function THostServer.PopClip(out S: string): Boolean;
begin
  FLock.Enter;
  try
    Result := FClipIn.Count > 0;
    if Result then
    begin
      S := FClipIn[FClipIn.Count - 1];   // chỉ cần bản mới nhất
      FClipIn.Clear;
    end;
  finally
    FLock.Leave;
  end;
end;

{ khoá dò mật khẩu theo IP: "Internet 1.2.3.4", "P2P 1.2.3.4" và "1.2.3.4" là một người }
function FailKey(const Addr: string): string;
var
  i: Integer;
begin
  Result := Trim(Addr);
  i := LastDelimiter(' ', Result);
  if i > 0 then
    Result := Copy(Result, i + 1, MaxInt);
end;

{ số lần sai mật khẩu (mọi địa chỉ) trong 60 giây gần nhất – nhiều nơi cùng dò thì mỗi lần sai chờ lâu hơn }
function THostServer.RecentFails: Integer;
var
  i: Integer;
  t: QWord;
begin
  Result := 0;
  t := GetTickCount64;
  FLock.Enter;
  try
    for i := 0 to High(FFailTicks) do
      if (FFailTicks[i] <> 0) and (t - FFailTicks[i] < 60000) then
        Inc(Result);
  finally
    FLock.Leave;
  end;
end;

function THostServer.IsBlocked(const Addr: string; out RetrySec: Integer): Boolean;
var
  i: Integer;
  now_: QWord;
begin
  Result := False;
  RetrySec := 0;
  now_ := GetTickCount64;
  FLock.Enter;
  try
    for i := 0 to High(FFails) do
      if (FFails[i].Addr = Addr) and (FFails[i].Until_ > now_) then
      begin
        RetrySec := (FFails[i].Until_ - now_) div 1000 + 1;
        Exit(True);
      end;
  finally
    FLock.Leave;
  end;
end;

function THostServer.PreAuthCount(const Addr: string): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to FSessions.Count - 1 do
    with TSessionThread(FSessions[i]) do
      if not Finished and (FInfo.State = ssHandshake) and ((Addr = '') or (FInfo.Addr = Addr)) then
        Inc(Result);
end;

{ quá nhiều kết nối chưa xác thực (≥ 6; trình chiếu ≥ 20) → cắt cái cũ nhất. Gọi khi giữ FLock }
procedure THostServer.EvictPreAuth;
var
  i, k: Integer;
  t: TDateTime;
begin
  if PreAuthCount('') < IfThen(FShare <> nil, 20, 6) then
    Exit;
  k := -1;
  t := 0;
  for i := 0 to FSessions.Count - 1 do
    with TSessionThread(FSessions[i]) do
      if not Finished and (FInfo.State = ssHandshake) and not FStaleCut and ((k < 0) or (FInfo.Started < t)) then
      begin
        k := i;
        t := FInfo.Started;
      end;
  if k >= 0 then
    with TSessionThread(FSessions[k]) do
    begin
      FStaleCut := True;
      fpshutdown(FSock, 2);
    end;
end;

procedure THostServer.ReapStale;
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if not Finished and (FInfo.State = ssHandshake) and ((Now - FInfo.Started) * 86400 > 60) and not FStaleCut then
        begin
          FStaleCut := True;
          fpshutdown(FSock, 2);   // ReadExact trả lỗi → phiên tự kết thúc, đóng socket
        end;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.RecordFail(const Addr: string);
var
  i, k: Integer;
begin
  FLock.Enter;
  try
    FFailTicks[FFailPos] := GetTickCount64;
    FFailPos := (FFailPos + 1) mod Length(FFailTicks);
    k := -1;
    for i := 0 to High(FFails) do
      if FFails[i].Addr = Addr then
        k := i;
    if k < 0 then
    begin
      // quá 500 địa chỉ: chỉ bỏ mục đã hết hạn khoá – không xoá sạch (kẻ xấu nhiều IP sẽ xoá được khoá dò mật khẩu)
      if Length(FFails) > 500 then
        CompactFails;
      SetLength(FFails, Length(FFails) + 1);
      k := High(FFails);
      FFails[k].Addr := Addr;
      FFails[k].Count := 0;
    end;
    Inc(FFails[k].Count);
    if FFails[k].Count >= 5 then
      FFails[k].Until_ := GetTickCount64 + QWord(60000) shl Min(6, FFails[k].Count - 5);   // 1 phút, 2, 4… tối đa ~1 giờ
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.CompactFails;
var
  i, n: Integer;
  now: QWord;
begin
  now := GetTickCount64;
  n := 0;
  for i := 0 to High(FFails) do
    if FFails[i].Until_ > now then   // còn đang bị khoá → giữ
    begin
      FFails[n] := FFails[i];
      Inc(n);
    end;
  SetLength(FFails, n);
  if n > 500 then   // vẫn quá nhiều (đang bị dò dồn dập): giữ 500 mục mới nhất
    FFails := Copy(FFails, n - 500, 500);
end;

procedure THostServer.ClearFail(const Addr: string);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to High(FFails) do
      if FFails[i].Addr = Addr then
      begin
        FFails[i].Count := 0;
        FFails[i].Until_ := 0;
      end;
  finally
    FLock.Leave;
  end;
end;

{ gỡ phiên đã xong (gọi khi đang giữ khoá) }
procedure THostServer.Reap;
var
  i: Integer;
  s: TSessionThread;
begin
  for i := FSessions.Count - 1 downto 0 do
  begin
    s := TSessionThread(FSessions[i]);
    if s.Finished then
    begin
      FSessions.Delete(i);
      s.Free;
    end;
  end;
end;

function THostServer.Start(const AOpts: THostOpts; out Err: string): Boolean;
var
  addr: TInetSockAddr;
  one: LongInt;
begin
  Result := False;
  Err := '';
  if FRunning then
    Stop;
  FOpts := AOpts;
  GHwEnc := AOpts.HwEnc;
  if not LoadOrCreateIdentity(FId, Err) then
    Exit;
  FFixedKey := LoadFixedKey;
  FListenSock := fpsocket(AF_INET, SOCK_STREAM, 0);
  if FListenSock < 0 then
  begin
    Err := _('Không tạo được cổng mạng.');
    Exit;
  end;
  one := 1;
  {$IFNDEF WINDOWS}
  fpsetsockopt(FListenSock, SOL_SOCKET, SO_REUSEADDR, @one, SizeOf(one));
  {$ENDIF}
  FillChar(addr, SizeOf(addr), 0);
  addr.sin_family := AF_INET;
  addr.sin_port := htons(FOpts.Port);
  addr.sin_addr.s_addr := 0;
  if (fpbind(FListenSock, @addr, SizeOf(addr)) <> 0) or (fplisten(FListenSock, 8) <> 0) then
  begin
    Err := Format(_('Cổng %d đang được chương trình khác dùng.'), [FOpts.Port]);
    CloseSocket(FListenSock);
    FListenSock := -1;
    Exit;
  end;
  FListener := TListenThread.Create(Self, FListenSock);
  FDisco := TDiscoveryThread.Create(Self);
  FRunning := True;
  AddLog(Format(_('Bắt đầu nhận kết nối – cổng %d'), [FOpts.Port]));
  RelaySync;
  Result := True;
end;

{ bật / tắt kết nối qua Internet theo FOpts.Relay (khi đang nhận kết nối) }
procedure THostServer.RelaySync;
var
  want: Boolean;
begin
  want := FRunning and FOpts.Relay and (FId.Sk <> '');
  if want and (FRelay = nil) then
  begin
    FRelay := TRelayHost.Create(DeviceId(FId.Pk), FId.Sk, FId.Pk, @AdoptSocket);
    AddLog(_('Bật kết nối qua Internet (máy chủ chuyển tiếp, mã hóa đầu cuối).'));
  end
  else if not want and (FRelay <> nil) then
  begin
    FreeAndNil(FRelay);
    AddLog(_('Tắt kết nối qua Internet.'));
  end;
end;

function THostServer.RelayState(out Err: string): Integer;
begin
  Err := '';
  if FRelay = nil then
    Result := 0
  else
    Result := FRelay.State(Err);
end;

procedure THostServer.AdoptSocket(S: TSocket; const Addr: string);
var
  t: TSessionThread;
begin
  FLock.Enter;
  try
    Reap;
    EvictPreAuth;
    if not FRunning or (FSessions.Count >= IfThen(FShare <> nil, 60, 8)) or (PreAuthCount(Addr) >= 3) then
    begin
      CloseSocket(S);
      Exit;
    end;
    Inc(FNextId);
    t := TSessionThread.Create(Self, S, Addr, FNextId);
    FSessions.Add(t);
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.Stop;
var
  i: Integer;
  L: TList;
begin
  StopPresent;
  FreeAndNil(FRelay);
  if FListener <> nil then
  begin
    FListener.Terminate;
    fpshutdown(FListenSock, 2);
    CloseSocket(FListenSock);
    FListener.WaitFor;
    FreeAndNil(FListener);
    FListenSock := -1;
  end;
  if FDisco <> nil then
  begin
    FDisco.StopIt;
    FDisco.WaitFor;
    FreeAndNil(FDisco);
  end;
  FLock.Enter;
  L := TList.Create;
  try
    for i := 0 to FSessions.Count - 1 do
      L.Add(FSessions[i]);
    FSessions.Clear;
  finally
    FLock.Leave;
  end;
  for i := 0 to L.Count - 1 do
    TSessionThread(L[i]).Kick;
  for i := 0 to L.Count - 1 do
  begin
    TSessionThread(L[i]).WaitFor;
    TSessionThread(L[i]).Free;
  end;
  L.Free;
  if FRunning then
    AddLog(_('Đã dừng nhận kết nối'));
  FRunning := False;
end;

procedure THostServer.SetOpts(const AOpts: THostOpts);
begin
  FLock.Enter;
  try
    FOpts.Name := AOpts.Name;
    FOpts.Alias := NormAlias(AOpts.Alias);
    FOpts.AllowControl := AOpts.AllowControl;
    FOpts.HwEnc := AOpts.HwEnc;
    GHwEnc := AOpts.HwEnc;
    FOpts.AllowClipboard := AOpts.AllowClipboard;
    FOpts.AllowAudio := AOpts.AllowAudio;
    FOpts.Unattended := AOpts.Unattended;
    FOpts.Fps := AOpts.Fps;
    FOpts.Quality := AOpts.Quality;
    FOpts.Relay := AOpts.Relay;
  finally
    FLock.Leave;
  end;
  RelaySync;
end;

procedure THostServer.SetSessionPassword(const P: string);
var
  k, e: string;
begin
  k := '';
  if (P <> '') and ((FId.Salt <> '') or LoadOrCreateIdentity(FId, e)) then
    k := PassKey(LowerCase(Trim(P)), FId.Salt);
  FLock.Enter;
  FSessKey := k;
  FLock.Leave;
end;

procedure THostServer.SetFixedKey(const K: string);
begin
  FLock.Enter;
  FFixedKey := K;
  FLock.Leave;
end;

function THostServer.Sessions: TSessionInfos;
var
  i: Integer;
begin
  Result := nil;
  FLock.Enter;
  try
    Reap;
    for i := 0 to FSessions.Count - 1 do
      if TSessionThread(FSessions[i]).FInfo.State in [ssWaiting, ssActive] then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := TSessionThread(FSessions[i]).FInfo;
      end;
  finally
    FLock.Leave;
  end;
end;

function THostServer.ActiveCount: Integer;
var
  a: TSessionInfos;
  i: Integer;
begin
  Result := 0;
  a := Sessions;
  for i := 0 to High(a) do
    if a[i].State = ssActive then
      Inc(Result);
end;

function THostServer.PendingId: Integer;
var
  i: Integer;
begin
  Result := -1;
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if (FInfo.State = ssWaiting) and (FDecided = 0) then
          Exit(FInfo.Id);
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.Decide(AId: Integer; Accept, Control, Clip: Boolean);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if FInfo.Id = AId then
        begin
          FInfo.Control := Control;
          FInfo.Clipboard := Clip;
          if Accept then
            FDecided := 1
          else
            FDecided := 2;
        end;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.SetPerms(AId: Integer; Control, Clip: Boolean);
var
  i: Integer;
  found: Boolean;
begin
  found := False;
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      if TSessionThread(FSessions[i]).FInfo.Id = AId then
      begin
        found := True;
        TSessionThread(FSessions[i]).FInfo.Control := Control;
        TSessionThread(FSessions[i]).FInfo.Clipboard := Clip;
        // không gửi từ đây: phiên có thể bị Reap (Free) ngay sau khi nhả khoá, và gửi mạng chặn luồng giao diện tới 20 giây khi
        // máy kia nghẽn – luồng phiên tự gửi M_PERMS (quyền đã có hiệu lực ngay ở máy này, kiểm với từng tin)
        TSessionThread(FSessions[i]).FPermsDirty := True;
      end;
  finally
    FLock.Leave;
  end;
  if found and not Control then
    InjectReleaseAll;
end;

procedure THostServer.Kick(AId: Integer);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      if TSessionThread(FSessions[i]).FInfo.Id = AId then
        TSessionThread(FSessions[i]).Kick;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.KickAll;
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      TSessionThread(FSessions[i]).Kick;
  finally
    FLock.Leave;
  end;
end;

procedure THostServer.BroadcastClip(const S: string);
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FSessions.Count - 1 do
      with TSessionThread(FSessions[i]) do
        if (FInfo.State = ssActive) and FInfo.Clipboard and (FPump <> nil) then
          FPump.PostClip(S);   // luồng bơm gửi cùng khung hình kế – không gửi mạng khi đang giữ khoá máy chủ
  finally
    FLock.Leave;
  end;
end;


initialization
  GHistLock := SyncObjs.TCriticalSection.Create;

finalization
  FreeAndNil(GHistLock);

end.

{ tDesKit – máy điều khiển (Client) của Remote Desktop. Không phụ thuộc LCL (giao diện và tDesKit-cli --connect dùng chung).
  - Luồng nhận: bắt tay → so mã nhận diện máy kia với máy đã tin (lần đầu: chờ người dùng so với mã trên máy kia) → mật khẩu →
    chờ chấp nhận → nhận H.264 → đưa vào ffmpeg giải mã ra khung BGRA (TDecoder) – giao diện lấy khung mới nhất theo bộ đếm giờ.
  - Luồng gửi riêng (hàng đợi): chuột / phím / clipboard / ping 2 giây – giao diện không bao giờ chờ mạng; nhiều lần rê chuột
    liền nhau chỉ gửi vị trí cuối.
  - Tìm máy tDesKit trong mạng nội bộ: UDP 47591 (DiscoverHosts). }
unit tdk_client;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, Process, sockets, ssockets, tdk_proto, tdk_capture, tdk_xfer, tdk_relay, tdk_audio, tdk_wol;

type
  TClientState = (csConnecting, csVerify, csAuth, csWaiting, csActive, csClosed);

  { ffmpeg: H.264 (stdin) → khung BGRA (stdout) }
  TDecoder = class
  private
    FProc: TProcess;
    FReader: TThread;
    FLock: TCriticalSection;
    FW, FH: Integer;
    FFrame: TBytes;
    FSeq: Integer;
    FFrames: Integer;
    FErr: string;
    FDead: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    function Start(W, H: Integer; out Err: string): Boolean;
    procedure Stop;
    function Feed(const Data: string): Boolean;
    { chép khung mới nhất nếu khác Seq đang có; False nếu chưa có khung mới }
    function Grab(var Buf: TBytes; var Seq: Integer; out W, H: Integer): Boolean;
    function TakeFrameCount: Integer;
    property Dead: Boolean read FDead;
    property W: Integer read FW;
    property H: Integer read FH;
  end;

  TOutMsg = record
    T: Byte;
    P: string;
  end;

  TRemoteClient = class;

  TClientSender = class(TThread)
  private
    FClient: TRemoteClient;
  protected
    procedure Execute; override;
  public
    constructor Create(AClient: TRemoteClient);
  end;

  TRemoteClient = class(TThread)
  private
    FLock: TCriticalSection;
    FWake: TEvent;
    FConn: TSecConn;
    FSender: TClientSender;
    FQueue: array of TOutMsg;
    FMove: string;            // vị trí chuột cuối chưa gửi
    FState: TClientState;
    FErr, FHostErr: string;
    FTrust: Integer;          // 0 chưa trả lời · 1 tin · 2 không
    FHostFp, FHostId, FHostName, FHostOS, FHostVer, FEnc: string;
    FHostWol: string;   // "mac@quảng bá;…" máy kia gửi trong M_ACCEPT (Wake-on-LAN)
    FScreens: TMonitorList;
    FScreen: Integer;
    FCanControl, FCanClip, FUsedFixed: Boolean;
    FCaps: string;
    FViaRelay: Boolean;
    FViaP2P: Boolean;         // qua Internet nhưng nối thẳng UDP (P2P đục NAT), không qua relay       // đang / sẽ nối qua máy chủ chuyển tiếp (Internet)
    FXfer: TXferBook;
    FSenders: TList;
    FListReply: string;
    FTreeReply: string;
    FTreeNew: Boolean;
    FListNew: Boolean;
    FOpReplies: TStringList;   // trả lời M_FILE_OP chưa đọc
    FDecoder: TDecoder;
    FSave: TFileStream;
    FAudioSave: TFileStream;
    FPlayer: TAudioPlayer;
    FAudioOn: Boolean;
    FAudioBytes: Int64;
    FTalkWant: Boolean;       // người dùng máy này muốn đàm thoại
    FAudioAt, FVoiceAt: QWord;   // lần cuối mở bộ phát mới (giới hạn tần suất)
    FTalkState: Integer;      // 0 không · 1 đang gọi · 2 đang nói chuyện
    FTalkMsg: string;         // on | declined | off – tin M_TALK mới nhất (giao diện đọc rồi xoá)
    FMicPump: TAudioPump;
    FVoicePlayer: TAudioPlayer;
    FVoiceSave: TFileStream;
    FClipIn: string;
    FChatIn: TStringList;   // tin nhắn máy kia gửi, chờ giao diện / CLI đọc
    FHasClip: Boolean;
    FRtt: Integer;
    FKbps, FFps: Integer;
    FStatTick: QWord;
    FStatBytes: Int64;
    FPermsChanged: Boolean;
    FUserStop: Boolean;
    function SendMsg(T: Byte; const P: string): Boolean;
    procedure HandleFile(T: Byte; const P: string);
    procedure SetState(S: TClientState; const E: string = '');
    procedure Push(T: Byte; const P: string);
    function PopOut(out M: TOutMsg): Boolean;
    function OutPending: Boolean;
    procedure ParseAccept(const P: string);
    procedure ParsePerms(const P: string);
    procedure StartVideo(const P: string);
    procedure UpdateStats;
    function ResolveTarget(out Err: string): Boolean;
  protected
    procedure Execute; override;
    procedure HandleAudio(const P: string);
    procedure HandleVoice(const P: string);
    procedure HandleTalk(const P: string);
    procedure StopTalkLocal;
    function SendVoice(const S: string): Boolean;
    procedure StopPlayer;
  public
    Host: string;
    Port: Integer;
    Password: string;
    MyName: string;
    ViewOnly: Boolean;
    Fps, Quality, MaxW: Integer;
    TrustNew: Boolean;        // (dòng lệnh) tin luôn máy mới
    NoRelay: Boolean;         // không thử qua Internet (chỉ LAN)
    NoP2P: Boolean;           // qua Internet nhưng không thử nối thẳng (luôn qua relay)
    RelayOnly: Boolean;       // (kiểm thử) gõ ID → đi thẳng qua máy chủ chuyển tiếp, không tìm trong LAN
    RememberPass: Boolean;    // vào bằng mật khẩu cố định → lưu mã hóa (saved_pass.dat) cho lần sau
    ExpectFp: string;         // (dòng lệnh) mã xác minh 80 bit phải khớp
    ExpectId: string;         // ID 9 số người dùng gõ – khoá máy kia phải khớp (tự xác minh, không hỏi)
    SaveFile: string;         // (dòng lệnh / thử) ghi luồng H.264 nhận được
    AudioSaveFile: string;    // (dòng lệnh / thử) ghi luồng Ogg / Opus nhận được
    NoAudioPlay: Boolean;     // không phát tiếng (dòng lệnh)
    VoiceSaveFile: string;    // (dòng lệnh / thử) ghi giọng máy kia trong đàm thoại
    NoDecode: Boolean;
    constructor Create;
    destructor Destroy; override;
    procedure Go;
    procedure Disconnect;
    { trả lời bước so mã nhận diện (csVerify) }
    procedure AnswerTrust(Ok: Boolean);
    { toạ độ chuẩn hoá 0..65535 trên màn hình đang xem }
    procedure SendMove(NX, NY: Integer);
    procedure SendButton(Btn: Integer; Down: Boolean; NX, NY: Integer);
    procedure SendWheel(DY, DX: Integer);
    procedure SendKey(Vk: Integer; Down: Boolean);
    procedure SendText(const S: string);
    procedure SendReleaseAll;
    { Ctrl+Alt+Del – chỉ khi máy kia có khả năng "sas" (chế độ dịch vụ Windows) }
    procedure SendSAS;
    { khả năng máy kia báo trong M_ACCEPT ("file,svc,sas") }
    function HasCap(const C: string): Boolean;
    { truyền tệp (khả năng "file"): gửi tệp sang máy kia (lưu ở Tải về\tDesKit bên đó) · duyệt thư mục · lấy tệp về RecvDir }
    procedure SendFiles(Paths: TStrings);
    procedure RequestList(const Path: string);
    { đồng bộ (máy kia báo "sync"): xin danh sách mọi tệp dưới Path; PopTree lấy JSON trả về (TreeListJson) }
    procedure RequestTree(const Path: string);
    function PopTree(out Json: string): Boolean;
    { gửi danh sách việc dựng sẵn (XferJobFor) – đồng bộ }
    procedure SendJobs(const Jobs: TXferJobs);
    function XferBook: TXferBook;
    procedure RequestFile(const Path: string);
    { cửa sổ Tệp hai cột: tệp / thư mục (đệ quy) → thư mục RemoteDir bên kia ('' = Tải về\tDesKit bên đó) ·
      lấy tệp / thư mục bên kia → LocalDir máy này ('' = RecvDir). Thư mục đích chỉ dùng khi máy kia báo "fdir" }
    procedure SendItems(Paths: TStrings; const RemoteDir: string);
    procedure RequestItems(Paths: TStrings; const LocalDir: string);
    { thao tác trên máy kia (khả năng "fops"): Op = mkdir (Path = thư mục cha) · ren – không có xoá từ xa (máy kia cũng từ chối);
      trả lời đọc bằng PopOp (JSON {ok, err, op, path}) }
    procedure FileOp(const Op, Path, NewName: string);
    function PopOp(out Json: string): Boolean;
    function PopList(out Json: string): Boolean;
    function Transfers: TXferItems;
    function RecvDir: string;
    procedure SendClip(const S: string);
    { chat (máy kia báo "chat"): gửi một tin ≤ 4 KB; PopChat lấy tin máy kia gửi }
    function SendChat(const S: string): Boolean;
    function PopChat(out S: string): Boolean;
    { máy kia xem được tất cả màn hình một lúc (mục cuối danh sách màn hình) }
    function CanAllScreens: Boolean;
    { tiếng máy kia (máy kia báo "audio"): bật / tắt – tắt thì máy kia thôi gửi; mặc định bật }
    procedure SetAudioOn(On: Boolean);
    function AudioOn: Boolean;
    function CanAudio: Boolean;
    function AudioBytes: Int64;
    { đàm thoại (máy kia báo "talk"): xin / kết thúc; trạng thái 0 không · 1 đang gọi · 2 đang nói; PopTalkMsg: on | declined | off }
    function CanTalk: Boolean;
    procedure SetTalk(On: Boolean);
    function TalkState: Integer;
    function PopTalkMsg(out M: string): Boolean;
    procedure SetScreen(I: Integer);
    procedure SetQuality(Q: Integer);
    procedure SetMaxW(W: Integer);
    procedure SendConfig;
    function State: TClientState;
    function ErrText: string;
    function HostErr: string;
    function Screens: TMonitorList;
    function ScreenIdx: Integer;
    function CanControl: Boolean;
    function CanClip: Boolean;
    function PopClip(out S: string): Boolean;
    function PermsChanged: Boolean;
    function Grab(var Buf: TBytes; var Seq: Integer; out W, H: Integer): Boolean;
    property HostFp: string read FHostFp;
    property UsedFixedPassword: Boolean read FUsedFixed;
    property ViaRelay: Boolean read FViaRelay;
    property ViaP2P: Boolean read FViaP2P;
    property HostId: string read FHostId;
    property Encoder: string read FEnc;
    property HostName: string read FHostName;
    property HostOS: string read FHostOS;
    property RttMs: Integer read FRtt;
    property Kbps: Integer read FKbps;
    property FpsNow: Integer read FFps;
    property UserStopped: Boolean read FUserStop;
  end;

  TFoundHost = record
    Addr, Name, Id, Alias, Fp, OS, Ver: string;
    Port: Integer;
    Present: Boolean;         // máy đang trình chiếu (tShare)
  end;
  TFoundHosts = array of TFoundHost;

{ tìm máy tDesKit đang bật nhận kết nối trong mạng nội bộ (gửi quảng bá UDP, chờ TimeoutMs) }
function DiscoverHosts(TimeoutMs: Integer): TFoundHosts;
{ ngắt ngay và giải phóng ở luồng nền – không để giao diện chờ máy đang nối (TcpConnect / relay có thể mất vài giây) }
procedure FreeClientLater(var C: TRemoteClient);
{ tham số ffmpeg giải mã H.264 → BGRA W×H }
function DecoderArgs(W, H: Integer): TStringArray;

implementation

uses
  {$IFDEF UNIX}Unix,{$ENDIF}
  fpjson, jsonparser, tdk_netif, tdk_sys, tdk_tools, tdk_crypto, tdk_i18n;

function JsonQ(const S: string): string;
begin
  Result := '"' + StringToJSONString(S) + '"';
end;

function LocalMachineName: string;
begin
  {$IFDEF WINDOWS}
  Result := GetEnvironmentVariable('COMPUTERNAME');
  {$ELSE}
  Result := GetHostName;
  {$ENDIF}
end;

function DecoderArgs(W, H: Integer): TStringArray;
begin
  // -loglevel quiet: không ai đọc stderr – lỗi giải mã ghi đầy ống thì ffmpeg đứng, kéo theo luồng nhận
  Result := ['-hide_banner', '-nostdin', '-nostats', '-loglevel', 'quiet', '-fflags', 'nobuffer', '-flags', 'low_delay',
    '-probesize', '32', '-analyzeduration', '0', '-threads', '1', '-f', 'h264', '-i', 'pipe:0',
    '-vf', 'scale=' + IntToStr(W) + ':' + IntToStr(H), '-pix_fmt', 'bgra', '-f', 'rawvideo', 'pipe:1'];   {noi18n}
end;

{ ---------------- TDecoder ---------------- }

type
  TDecodeReader = class(TThread)
  private
    FDec: TDecoder;
  protected
    procedure Execute; override;
  public
    constructor Create(ADec: TDecoder);
  end;

constructor TDecodeReader.Create(ADec: TDecoder);
begin
  FDec := ADec;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TDecodeReader.Execute;
var
  need, got, n: Integer;
  cur: TBytes;
begin
  need := FDec.FW * FDec.FH * 4;
  SetLength(cur, need);
  got := 0;
  while not Terminated do
  begin
    try
      n := FDec.FProc.Output.Read(cur[got], need - got);
    except
      n := 0;
    end;
    if n <= 0 then
      Break;
    Inc(got, n);
    if got = need then
    begin
      FDec.FLock.Enter;
      try
        if Length(FDec.FFrame) <> need then
          SetLength(FDec.FFrame, need);
        Move(cur[0], FDec.FFrame[0], need);
        Inc(FDec.FSeq);
        Inc(FDec.FFrames);
      finally
        FDec.FLock.Leave;
      end;
      got := 0;
    end;
  end;
  FDec.FDead := True;
end;

constructor TDecoder.Create;
begin
  FLock := TCriticalSection.Create;
end;

destructor TDecoder.Destroy;
begin
  Stop;
  FLock.Free;
  inherited Destroy;
end;

function TDecoder.Start(W, H: Integer; out Err: string): Boolean;
var
  a: TStringArray;
  i: Integer;
begin
  Stop;
  Result := False;
  Err := '';
  FDead := False;
  if (W < 2) or (H < 2) or (W > 8192) or (H > 8192) then
  begin
    Err := 'size';   {noi18n}
    Exit;
  end;
  if FFmpegExe = '' then
  begin
    Err := _('Chưa có ffmpeg trên máy này.');
    Exit;
  end;
  FLock.Enter;
  FW := W;
  FH := H;
  FFrame := nil;   // khung cỡ cũ không được vẽ với cỡ mới
  FLock.Leave;
  a := DecoderArgs(W, H);
  FProc := TProcess.Create(nil);
  FProc.Executable := FFmpegExe;
  for i := 0 to High(a) do
    FProc.Parameters.Add(a[i]);
  FProc.Options := [poUsePipes, poNoConsole];
  FProc.ShowWindow := swoHIDE;
  FProc.PipeBufferSize := 1 shl 20;   // Windows mặc định 1 KB – khung BGRA vài MB phải đọc hàng nghìn lần
  try
    FProc.Execute;
  except
    on E: Exception do
    begin
      Err := E.Message;
      FreeAndNil(FProc);
      Exit;
    end;
  end;
  FReader := TDecodeReader.Create(Self);
  Result := True;
end;

procedure TDecoder.Stop;
begin
  if FProc = nil then
    Exit;
  try
    FProc.CloseInput;
  except
  end;
  try
    if FProc.Running then
      FProc.Terminate(0);
  except
  end;
  if FReader <> nil then
  begin
    FReader.Terminate;
    FReader.WaitFor;
    FreeAndNil(FReader);
  end;
  FreeAndNil(FProc);
  FDead := True;
end;

function TDecoder.Feed(const Data: string): Boolean;
var
  sent, n: Integer;
begin
  Result := False;
  if (FProc = nil) or FDead or (Data = '') then
    Exit;
  sent := 0;
  try
    while sent < Length(Data) do
    begin
      n := FProc.Input.Write(Data[sent + 1], Length(Data) - sent);
      if n <= 0 then
        Exit;
      Inc(sent, n);
    end;
    Result := True;
  except
    FDead := True;
  end;
end;

function TDecoder.Grab(var Buf: TBytes; var Seq: Integer; out W, H: Integer): Boolean;
begin
  Result := False;
  W := FW;
  H := FH;
  FLock.Enter;
  try
    if (FSeq = Seq) or (Length(FFrame) = 0) then
      Exit;
    if Length(Buf) <> Length(FFrame) then
      SetLength(Buf, Length(FFrame));
    Move(FFrame[0], Buf[0], Length(FFrame));
    Seq := FSeq;
    Result := True;
  finally
    FLock.Leave;
  end;
end;

function TDecoder.TakeFrameCount: Integer;
begin
  FLock.Enter;
  Result := FFrames;
  FFrames := 0;
  FLock.Leave;
end;

{ ---------------- TClientSender ---------------- }

constructor TClientSender.Create(AClient: TRemoteClient);
begin
  FClient := AClient;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TClientSender.Execute;
var
  m: TOutMsg;
  lastPing: QWord;
  ts: QWord;
  s: string;
  i: Integer;
begin
  lastPing := 0;
  while not Terminated do
  begin
    FClient.FWake.WaitFor(200);
    FClient.FWake.ResetEvent;
    if Terminated or (FClient.FConn = nil) or FClient.FConn.Closed then
      Break;
    while FClient.PopOut(m) do
      if not FClient.FConn.Send(m.T, m.P) then
        Exit;
    // đang gọi đàm thoại: ping dày hơn – máy kia xem câu trả lời (Nghe máy / Từ chối) sau mỗi tin nhận được
    if (FClient.FState = csActive) and ((GetTickCount64 - lastPing >= 2000) or
      ((FClient.FTalkState = 1) and (GetTickCount64 - lastPing >= 250))) then
    begin
      lastPing := GetTickCount64;
      ts := lastPing;
      SetLength(s, 8);
      for i := 0 to 7 do
        s[i + 1] := Chr((ts shr (8 * i)) and $FF);
      FClient.FConn.Send(M_PING, s);
    end;
  end;
end;

{ ---------------- TRemoteClient ---------------- }

constructor TRemoteClient.Create;
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FLock := TCriticalSection.Create;
  FChatIn := TStringList.Create;
  FAudioOn := True;
  FWake := TEvent.Create(nil, True, False, '');
  Port := TDK_PORT;
  Fps := 30;
  Quality := 1;
  MaxW := 1920;
  MyName := LocalMachineName;
  RememberPass := True;
  FCanControl := False;
  FRtt := -1;
end;

destructor TRemoteClient.Destroy;
var
  i: Integer;
begin
  Disconnect;
  if not Finished and not Suspended then
    WaitFor;
  if FSenders <> nil then
    for i := 0 to FSenders.Count - 1 do
    begin
      TXferSender(FSenders[i]).Cancel;
      TXferSender(FSenders[i]).WaitFor;
      TXferSender(FSenders[i]).Free;
    end;
  FreeAndNil(FSenders);
  FreeAndNil(FXfer);
  FreeAndNil(FOpReplies);
  FreeAndNil(FDecoder);
  FreeAndNil(FSave);
  FreeAndNil(FConn);
  FWake.Free;
  FLock.Free;
  FChatIn.Free;
  inherited Destroy;
end;

procedure TRemoteClient.Go;
begin
  Start;
end;

procedure TRemoteClient.Disconnect;
begin
  FUserStop := True;
  FLock.Enter;
  try
    if FTrust = 0 then
      FTrust := 2;
  finally
    FLock.Leave;
  end;
  if (FConn <> nil) and not FConn.Closed and (FState = csActive) then
    FConn.TrySend(M_BYE, 'bye');   {noi18n}
  if FConn <> nil then
    FConn.Close;
  FWake.SetEvent;
end;

procedure TRemoteClient.AnswerTrust(Ok: Boolean);
begin
  FLock.Enter;
  if Ok then
    FTrust := 1
  else
    FTrust := 2;
  FLock.Leave;
end;

procedure TRemoteClient.SetState(S: TClientState; const E: string);
begin
  FLock.Enter;
  try
    FState := S;
    if E <> '' then
      FErr := E;
  finally
    FLock.Leave;
  end;
end;

function TRemoteClient.State: TClientState;
begin
  FLock.Enter;
  Result := FState;
  FLock.Leave;
end;

function TRemoteClient.ErrText: string;
begin
  FLock.Enter;
  Result := FErr;
  FLock.Leave;
end;

function TRemoteClient.HostErr: string;
begin
  FLock.Enter;
  Result := FHostErr;
  FHostErr := '';
  FLock.Leave;
end;

function TRemoteClient.Screens: TMonitorList;
begin
  FLock.Enter;
  Result := Copy(FScreens);
  FLock.Leave;
end;

function TRemoteClient.ScreenIdx: Integer;
begin
  FLock.Enter;
  Result := FScreen;
  FLock.Leave;
end;

function TRemoteClient.CanControl: Boolean;
begin
  FLock.Enter;
  Result := FCanControl and not ViewOnly;
  FLock.Leave;
end;

function TRemoteClient.CanClip: Boolean;
begin
  FLock.Enter;
  Result := FCanClip;
  FLock.Leave;
end;

function TRemoteClient.PermsChanged: Boolean;
begin
  FLock.Enter;
  Result := FPermsChanged;
  FPermsChanged := False;
  FLock.Leave;
end;

function TRemoteClient.SendChat(const S: string): Boolean;
begin
  Result := HasCap('chat') and (S <> '') and (Length(S) <= 4096) and (State = csActive);   {noi18n}
  if Result then
    Push(M_CHAT, S);
end;

function TRemoteClient.PopChat(out S: string): Boolean;
begin
  FLock.Enter;
  try
    Result := FChatIn.Count > 0;
    if Result then
    begin
      S := FChatIn[0];
      FChatIn.Delete(0);
    end;
  finally
    FLock.Leave;
  end;
end;

function TRemoteClient.CanAudio: Boolean;
begin
  Result := HasCap('audio');   {noi18n}
end;

function TRemoteClient.AudioOn: Boolean;
begin
  Result := FAudioOn;
end;

function TRemoteClient.AudioBytes: Int64;
begin
  Result := FAudioBytes;
end;

procedure TRemoteClient.SetAudioOn(On: Boolean);
begin
  FAudioOn := On;
  if State = csActive then
    SendConfig;   // tắt: máy kia dừng thu; luồng nhận tự dừng phát khi thấy FAudioOn = False
end;

function TRemoteClient.CanTalk: Boolean;
begin
  Result := HasCap('talk');   {noi18n}
end;

function TRemoteClient.TalkState: Integer;
begin
  Result := FTalkState;
end;

function TRemoteClient.PopTalkMsg(out M: string): Boolean;
begin
  FLock.Enter;
  M := FTalkMsg;
  FTalkMsg := '';
  FLock.Leave;
  Result := M <> '';
end;

procedure TRemoteClient.SetTalk(On: Boolean);
begin
  if On and not CanTalk then
    Exit;
  FTalkWant := On;
  if On and (FTalkState = 0) then
    FTalkState := 1;
  if State = csActive then
    SendConfig;   // tắt: luồng nhận tự đóng micro / loa (StopTalkLocal) ở lượt kế
end;

function TRemoteClient.SendVoice(const S: string): Boolean;
begin
  Result := State = csActive;
  if Result then
    Push(M_VOICE, S);
end;

procedure TRemoteClient.StopTalkLocal;
begin
  if FMicPump <> nil then
  begin
    FMicPump.StopPump;
    FMicPump.WaitFor;
    FreeAndNil(FMicPump);
  end;
  if FVoicePlayer <> nil then
  begin
    FVoicePlayer.StopPlayer;
    FVoicePlayer.WaitFor;
    FreeAndNil(FVoicePlayer);
  end;
  FTalkState := 0;
end;

{ M_TALK từ máy kia: on = người kia đã nghe máy → mở micro máy này; declined / off → đóng }
procedure TRemoteClient.HandleTalk(const P: string);
begin
  FLock.Enter;
  FTalkMsg := P;
  FLock.Leave;
  if (P = 'on') and FTalkWant then   {noi18n}
  begin
    if FMicPump = nil then
      FMicPump := TAudioPump.Create(@SendVoice, True);
    FTalkState := 2;
  end
  else if P <> 'on' then   {noi18n}
  begin
    FTalkWant := False;
    StopTalkLocal;
  end;
end;

procedure TRemoteClient.HandleVoice(const P: string);
begin
  if FTalkState <> 2 then
    Exit;
  if FVoiceSave <> nil then
    FVoiceSave.WriteBuffer(P[1], Length(P));
  if NoAudioPlay then
    Exit;
  if IsAudioStreamStart(P) and AudioRestartAllowed(FVoiceAt) then
  begin
    if FVoicePlayer <> nil then
    begin
      FVoicePlayer.StopPlayer;
      FVoicePlayer.WaitFor;
      FreeAndNil(FVoicePlayer);
    end;
    FVoicePlayer := TAudioPlayer.Create;
  end;
  if FVoicePlayer <> nil then
    FVoicePlayer.Feed(P);
end;

procedure TRemoteClient.StopPlayer;
begin
  if FPlayer = nil then
    Exit;
  FPlayer.StopPlayer;
  FPlayer.WaitFor;
  FreeAndNil(FPlayer);
end;

{ luồng nhận: trang Ogg / Opus → tệp thử và / hoặc bộ phát; mỗi lần máy kia bật lại tiếng là một luồng mới (có OpusHead) }
procedure TRemoteClient.HandleAudio(const P: string);
var
  isNew: Boolean;
begin
  if not FAudioOn then
  begin
    StopPlayer;
    Exit;
  end;
  Inc(FAudioBytes, Length(P));
  isNew := IsAudioStreamStart(P);
  if FAudioSave <> nil then
    FAudioSave.WriteBuffer(P[1], Length(P));
  if NoAudioPlay then
    Exit;
  if isNew and AudioRestartAllowed(FAudioAt) then
  begin
    StopPlayer;
    FPlayer := TAudioPlayer.Create;
  end;
  if FPlayer <> nil then
    FPlayer.Feed(P);
end;

function TRemoteClient.CanAllScreens: Boolean;
begin
  Result := HasCap('allscr') and (Length(Screens) > 1);   {noi18n}
end;

function TRemoteClient.PopClip(out S: string): Boolean;
begin
  FLock.Enter;
  Result := FHasClip;
  S := FClipIn;
  FHasClip := False;
  FLock.Leave;
end;

function TRemoteClient.Grab(var Buf: TBytes; var Seq: Integer; out W, H: Integer): Boolean;
begin
  W := 0;
  H := 0;
  Result := (FDecoder <> nil) and FDecoder.Grab(Buf, Seq, W, H);
end;

procedure TRemoteClient.Push(T: Byte; const P: string);
begin
  FLock.Enter;
  try
    // mạng đứng – bỏ bớt, nhưng giữ sự kiện nhập (nhả phím / nút) để máy kia không bị kẹt phím; trần cứng 8000
    if ((Length(FQueue) > 2000) and (T <> M_INPUT)) or (Length(FQueue) > 8000) then
      Exit;
    SetLength(FQueue, Length(FQueue) + 1);
    FQueue[High(FQueue)].T := T;
    FQueue[High(FQueue)].P := P;
  finally
    FLock.Leave;
  end;
  FWake.SetEvent;
end;

function TRemoteClient.OutPending: Boolean;
begin
  FLock.Enter;
  Result := (FMove <> '') or (Length(FQueue) > 0);
  FLock.Leave;
end;

function TRemoteClient.PopOut(out M: TOutMsg): Boolean;
begin
  FLock.Enter;
  try
    if FMove <> '' then
    begin
      M.T := M_INPUT;
      M.P := FMove;
      FMove := '';
      Exit(True);
    end;
    Result := Length(FQueue) > 0;
    if Result then
    begin
      M := FQueue[0];
      Delete(FQueue, 0, 1);
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TRemoteClient.SendMove(NX, NY: Integer);
begin
  if not CanControl then
    Exit;
  FLock.Enter;
  FMove := Chr(IN_MOVE) + U16(NX) + U16(NY);
  FLock.Leave;
  FWake.SetEvent;
end;

procedure TRemoteClient.SendButton(Btn: Integer; Down: Boolean; NX, NY: Integer);
begin
  if not CanControl then
    Exit;
  FLock.Enter;
  FMove := '';   // nút mang vị trí riêng – bỏ rê chuột chưa gửi để giữ thứ tự
  FLock.Leave;
  Push(M_INPUT, Chr(IN_BUTTON) + Chr(Btn) + Chr(Ord(Down)) + U16(NX) + U16(NY));
end;

procedure TRemoteClient.SendWheel(DY, DX: Integer);
begin
  if CanControl then
    Push(M_INPUT, Chr(IN_WHEEL) + I16(DY) + I16(DX));
end;

procedure TRemoteClient.SendKey(Vk: Integer; Down: Boolean);
begin
  if CanControl then
    Push(M_INPUT, Chr(IN_KEY) + U16(Vk) + Chr(Ord(Down)));
end;

procedure TRemoteClient.SendText(const S: string);
begin
  if CanControl and (S <> '') then
    Push(M_INPUT, BCat([Chr(IN_TEXT), S]));
end;

procedure TRemoteClient.SendReleaseAll;
begin
  if CanControl then
    Push(M_INPUT, Chr(IN_RELEASE));
end;

function TRemoteClient.SendMsg(T: Byte; const P: string): Boolean;
begin
  Result := (FConn <> nil) and not FConn.Closed and FConn.Send(T, P);
end;

function TRemoteClient.RecvDir: string;
begin
  Result := DefaultRecvDir(False);
end;

procedure TRemoteClient.SendFiles(Paths: TStrings);
begin
  SendItems(Paths, '');
end;

procedure TRemoteClient.SendItems(Paths: TStrings; const RemoteDir: string);
var
  i: Integer;
  jobs: TXferJobs;
  d: string;
begin
  if not HasCap('file') or not CanControl then
    Exit;
  FLock.Enter;
  try
    if FXfer = nil then
      begin FXfer := TXferBook.Create(DefaultRecvDir(False)); FXfer.StrictDir := True; end;
    if FSenders = nil then
      FSenders := TList.Create;
  finally
    FLock.Leave;
  end;
  d := '';
  if HasCap('fdir') then
    d := RemoteDir;
  jobs := nil;
  for i := 0 to Paths.Count - 1 do
    XferCollect(FXfer, Paths[i], d, 0, jobs);
  if Length(jobs) > 0 then
    FSenders.Add(TXferSender.CreateJobs(FXfer, @SendMsg, jobs, @OutPending));
end;

procedure TRemoteClient.RequestItems(Paths: TStrings; const LocalDir: string);
var
  i: Integer;
  d: string;
begin
  if not HasCap('file') then
    Exit;
  FLock.Enter;
  if FXfer = nil then
    begin FXfer := TXferBook.Create(DefaultRecvDir(False)); FXfer.StrictDir := True; end;
  FLock.Leave;
  // máy kia mới: luôn gửi kèm thư mục đích (mặc định Tải về\tDesKit) để chỉ nhận đúng tệp mình yêu cầu;
  // máy kia bản cũ (không "dir"): cho nhận đúng số tệp đã xin
  d := '';
  if HasCap('fdir') then
  begin
    if LocalDir <> '' then d := ExcludeTrailingPathDelimiter(LocalDir) else d := ExcludeTrailingPathDelimiter(FXfer.RecvDir);
    FXfer.AllowDir(d);   // chỉ nhận vào thư mục chính máy này chọn
  end
  else
  begin
    FXfer.AddPlainBudget(Paths.Count);
  end;
  for i := 0 to Paths.Count - 1 do
    if d <> '' then
      Push(M_FILE_GET, '{"path":' + JsonQ(Paths[i]) + ',"dir":' + JsonQ(d) + '}')   {noi18n}
    else
      Push(M_FILE_GET, '{"path":' + JsonQ(Paths[i]) + '}');   {noi18n}
end;

procedure TRemoteClient.FileOp(const Op, Path, NewName: string);
begin
  if HasCap('fops') and CanControl and (Op <> 'del') then   {noi18n}
    Push(M_FILE_OP, '{"op":' + JsonQ(Op) + ',"path":' + JsonQ(Path) + ',"name":' + JsonQ(NewName) + '}');   {noi18n}
end;

function TRemoteClient.PopOp(out Json: string): Boolean;
begin
  FLock.Enter;
  try
    Result := (FOpReplies <> nil) and (FOpReplies.Count > 0);
    if Result then
    begin
      Json := FOpReplies[0];
      FOpReplies.Delete(0);
    end
    else
      Json := '';
  finally
    FLock.Leave;
  end;
end;

procedure TRemoteClient.RequestTree(const Path: string);
begin
  if HasCap('sync') then   {noi18n}
    Push(M_FILE_TREE, '{"path":' + JsonQ(Path) + '}');   {noi18n}
end;

function TRemoteClient.PopTree(out Json: string): Boolean;
begin
  FLock.Enter;
  Result := FTreeNew;
  Json := FTreeReply;
  FTreeNew := False;
  FLock.Leave;
end;

function TRemoteClient.XferBook: TXferBook;
begin
  FLock.Enter;
  try
    if FXfer = nil then
      begin FXfer := TXferBook.Create(DefaultRecvDir(False)); FXfer.StrictDir := True; end;
    if FSenders = nil then
      FSenders := TList.Create;
    Result := FXfer;
  finally
    FLock.Leave;
  end;
end;

procedure TRemoteClient.SendJobs(const Jobs: TXferJobs);
begin
  if not HasCap('file') or not CanControl or (Length(Jobs) = 0) then
    Exit;
  XferBook;
  FSenders.Add(TXferSender.CreateJobs(FXfer, @SendMsg, Jobs, @OutPending));
end;

procedure TRemoteClient.RequestList(const Path: string);
begin
  if HasCap('file') then
    Push(M_FILE_LIST, '{"path":' + JsonQ(Path) + '}');   {noi18n}
end;

procedure TRemoteClient.RequestFile(const Path: string);
begin
  if not HasCap('file') then
    Exit;
  FLock.Enter;
  if FXfer = nil then
    begin FXfer := TXferBook.Create(DefaultRecvDir(False)); FXfer.StrictDir := True; end;
  FLock.Leave;
  Push(M_FILE_GET, '{"path":' + JsonQ(Path) + '}');   {noi18n}
end;

function TRemoteClient.PopList(out Json: string): Boolean;
begin
  FLock.Enter;
  Result := FListNew;
  Json := FListReply;
  FListNew := False;
  FLock.Leave;
end;

function TRemoteClient.Transfers: TXferItems;
begin
  if FXfer = nil then
    Result := nil
  else
    Result := FXfer.Snapshot;
end;

procedure TRemoteClient.HandleFile(T: Byte; const P: string);
var
  id: LongWord;
  err, path: string;
  d: TJSONData;
begin
  if T = M_FILE_OP then
  begin
    FLock.Enter;
    if FOpReplies = nil then
      FOpReplies := TStringList.Create;
    FOpReplies.Add(P);
    FLock.Leave;
    Exit;
  end;
  if T = M_FILE_LIST then
  begin
    FLock.Enter;
    FListReply := P;
    FListNew := True;
    FLock.Leave;
    Exit;
  end;
  if T = M_FILE_TREE then
  begin
    FLock.Enter;
    FTreeReply := P;
    FTreeNew := True;
    FLock.Leave;
    Exit;
  end;
  FLock.Enter;
  if FXfer = nil then
    begin FXfer := TXferBook.Create(DefaultRecvDir(False)); FXfer.StrictDir := True; end;
  FLock.Leave;
  case T of
    M_FILE_OFFER:
      if not FXfer.OnOffer(P, id, err) then
        SendMsg(M_FILE_ACK, Format('{"id":%d,"ok":false,"err":%s}', [id, JsonQ(err)]));   {noi18n}
    M_FILE_DATA:
      FXfer.OnData(P);
    M_FILE_END:
      if FXfer.OnEnd(P, id, path, err) then
        SendMsg(M_FILE_ACK, Format('{"id":%d,"ok":true}', [id]))   {noi18n}
      else if id <> 0 then
        SendMsg(M_FILE_ACK, Format('{"id":%d,"ok":false,"err":%s}', [id, JsonQ(err)]));   {noi18n}
    M_FILE_ACK:
      try
        d := GetJSON(AsUtf8(P));
        try
          if d is TJSONObject then
            FXfer.Finish(TJSONObject(d).Get('id', Int64(0)), TJSONObject(d).Get('ok', False),
              TJSONObject(d).Get('err', ''), TJSONObject(d).Get('path', ''));
        finally
          d.Free;
        end;
      except
      end;
  end;
end;

procedure TRemoteClient.SendSAS;
begin
  if CanControl and HasCap('sas') then
    Push(M_INPUT, Chr(IN_SAS));
end;

function TRemoteClient.HasCap(const C: string): Boolean;
begin
  FLock.Enter;
  Result := Pos(',' + C + ',', FCaps) > 0;
  FLock.Leave;
end;

procedure TRemoteClient.SendClip(const S: string);
begin
  if CanClip and (S <> '') and (Length(S) <= 1024 * 1024) then
    Push(M_CLIP, S);
end;

procedure TRemoteClient.SendConfig;
begin
  Push(M_CONFIG, Format('{"screen":%d,"fps":%d,"quality":%d,"maxw":%d,"audio":%s,"talk":%s}', [ScreenIdx, Fps, Quality, MaxW,
    BoolToStr(FAudioOn and HasCap('audio'), 'true', 'false'), BoolToStr(FTalkWant and HasCap('talk'), 'true', 'false')]));   {noi18n}
end;

procedure TRemoteClient.SetScreen(I: Integer);
begin
  FLock.Enter;
  // như lúc nhận M_ACCEPT: 0..số màn hình-1, hoặc = số màn hình (tất cả) khi máy kia báo "allscr" và có ≥ 2 màn hình
  if (I < 0) or (I > Length(FScreens)) or ((I = Length(FScreens)) and ((Pos(',allscr,', FCaps) = 0) or (Length(FScreens) < 2))) then   {noi18n}
    I := 0;
  FScreen := I;
  FLock.Leave;
  if State = csActive then
    SendConfig;
end;

procedure TRemoteClient.SetQuality(Q: Integer);
begin
  Quality := Q;
  if State = csActive then
    SendConfig;
end;

procedure TRemoteClient.SetMaxW(W: Integer);
begin
  if W < 640 then
    W := 640;
  if W = MaxW then
    Exit;
  MaxW := W;
  if State = csActive then
    SendConfig;
end;

procedure TRemoteClient.ParseAccept(const P: string);
var
  d: TJSONData;
  o, so: TJSONObject;
  a: TJSONArray;
  i: Integer;
begin
  try
    d := GetJSON(AsUtf8(P));
  except
    Exit;
  end;
  try
    if not (d is TJSONObject) then
      Exit;
    o := TJSONObject(d);
    FLock.Enter;
    try
      FHostName := o.Get('name', FHostName);
      FHostOS := o.Get('os', '');
      FHostVer := o.Get('ver', '');
      FCanControl := o.Get('control', False);
      FCanClip := o.Get('clipboard', False);
      FCaps := ',' + o.Get('caps', '') + ',';
      FHostWol := o.Get('wol', '');   {noi18n}
      FScreens := nil;
      a := o.Get('screens', TJSONArray(nil));
      if a <> nil then
        for i := 0 to a.Count - 1 do
          if a.Items[i] is TJSONObject then
          begin
            so := TJSONObject(a.Items[i]);
            SetLength(FScreens, Length(FScreens) + 1);
            with FScreens[High(FScreens)] do
            begin
              X := so.Get('x', 0);
              Y := so.Get('y', 0);
              W := so.Get('w', 0);
              H := so.Get('h', 0);
              Primary := so.Get('primary', False);
              Name := '';
            end;
          end;
      // = số màn hình: tất cả (máy kia báo "allscr", từ 2 màn hình)
      if (FScreen < 0) or (FScreen > Length(FScreens)) or
        ((FScreen = Length(FScreens)) and ((Pos(',allscr,', FCaps) = 0) or (Length(FScreens) < 2))) then   {noi18n}
        FScreen := 0;
      FPermsChanged := True;
    finally
      FLock.Leave;
    end;
  finally
    d.Free;
  end;
end;

procedure TRemoteClient.ParsePerms(const P: string);
var
  d: TJSONData;
begin
  try
    d := GetJSON(AsUtf8(P));
  except
    Exit;
  end;
  try
    if d is TJSONObject then
    begin
      FLock.Enter;
      FCanControl := TJSONObject(d).Get('control', False);
      FCanClip := TJSONObject(d).Get('clipboard', False);
      FPermsChanged := True;
      FLock.Leave;
    end;
  finally
    d.Free;
  end;
end;

procedure TRemoteClient.StartVideo(const P: string);
var
  d: TJSONData;
  w, h: Integer;
  e: string;
begin
  w := 0;
  h := 0;
  try
    d := GetJSON(AsUtf8(P));
    try
      if d is TJSONObject then
      begin
        w := TJSONObject(d).Get('w', 0);
        h := TJSONObject(d).Get('h', 0);
        FEnc := TJSONObject(d).Get('enc', '');
      end;
    finally
      d.Free;
    end;
  except
  end;
  if NoDecode then
    Exit;
  if FDecoder = nil then
    FDecoder := TDecoder.Create;
  if not FDecoder.Start(w, h, e) then
  begin
    FLock.Enter;
    FHostErr := e;
    FLock.Leave;
  end;
end;

procedure TRemoteClient.UpdateStats;
var
  dt: QWord;
begin
  dt := GetTickCount64 - FStatTick;
  if dt < 1000 then
    Exit;
  FKbps := Round((FConn.BytesIn - FStatBytes) * 8 / dt);
  if FDecoder <> nil then
    FFps := Round(FDecoder.TakeFrameCount * 1000 / dt)
  else
    FFps := 0;
  FStatBytes := FConn.BytesIn;
  FStatTick := GetTickCount64;
end;

{ đích người dùng gõ: ID 9 số / alias → tìm trong LAN (UDP) ra địa chỉ; còn lại là IP / tên máy (DNS) }
function TRemoteClient.ResolveTarget(out Err: string): Boolean;
var
  id, al, cands: string;
  f: TFoundHosts;
  i, n, k: Integer;
begin
  Err := '';
  Result := True;
  al := '';
  if ParseDeviceId(Host, id) then
  begin
    ExpectId := id;
    if RelayOnly then
    begin
      FViaRelay := True;
      Exit(True);
    end;
  end
  else
  begin
    al := NormAlias(Host);
    if (al = '') or (Pos('.', Host) > 0) then
      Exit;   // IP / tên miền
  end;
  f := DiscoverHosts(1500);
  n := 0;
  k := -1;
  cands := '';
  for i := 0 to High(f) do
    if ((id <> '') and (f[i].Id = id)) or ((al <> '') and SameText(f[i].Alias, al)) then
    begin
      Inc(n);
      k := i;
      cands := cands + LineEnding + '  ' + f[i].Name + ' · ' + FormatId(f[i].Id) + ' · ' + f[i].Addr;
    end;
  if n = 1 then
  begin
    Host := f[k].Addr;
    Port := f[k].Port;
    // alias: ID trong gói trả lời tìm máy chưa được xác thực → KHÔNG dùng để bỏ qua bước xác minh máy mới
    Exit(True);
  end;
  if n > 1 then
  begin
    Err := Format(_('Có %d máy cùng alias "%s" trong mạng – kết nối bằng ID hoặc địa chỉ IP:'), [n, al]) + cands;
    Exit(False);
  end;
  if id <> '' then
  begin
    // không có trong LAN → thử qua Internet (máy chủ chuyển tiếp); khoá máy kia vẫn phải khớp ID
    FViaRelay := True;
    Exit(True);
  end;
  // không có alias đó trong LAN → thử như tên máy (DNS / NetBIOS)
end;

function Friendly(const Code: string): string;
begin
  if Code = 'no-reply' then
    Result := _('Máy kia không trả lời đúng – có thể không phải tDesKit hoặc bị tường lửa chặn.')
  else if Code = 'not-tdeskit' then
    Result := _('Địa chỉ này không phải máy tDesKit đang nhận kết nối.')
  else if Code = 'version' then
    Result := _('Hai máy dùng phiên bản tDesKit khác nhau – cập nhật cả hai máy.')
  else
    Result := Code;
end;

procedure TRemoteClient.Execute;
var
  sock: TSocketStream;
  info: THandshakeInfo;
  err, p, k1, k2, proof, kf: string;
  t: Byte;
  d: TJSONData;
  ok, wait, fixed, offline: Boolean;
  retry: Integer;
  ts: QWord;
  i: Integer;
begin
  try
    SetState(csConnecting);
    if not ResolveTarget(err) then
    begin
      SetState(csClosed, err);
      Exit;
    end;
    // người dùng đã đóng cửa sổ / bấm Ngắt trong lúc tìm máy → dừng, không đi tiếp tới máy kia
    if FUserStop then
    begin
      SetState(csClosed, _('Đã huỷ kết nối.'));
      Exit;
    end;
    if FViaRelay then
      sock := nil
    else
      sock := TcpConnect(Host, Port, 6000, err);
    // gõ ID: không nối thẳng được (khác mạng, tường lửa) → qua máy chủ chuyển tiếp
    if (sock = nil) and (ExpectId <> '') and not NoRelay and not FUserStop then
    begin
      FViaRelay := True;
      Dbg('client: relay ' + ExpectId);   {noi18n}
      sock := RelayConnect(ExpectId, err, offline, FViaP2P, NoP2P);
      if sock = nil then
      begin
        if offline then
          SetState(csClosed, Format(_('Không tìm thấy máy có ID %s trong mạng nội bộ, và máy đó chưa online qua Internet.'), [FormatId(ExpectId)]) + ' ' +
            _('Máy kia cần tích "Nhận kết nối" (cùng mạng) hoặc "Cho phép kết nối qua Internet".'))
        else
          SetState(csClosed, err);
        Exit;
      end;
    end;
    if sock <> nil then
      Dbg('client: connected ' + Host + ':' + IntToStr(Port) + ' handle ' + IntToStr(sock.Handle))   {noi18n}
    else
      Dbg('client: connect failed ' + err);   {noi18n}
    if sock = nil then
    begin
      SetState(csClosed, _('Không kết nối được tới máy kia') + ' (' + Host + ':' + IntToStr(Port) + '). ' +
        _('Kiểm tra máy kia đã tích "Nhận kết nối" trong tRemote, cùng mạng và tường lửa cho phép tDesKit.'));
      Exit;
    end;
    SockSetTimeout(sock.Handle, 15000);
    FConn := TSecConn.Create(sock, Host);
    if FUserStop then
    begin
      SetState(csClosed, _('Đã huỷ kết nối.'));
      Exit;
    end;
    if not ClientHandshake(FConn, MyName, info, err) then
    begin
      SetState(csClosed, Friendly(err) + Format(' (%s / %d)', [err, FConn.LastErr]));   {noi18n}
      Exit;
    end;
    FHostFp := Fingerprint(info.HostPk);
    FHostId := DeviceId(info.HostPk);
    FHostName := info.PeerName;
    // gõ ID 9 số: khoá máy kia phải ra đúng ID đó (không cần hỏi người dùng)
    if (ExpectId <> '') and (ExpectId <> FHostId) then
    begin
      SetState(csClosed, Format(_('Máy ở địa chỉ này có ID %s, không phải %s – đã ngắt (có thể bị giả mạo).'),
        [FormatId(FHostId), FormatId(ExpectId)]));
      Exit;
    end;
    // ID này đã từng vào được với một khoá KHÁC → không tin (ID chỉ ~30 bit: kẻ gian tạo được khoá trùng ID để giả máy)
    if ExpectId <> '' then
    begin
      kf := KnownFpOfId(ExpectId);
      if (kf <> '') and not SameText(kf, FHostFp) then
      begin
        SetState(csClosed, Format(_('Máy trả lời ID %s không phải máy bạn đã kết nối trước đây (khoá khác) – có thể bị giả mạo. Đã ngắt.'),
          [FormatId(ExpectId)]));   // máy cài lại / tạo ID mới thì ID cũng đổi theo khoá – trùng ID mà khác khoá gần như chỉ là giả mạo
        Exit;
      end;
    end;
    // so mã nhận diện
    if (ExpectFp <> '') and not SameText(StringReplace(ExpectFp, '-', '', [rfReplaceAll]),
      StringReplace(FHostFp, '-', '', [rfReplaceAll])) then
    begin
      SetState(csClosed, _('Mã nhận diện máy kia không khớp – có thể bị giả mạo. Đã ngắt.') + ' ' + FHostFp);
      Exit;
    end;
    // máy mới phải xác minh (so ID + mã xác minh trên hai màn hình) – kể cả khi gõ ID: ID 9 số chỉ ~30 bit, tạo được khoá trùng ID.
    // Trừ khi đã biết mật khẩu cố định: mật khẩu một lần luôn 8 ký tự, mật khẩu cố định ≥ 10 ký tự (máy được điều khiển bắt buộc)
    // → gõ ID + mật khẩu ≥ 10 ký tự = người dùng biết mật khẩu cố định của máy đó, vào thẳng như trước (quyết định chủ dự án 12/2026).
    // Cờ "fixed" máy kia trả về sau xác thực không dùng được ở đây: máy giả cũng khai được.
    if not (IsKnownHost(FHostFp) or TrustNew or (ExpectFp <> '') or ((ExpectId <> '') and (Length(Trim(Password)) >= FIXED_PASS_MIN))) then
    begin
      SetState(csVerify);
      while (FTrust = 0) and not FUserStop do
        Sleep(100);
      if FTrust <> 1 then
      begin
        SetState(csClosed, _('Đã huỷ kết nối.'));
        Exit;
      end;
    end;
    // đã huỷ trong lúc bắt tay → không gửi mật khẩu (máy kia không hiện hộp Chấp nhận cho cửa sổ đã đóng)
    if FUserStop then
    begin
      SetState(csClosed, _('Đã huỷ kết nối.'));
      Exit;
    end;
    // mật khẩu: mật khẩu một lần không phân biệt hoa thường, mật khẩu cố định giữ nguyên
    SetState(csAuth);
    k1 := PassKey(Password, info.Salt);
    proof := BCat([AuthProof(k1, info.Transcript), Chr(Ord(ViewOnly))]);
    if LowerCase(Trim(Password)) <> Password then
    begin
      k2 := PassKey(LowerCase(Trim(Password)), info.Salt);
      proof := BCat([proof, AuthProof(k2, info.Transcript)]);
    end;
    if not FConn.Send(M_AUTH, proof) then
    begin
      SetState(csClosed, _('Mất kết nối.'));
      Exit;
    end;
    if not FConn.Recv(t, p) or (t <> M_AUTH_RESULT) then
    begin
      SetState(csClosed, _('Mất kết nối.'));
      Exit;
    end;
    ok := False;
    wait := False;
    fixed := False;
    retry := 0;
    err := '';
    try
      d := GetJSON(AsUtf8(p));
      try
        if d is TJSONObject then
        begin
          ok := TJSONObject(d).Get('ok', False);
          wait := TJSONObject(d).Get('wait', False);
          fixed := TJSONObject(d).Get('fixed', False);
          err := TJSONObject(d).Get('err', '');
          retry := TJSONObject(d).Get('retry', 0);
        end;
      finally
        d.Free;
      end;
    except
    end;
    if not ok then
    begin
      if err = 'blocked' then
        SetState(csClosed, Format(_('Nhập sai mật khẩu quá nhiều lần – máy kia tạm khoá %d giây.'), [retry]))
      else
      begin
        ForgetPassword(FHostFp);   // mật khẩu đã lưu không còn đúng (chủ máy đã đổi)
        SetState(csClosed, _('Sai mật khẩu.'));
      end;
      Exit;
    end;
    // mật khẩu cố định (không người trực): lưu mã hóa để lần sau khỏi gõ; mật khẩu một lần thì không lưu
    if fixed and RememberPass then
      SavePassword(FHostFp, Password);
    FUsedFixed := fixed;
    RememberHost(FHostFp, FHostName, Host + ':' + IntToStr(Port), FHostId);   // chỉ nhớ máy khi đã vào được (mật khẩu đúng)
    FSender := TClientSender.Create(Self);
    if wait then
    begin
      SetState(csWaiting);
      SockSetTimeout(sock.Handle, 70000);
    end;
    if not FConn.Recv(t, p) then
    begin
      SetState(csClosed, _('Mất kết nối.'));
      Exit;
    end;
    if t = M_BYE then
    begin
      if p = 'denied' then
        SetState(csClosed, _('Người dùng máy kia đã từ chối (hoặc không trả lời trong 60 giây).'))
      else
        SetState(csClosed, _('Máy kia đã ngắt kết nối.'));
      Exit;
    end;
    if t <> M_ACCEPT then
    begin
      SetState(csClosed, _('Máy kia trả lời không đúng.'));
      Exit;
    end;
    ParseAccept(p);
    // nhớ MAC máy kia (đã xác thực, trong kênh mã hóa) để bật máy bằng Wake-on-LAN sau này
    if FHostWol <> '' then
      RememberWake(FHostFp, FHostId, FHostName, FHostWol);
    if SaveFile <> '' then
      FSave := TFileStream.Create(SaveFile, fmCreate);
    if AudioSaveFile <> '' then
      FAudioSave := TFileStream.Create(AudioSaveFile, fmCreate);
    if VoiceSaveFile <> '' then
      FVoiceSave := TFileStream.Create(VoiceSaveFile, fmCreate);
    SetState(csActive);
    SendConfig;
    SockSetTimeout(sock.Handle, 20000);
    FStatTick := GetTickCount64;
    while not FUserStop and not Terminated do
    begin
      if not FConn.Recv(t, p) then
      begin
        if not FUserStop then
          SetState(csClosed, _('Mất kết nối với máy kia.'));
        Break;
      end;
      // vừa tắt tiếng: đóng bộ phát (máy kia đã thôi gửi nên không còn gói nào tới để tự đóng)
      if not FAudioOn and (FPlayer <> nil) then
        StopPlayer;
      // người dùng vừa bấm kết thúc đàm thoại
      if not FTalkWant and (FTalkState <> 0) then
        StopTalkLocal;
      case t of
        M_VIDEO_START: StartVideo(p);
        M_VIDEO:
          begin
            if FSave <> nil then
              FSave.WriteBuffer(p[1], Length(p));
            if (FDecoder <> nil) and not NoDecode then
              FDecoder.Feed(p);
          end;
        M_PONG:
          if Length(p) = 8 then
          begin
            ts := 0;
            for i := 7 downto 0 do
              ts := (ts shl 8) or Ord(p[i + 1]);
            FRtt := GetTickCount64 - ts;
          end;
        M_CLIP:
          // chỉ khi phiên cho clipboard, tối đa 1 MB – máy kia không được tự ghi đè clipboard máy này
          if CanClip and (Length(p) <= 1024 * 1024) then
          begin
            FLock.Enter;
            FClipIn := p;
            FHasClip := True;
            FLock.Leave;
          end;
        M_PERMS: ParsePerms(p);
        M_AUDIO:
          if (p <> '') and (Length(p) <= 64 * 1024) then
            HandleAudio(p);
        M_VOICE:
          if (p <> '') and (Length(p) <= 64 * 1024) then
            HandleVoice(p);
        M_TALK:
          if Length(p) <= 16 then
            HandleTalk(p);
        M_CHAT:
          if (p <> '') and (Length(p) <= 4096) then
          begin
            FLock.Enter;
            if FChatIn.Count < 500 then
              FChatIn.Add(p);
            FLock.Leave;
          end;
        M_FILE_OFFER, M_FILE_DATA, M_FILE_END, M_FILE_ACK, M_FILE_LIST, M_FILE_OP, M_FILE_TREE: HandleFile(t, p);
        M_ERROR:
          begin
            FLock.Enter;
            FHostErr := p;
            FLock.Leave;
          end;
        M_BYE:
          begin
            if p = 'kicked' then
              SetState(csClosed, _('Người dùng máy kia đã ngắt phiên.'))
            else
              SetState(csClosed, _('Máy kia đã ngắt kết nối.'));
            Break;
          end;
      end;
      UpdateStats;
    end;
  finally
    if FConn <> nil then
      FConn.Close;
    if FSender <> nil then
    begin
      FSender.Terminate;
      FWake.SetEvent;
      FSender.WaitFor;
      FreeAndNil(FSender);
    end;
    if FDecoder <> nil then
      FDecoder.Stop;
    FreeAndNil(FSave);
    FreeAndNil(FAudioSave);
    StopPlayer;
    StopTalkLocal;
    FreeAndNil(FVoiceSave);
    if State <> csClosed then
      SetState(csClosed);
  end;
end;

{ ---------------- tìm máy ---------------- }

type
  TClientReaper = class(TThread)
  private
    FC: TRemoteClient;
  protected
    procedure Execute; override;
  end;

procedure TClientReaper.Execute;
begin
  FC.Free;
end;

procedure FreeClientLater(var C: TRemoteClient);
var
  r: TClientReaper;
begin
  if C = nil then
    Exit;
  C.Disconnect;
  r := TClientReaper.Create(True);
  r.FC := C;
  r.FreeOnTerminate := True;
  C := nil;
  r.Start;
end;

function DiscoverHosts(TimeoutMs: Integer): TFoundHosts;
var
  s: TSocket;
  addr, from: TInetSockAddr;
  len: TSockLen;
  one: LongInt;
  buf: array[0..1023] of Char;
  n, i: Integer;
  t0: QWord;
  probe, ip: string;
  d: TJSONData;
  o: TJSONObject;
  dup: Boolean;
  nets: TNetIfs;
begin
  Result := nil;
  s := fpsocket(AF_INET, SOCK_DGRAM, 0);
  if s < 0 then
    Exit;
  try
    one := 1;
    fpsetsockopt(s, SOL_SOCKET, SO_BROADCAST, @one, SizeOf(one));
    SockSetTimeout(s, 250);
    probe := 'TDK?1';   {noi18n}
    FillChar(addr, SizeOf(addr), 0);
    addr.sin_family := AF_INET;
    addr.sin_port := htons(TDK_DISCOVERY_PORT);
    // quảng bá chung + quảng bá riêng từng mạng con (Windows gửi 255.255.255.255 chỉ ra một card – VD card VPN / VMware)
    nets := LocalNets;
    for i := -2 to High(nets) do
    begin
      case i of
        -2: addr.sin_addr := StrToNetAddr('255.255.255.255');
        -1: addr.sin_addr := StrToNetAddr('127.0.0.1');   // máy này
      else
        addr.sin_addr := StrToNetAddr(nets[i].Bcast);
      end;
      fpsendto(s, @probe[1], Length(probe), 0, @addr, SizeOf(addr));
    end;
    t0 := GetTickCount64;
    while GetTickCount64 - t0 < QWord(TimeoutMs) do
    begin
      len := SizeOf(from);
      n := fprecvfrom(s, @buf, SizeOf(buf) - 1, 0, @from, @len);
      if n <= 0 then
        Continue;
      buf[n] := #0;
      ip := NetAddrToStr(from.sin_addr);
      try
        d := GetJSON(AsUtf8(Copy(string(buf), 1, n)));
      except
        Continue;
      end;
      try
        if not (d is TJSONObject) then
          Continue;
        o := TJSONObject(d);
        if o.Get('app', '') <> 'tDesKit' then
          Continue;
        dup := False;
        for i := 0 to High(Result) do
          if Result[i].Fp = o.Get('fp', '') then
            dup := True;
        if dup then
          Continue;
        SetLength(Result, Length(Result) + 1);
        with Result[High(Result)] do
        begin
          Addr := ip;
          Name := o.Get('name', '');
          Fp := o.Get('fp', '');
          Id := o.Get('id', '');
          Alias := o.Get('alias', '');
          OS := o.Get('os', '');
          Ver := o.Get('ver', '');
          Port := o.Get('port', TDK_PORT);
          Present := o.Get('present', False);
        end;
      finally
        d.Free;
      end;
    end;
  finally
    CloseSocket(s);
  end;
end;

end.

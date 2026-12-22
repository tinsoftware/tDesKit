{ tDesKit – **P2P đục NAT** cho kết nối qua Internet bằng ID: hai máy nối thẳng bằng UDP, không đi qua máy chủ chuyển tiếp. Không phụ thuộc LCL.
  Kênh relay (tdk_relay) chỉ dùng để hẹn gặp: hai bên gửi nhau "ứng viên" địa chỉ (IP các card mạng + IP:cổng công khai hỏi qua STUN –
  RFC 5389) trong tin chữ của WebSocket, rồi cùng bắn gói thăm dò vào nhau (NAT hai bên mở đường cho nhau). Thông → TRudpConn (luồng tin
  cậy trên UDP: số thứ tự, ACK tích luỹ + SACK 64 gói, gửi lại theo RTO, gửi lại nhanh, cửa sổ tắc nghẽn AIMD, giữ kết nối) nối vào một
  đầu cặp socket nội bộ – bên trên vẫn là kênh tDK1 mã hóa đầu cuối như LAN. Không thông (NAT đối xứng, chặn UDP) → ở lại relay.
  Gói: D7 ‖ loại ‖ 8 byte đầu của mã phiên (ngẫu nhiên, chỉ hai máy + relay biết) ‖ nội dung. Gói lạ / sai mã bị bỏ; dữ liệu giả thì
  tDK1 (AEAD) phát hiện và đóng phiên – không đọc / sửa được nội dung. }
unit tdk_p2p;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, sockets;

type
  TP2PAddr = record
    A: TInetSockAddr;
    Ok: Boolean;
  end;

  { socket UDP của một lần hẹn gặp }
  TP2PSock = class
  private
    FSock: TSocket;
    FPort: Word;
  public
    constructor Create;
    destructor Destroy; override;
    { ứng viên địa chỉ của máy này, dạng JSON ["ip:port", …] (card mạng + STUN) }
    function Candidates: string;
    procedure SendTo(const A: TInetSockAddr; const S: string);
    { nhận một gói (chờ tối đa theo SockSetTimeout đã đặt); False nếu không có }
    function RecvFrom(out A: TInetSockAddr; out S: string): Boolean;
    procedure SetTimeout(Ms: Integer);
    property Handle: TSocket read FSock;
    property Port: Word read FPort;
  end;

  { máy được điều khiển: trả lời / bắn thăm dò trong lúc chờ máy điều khiển quyết định (qua relay) }
  TP2PResponder = class(TThread)
  private
    FSock: TP2PSock;
    FTok: string;
    FPeers: array of TInetSockAddr;
    FLock: TCriticalSection;
    FLast, FSel: TP2PAddr;
  protected
    procedure Execute; override;
  public
    constructor Create(ASock: TP2PSock; const ATok, PeerJson: string);
    destructor Destroy; override;
    { địa chỉ máy kia đã chọn (gói SELECT) – không có thì địa chỉ thăm dò gần nhất }
    function Chosen(out A: TInetSockAddr): Boolean;
  end;

  { luồng tin cậy trên UDP ↔ một đầu socket nội bộ; tự giải phóng khi đóng (giải phóng cả FSock) }
  TRudpConn = class(TThread)
  private
    FSock: TP2PSock;
    FPeer: TInetSockAddr;
    FTok8: string;
    FApp: TSocket;
    procedure Pkt(T: Byte; const Body: string);
  protected
    procedure Execute; override;
  public
    constructor Create(ASock: TP2PSock; const APeer: TInetSockAddr; const ATok: string; AApp: TSocket);
  end;

{ máy điều khiển: bắn thăm dò tới các ứng viên của máy kia, chờ tối đa TimeoutMs; True + Peer = đường thông (đã gửi SELECT) }
function P2PPunchClient(Sock: TP2PSock; const Tok, PeerJson: string; TimeoutMs: Integer; out Peer: TInetSockAddr): Boolean;
{ tắt P2P (biến môi trường TDK_P2P=0) – để thử / khi mạng cấm UDP }
function P2PEnabled: Boolean;
function AddrStr(const A: TInetSockAddr): string;

implementation

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, fpjson, jsonparser, resolve, tdk_crypto, tdk_proto, tdk_netif;

const
  MAGIC = #$D7;
  T_PROBE = 1; T_PROBE_ACK = 2; T_DATA = 3; T_ACK = 4; T_FIN = 5; T_SELECT = 7;
  CHUNK = 1150;                 // vừa MTU 1280 (IPv6 tối thiểu) kể cả đường hầm / VPN
  RING = 8192;
  MAXWIN = 1024;                // gói trên đường tối đa (~1,2 MB – đủ ~100 Mbps với RTT 100 ms)
  BURST = 96;                   // gói mới tối đa mỗi vòng (~5 ms) – không xả cả cửa sổ một lúc                  // số gói tối đa trên đường (gửi) / chờ sắp xếp (nhận)
  STUN_SERVERS: array[0..1] of string = ('stun.cloudflare.com:3478', 'stun.l.google.com:19302');   {noi18n}

function P2PEnabled: Boolean;
begin
  Result := SysUtils.GetEnvironmentVariable('TDK_P2P') <> '0';
end;

function AddrStr(const A: TInetSockAddr): string;
begin
  Result := NetAddrToStr(A.sin_addr) + ':' + IntToStr(ntohs(A.sin_port));
end;

function MakeAddr(const S: string; out A: TInetSockAddr): Boolean;
var
  i: Integer;
  h: string;
begin
  FillChar(A, SizeOf(A), 0);
  i := LastDelimiter(':', S);
  Result := False;
  if i < 2 then
    Exit;
  h := Copy(S, 1, i - 1);
  A.sin_family := AF_INET;
  A.sin_port := htons(StrToIntDef(Copy(S, i + 1, 6), 0));
  A.sin_addr := StrToNetAddr(h);
  Result := (A.sin_port <> 0) and (A.sin_addr.s_addr <> 0);
end;

function SameAddr(const X, Y: TInetSockAddr): Boolean;
begin
  Result := (X.sin_addr.s_addr = Y.sin_addr.s_addr) and (X.sin_port = Y.sin_port);
end;

function U32(V: LongWord): string;
begin
  SetLength(Result, 4);
  Result[1] := Chr(V shr 24); Result[2] := Chr((V shr 16) and $FF); Result[3] := Chr((V shr 8) and $FF); Result[4] := Chr(V and $FF);
end;

function GetU32(const S: string; P: Integer): LongWord;
begin
  Result := (LongWord(Ord(S[P])) shl 24) or (LongWord(Ord(S[P + 1])) shl 16) or (LongWord(Ord(S[P + 2])) shl 8) or LongWord(Ord(S[P + 3]));
end;

{ ---------------- socket UDP + ứng viên ---------------- }

constructor TP2PSock.Create;
var
  a: TInetSockAddr;
  len: TSockLen;
begin
  FSock := fpSocket(AF_INET, SOCK_DGRAM, 0);
  FillChar(a, SizeOf(a), 0);
  a.sin_family := AF_INET;
  fpBind(FSock, @a, SizeOf(a));
  len := SizeOf(a);
  fpGetSockName(FSock, @a, @len);
  FPort := ntohs(a.sin_port);
  // bộ đệm lớn: một cửa sổ gói tới dồn dập không bị hệ điều hành bỏ
  len := 4 * 1024 * 1024;
  fpSetSockOpt(FSock, SOL_SOCKET, SO_RCVBUF, @len, SizeOf(len));
  fpSetSockOpt(FSock, SOL_SOCKET, SO_SNDBUF, @len, SizeOf(len));
  SetTimeout(20);
end;

destructor TP2PSock.Destroy;
begin
  CloseSocket(FSock);
  inherited Destroy;
end;

procedure TP2PSock.SetTimeout(Ms: Integer);
begin
  SockSetTimeout(FSock, Ms);
end;

procedure TP2PSock.SendTo(const A: TInetSockAddr; const S: string);
begin
  if S <> '' then
    fpSendTo(FSock, @S[1], Length(S), 0, @A, SizeOf(A));
end;

function TP2PSock.RecvFrom(out A: TInetSockAddr; out S: string): Boolean;
var
  buf: array[0..2047] of Byte;
  len: TSockLen;
  n: Integer;
begin
  len := SizeOf(A);
  FillChar(A, SizeOf(A), 0);
  n := fpRecvFrom(FSock, @buf[0], SizeOf(buf), 0, @A, @len);
  Result := n > 0;   // < 0: hết giờ, hoặc Windows báo ICMP "port unreachable" của một ứng viên chết – bỏ qua
  if Result then
  begin
    SetLength(S, n);
    Move(buf[0], S[1], n);
  end
  else
    S := '';
end;

{ STUN (RFC 5389) – địa chỉ công khai của socket này nhìn từ Internet (XOR-MAPPED-ADDRESS) }
function StunQuery(Sock: TP2PSock; out Pub: string): Boolean;
var
  req, d, tid: string;
  a, from: TInetSockAddr;
  i, p, ln, t, port: Integer;
  r: THostResolver;
  t0: QWord;
  ip: LongWord;
  h: string;
begin
  Result := False;
  Pub := '';
  tid := RandomBytes(12);
  req := #0#1#0#0#$21#$12#$A4#$42 + tid;
  // gửi tới mọi máy chủ STUN cùng lúc, lấy câu trả lời đầu tiên
  r := THostResolver.Create(nil);
  try
    for i := 0 to High(STUN_SERVERS) do
    begin
      h := Copy(STUN_SERVERS[i], 1, Pos(':', STUN_SERVERS[i]) - 1);
      if not r.NameLookup(h) then
        Continue;
      FillChar(a, SizeOf(a), 0);
      a.sin_family := AF_INET;
      a.sin_port := htons(StrToInt(Copy(STUN_SERVERS[i], Pos(':', STUN_SERVERS[i]) + 1, 6)));
      a.sin_addr := StrToNetAddr(r.AddressAsString);
      Sock.SendTo(a, req);
    end;
  finally
    r.Free;
  end;
  t0 := GetTickCount64;
  while GetTickCount64 - t0 < 900 do
  begin
    if not Sock.RecvFrom(from, d) then
      Continue;
    if (Length(d) < 20) or (Copy(d, 9, 12) <> tid) or (Ord(d[1]) <> 1) or (Ord(d[2]) <> 1) then
      Continue;
    p := 21;
    while p + 4 <= Length(d) do
    begin
      t := (Ord(d[p]) shl 8) or Ord(d[p + 1]);
      ln := (Ord(d[p + 2]) shl 8) or Ord(d[p + 3]);
      if (p + 4 + ln - 1 <= Length(d)) and (ln >= 8) and (Ord(d[p + 5]) = 1) and ((t = $20) or (t = 1)) then
      begin
        port := (Ord(d[p + 6]) shl 8) or Ord(d[p + 7]);
        ip := GetU32(d, p + 8);
        if t = $20 then
        begin
          port := port xor $2112;
          ip := ip xor $2112A442;
        end;
        Pub := Format('%d.%d.%d.%d:%d', [ip shr 24, (ip shr 16) and $FF, (ip shr 8) and $FF, ip and $FF, port]);
        Exit(True);
      end;
      p := p + 4 + ((ln + 3) and not 3);
    end;
  end;
end;

function TP2PSock.Candidates: string;
var
  nets: TNetIfs;
  i: Integer;
  pub: string;
  l: TStringList;
begin
  l := TStringList.Create;
  try
    if StunQuery(Self, pub) then
      l.Add(pub);
    nets := LocalNets;
    for i := 0 to High(nets) do
      if (nets[i].Addr <> '') and (Copy(nets[i].Addr, 1, 4) <> '127.') and (Copy(nets[i].Addr, 1, 8) <> '169.254.') then
        if l.IndexOf(nets[i].Addr + ':' + IntToStr(FPort)) < 0 then
          l.Add(nets[i].Addr + ':' + IntToStr(FPort));
    if SysUtils.GetEnvironmentVariable('TDK_P2P_LOOPBACK') = '1' then   // thử trên một máy
      l.Add('127.0.0.1:' + IntToStr(FPort));
    Result := '[';
    for i := 0 to l.Count - 1 do
      Result := Result + IfThen(i > 0, ',', '') + '"' + l[i] + '"';
    Result := Result + ']';
  finally
    l.Free;
  end;
end;

function ParseCands(const Json: string): TStringArray;
var
  d: TJSONData;
  i: Integer;
begin
  Result := nil;
  try
    d := GetJSON(Json);
    try
      if d is TJSONArray then
        for i := 0 to TJSONArray(d).Count - 1 do
          if Length(Result) < 16 then
          begin
            SetLength(Result, Length(Result) + 1);
            Result[High(Result)] := TJSONArray(d).Strings[i];
          end;
    finally
      d.Free;
    end;
  except
    Result := nil;
  end;
end;

function Hdr(T: Byte; const Tok8: string): string;
begin
  Result := MAGIC + Chr(T) + Tok8;
end;

function GoodPkt(const S, Tok8: string; out T: Byte): Boolean;
begin
  Result := (Length(S) >= 10) and (S[1] = MAGIC) and (Copy(S, 3, 8) = Tok8);
  if Result then
    T := Ord(S[2]);
end;

{ ---------------- đục NAT ---------------- }

function P2PPunchClient(Sock: TP2PSock; const Tok, PeerJson: string; TimeoutMs: Integer; out Peer: TInetSockAddr): Boolean;
var
  c: TStringArray;
  peers: array of TInetSockAddr;
  i: Integer;
  t0, tp: QWord;
  from: TInetSockAddr;
  d, t8: string;
  t: Byte;
begin
  Result := False;
  t8 := Copy(Tok, 1, 8);
  c := ParseCands(PeerJson);
  peers := nil;
  for i := 0 to High(c) do
  begin
    SetLength(peers, Length(peers) + 1);
    if not MakeAddr(c[i], peers[High(peers)]) then
      SetLength(peers, Length(peers) - 1);
  end;
  if Length(peers) = 0 then
    Exit;
  Sock.SetTimeout(20);
  t0 := GetTickCount64;
  tp := 0;
  while GetTickCount64 - t0 < QWord(TimeoutMs) do
  begin
    if GetTickCount64 - tp >= 100 then
    begin
      tp := GetTickCount64;
      for i := 0 to High(peers) do
        Sock.SendTo(peers[i], Hdr(T_PROBE, t8));
    end;
    if not Sock.RecvFrom(from, d) or not GoodPkt(d, t8, t) then
      Continue;
    if t = T_PROBE then
      Sock.SendTo(from, Hdr(T_PROBE_ACK, t8))
    else if t = T_PROBE_ACK then
    begin
      Peer := from;
      for i := 1 to 3 do
        Sock.SendTo(Peer, Hdr(T_SELECT, t8));
      Exit(True);
    end;
  end;
end;

constructor TP2PResponder.Create(ASock: TP2PSock; const ATok, PeerJson: string);
var
  c: TStringArray;
  i: Integer;
begin
  FSock := ASock;
  FTok := Copy(ATok, 1, 8);
  FLock := SyncObjs.TCriticalSection.Create;
  c := ParseCands(PeerJson);
  for i := 0 to High(c) do
  begin
    SetLength(FPeers, Length(FPeers) + 1);
    if not MakeAddr(c[i], FPeers[High(FPeers)]) then
      SetLength(FPeers, Length(FPeers) - 1);
  end;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TP2PResponder.Destroy;
begin
  Terminate;
  WaitFor;
  FLock.Free;
  inherited Destroy;
end;

procedure TP2PResponder.Execute;
var
  tp: QWord;
  i: Integer;
  from: TInetSockAddr;
  d: string;
  t: Byte;
begin
  tp := 0;
  FSock.SetTimeout(20);
  while not Terminated do
  begin
    // máy này cũng bắn thăm dò để NAT của mình mở đường cho gói của máy kia (tối đa ~8 giây)
    if GetTickCount64 - tp >= 100 then
    begin
      tp := GetTickCount64;
      for i := 0 to High(FPeers) do
        FSock.SendTo(FPeers[i], Hdr(T_PROBE, FTok));
    end;
    if not FSock.RecvFrom(from, d) or not GoodPkt(d, FTok, t) then
      Continue;
    FLock.Enter;
    try
      if t = T_PROBE then
      begin
        FSock.SendTo(from, Hdr(T_PROBE_ACK, FTok));
        FLast.A := from;
        FLast.Ok := True;
      end
      else if t = T_SELECT then
      begin
        FSel.A := from;
        FSel.Ok := True;
      end;
    finally
      FLock.Leave;
    end;
  end;
end;

function TP2PResponder.Chosen(out A: TInetSockAddr): Boolean;
begin
  FLock.Enter;
  try
    Result := FSel.Ok or FLast.Ok;
    if FSel.Ok then
      A := FSel.A
    else
      A := FLast.A;
  finally
    FLock.Leave;
  end;
end;

{ ---------------- luồng tin cậy trên UDP ---------------- }

type
  TSendSlot = record
    Data: string;
    Seq: LongWord;
    Sent, First: QWord;
    Rto: Integer;
    Tries: Integer;
    Used, Acked: Boolean;
  end;
  TRecvSlot = record
    Data: string;
    Seq: LongWord;
    Used: Boolean;
  end;

  { đọc socket nội bộ → hàng đợi gửi (chặn khi hàng đợi đầy = điều tiết luồng tDK1) }
  TRudpUp = class(TThread)
  public
    App: TSocket;
    Lock: TCriticalSection;
    Q: TStringList;
    QBytes: Int64;
    Dead: Boolean;
  protected
    procedure Execute; override;
  end;

type
  { hàng đợi đã sắp thứ tự → socket nội bộ (ghi có thể chặn khi phía trên bận – không làm trễ ACK) }
  TRudpDown = class(TThread)
  public
    App: TSocket;
    Lock: TCriticalSection;
    Ev: TEvent;
    Q: TStringList;
    QBytes: Int64;
    Dead: Boolean;
  protected
    procedure Execute; override;
  end;

procedure TRudpDown.Execute;
var
  s: string;
  k, i: Integer;
begin
  while not Terminated do
  begin
    s := '';
    Lock.Enter;
    try
      if Q.Count > 0 then
      begin
        s := Q[0];
        Q.Delete(0);
      end;
    finally
      Lock.Leave;
    end;
    if s = '' then
    begin
      Ev.WaitFor(20);
      Continue;
    end;
    k := 1;
    while k <= Length(s) do
    begin
      i := fpSend(App, @s[k], Length(s) - k + 1, 0);
      if i <= 0 then
      begin
        Lock.Enter;
        Dead := True;
        Lock.Leave;
        Exit;
      end;
      Inc(k, i);
    end;
    Lock.Enter;
    Dec(QBytes, Length(s));
    Lock.Leave;
  end;
end;

procedure TRudpUp.Execute;
var
  buf: array[0..65535] of Byte;
  n, p, k: Integer;
  s: string;
begin
  while not Terminated do
  begin
    n := fpRecv(App, @buf[0], SizeOf(buf), 0);
    if n <= 0 then
      Break;
    p := 0;
    while p < n do
    begin
      k := n - p;
      if k > CHUNK then
        k := CHUNK;
      SetLength(s, k);
      Move(buf[p], s[1], k);
      Inc(p, k);
      // đợi khi đã có > 512 KB chưa gửi (đường chậm) – TSecConn phía trên chậm theo
      while not Terminated do
      begin
        Lock.Enter;
        try
          if QBytes < 512 * 1024 then
          begin
            Q.Add(s);
            Inc(QBytes, Length(s));
            Break;
          end;
        finally
          Lock.Leave;
        end;
        Sleep(2);
      end;
    end;
  end;
  Lock.Enter;
  Dead := True;
  Lock.Leave;
end;

constructor TRudpConn.Create(ASock: TP2PSock; const APeer: TInetSockAddr; const ATok: string; AApp: TSocket);
begin
  FSock := ASock;
  FPeer := APeer;
  FTok8 := Copy(ATok, 1, 8);
  FApp := AApp;
  FreeOnTerminate := True;
  inherited Create(False);
end;

procedure TRudpConn.Pkt(T: Byte; const Body: string);
begin
  FSock.SendTo(FPeer, Hdr(T, FTok8) + Body);
end;

procedure TRudpConn.Execute;
var
  snd: array of TSendSlot;
  rcv: array of TRecvSlot;
  up: TRudpUp;
  sndUna, sndNxt, rcvNxt: LongWord;   // gói cũ nhất chưa ACK · số gói kế tiếp · gói kế tiếp chờ nhận
  cwnd, ssth: Double;
  srtt, rttvar, rto: Integer;
  lastRecv, lastSend, lastLoss, now: QWord;
  from: TInetSockAddr;
  d, s: string;
  t: Byte;
  seq, cum: LongWord;
  sack: QWord;
  i, k, n, loss, sent: Integer;
  ackDue, fin: Boolean;
  sample: Integer;
  nSent, nRe, nRecv, nTo: Int64;
  dn: Integer;
  drained: Boolean;
  recover: LongWord;
  down: TRudpDown;
  rwnd: LongWord;
  lastDbg: QWord;

  procedure SendAck;
  var
    b: QWord;
    j: Integer;
  begin
    b := 0;
    for j := 0 to 63 do
      if rcv[(rcvNxt + 1 + LongWord(j)) mod RING].Used and (rcv[(rcvNxt + 1 + LongWord(j)) mod RING].Seq = rcvNxt + 1 + LongWord(j)) then
        b := b or (QWord(1) shl j);
    // cửa sổ nhận: còn chỗ bao nhiêu gói trong hàng đợi lên tDK1 (tối đa 2 MB)
    down.Lock.Enter;
    j := Integer((2 * 1024 * 1024 - down.QBytes) div CHUNK);
    down.Lock.Leave;
    if j < 0 then j := 0;
    Pkt(T_ACK, U32(rcvNxt) + U32(LongWord(b shr 32)) + U32(LongWord(b and $FFFFFFFF)) + U32(LongWord(j)));
    lastSend := GetTickCount64;
  end;

  procedure MarkAcked(SeqNo: LongWord);
  var
    sl: ^TSendSlot;
  begin
    sl := @snd[SeqNo mod RING];
    if not sl^.Used or sl^.Acked or (sl^.Seq <> SeqNo) then
      Exit;
    sl^.Acked := True;
    if sl^.Tries = 1 then   // mẫu RTT chỉ lấy từ gói gửi một lần (Karn)
    begin
      sample := Integer(GetTickCount64 - sl^.Sent);
      if srtt = 0 then
      begin
        srtt := sample;
        rttvar := sample div 2;
      end
      else
      begin
        rttvar := (3 * rttvar + Abs(srtt - sample)) div 4;
        srtt := (7 * srtt + sample) div 8;
      end;
      rto := srtt + 4 * rttvar;
      if rto < 150 then rto := 150;   // như TCP: tránh gửi lại oan khi máy kia bận một chút
      if rto > 3000 then rto := 3000;
    end;
    if cwnd < ssth then
      cwnd := cwnd + 1
    else
      cwnd := cwnd + 1 / cwnd;
    if cwnd > MAXWIN then
      cwnd := MAXWIN;
  end;

  procedure LossEvent(SeqNo: LongWord);
  begin
    // NewReno: một đợt mất gói (các gói gửi trước lần giảm trước) chỉ giảm cửa sổ một lần
    if SeqNo < recover then
      Exit;
    recover := sndNxt;
    lastLoss := GetTickCount64;
    ssth := cwnd * 0.7;   // như CUBIC: mất gói lẻ tẻ (Wi-Fi, 4G) không làm tụt hẳn tốc độ
    if ssth < 16 then ssth := 16;
    cwnd := ssth;
  end;

  procedure Resend(var sl: TSendSlot);
  begin
    Inc(nRe);
    Pkt(T_DATA, U32(sl.Seq) + sl.Data);
    sl.Sent := GetTickCount64;
    Inc(sl.Tries);
    sl.Rto := sl.Rto * 2;
    if sl.Rto > 3000 then sl.Rto := 3000;
    lastSend := sl.Sent;
  end;

begin
  SetLength(snd, RING);
  SetLength(rcv, RING);
  up := TRudpUp.Create(True);
  up.App := FApp;
  up.Lock := SyncObjs.TCriticalSection.Create;
  up.Q := TStringList.Create;
  up.FreeOnTerminate := False;
  up.Start;
  down := TRudpDown.Create(True);
  down.App := FApp;
  down.Lock := SyncObjs.TCriticalSection.Create;
  down.Ev := TEvent.Create(nil, False, False, '');
  down.Q := TStringList.Create;
  down.FreeOnTerminate := False;
  down.Start;
  rwnd := 64;
  loss := StrToIntDef(SysUtils.GetEnvironmentVariable('TDK_P2P_LOSS'), 0);   // thử: bỏ ngẫu nhiên % gói nhận
  sndUna := 0; sndNxt := 0; rcvNxt := 0; recover := 0;
  cwnd := 32; ssth := MAXWIN;
  srtt := 0; rttvar := 0; rto := 400;
  lastRecv := GetTickCount64; lastSend := 0; lastLoss := 0;
  fin := False;
  nSent := 0; nRe := 0; nRecv := 0; nTo := 0; lastDbg := GetTickCount64;
  FSock.SetTimeout(2);
  try
    while not Terminated and not fin do
    begin
      ackDue := False;
      // nhận hết gói đang chờ
      n := 0;
      dn := 0;
      drained := False;
      while not drained do
      begin
        if (n >= 4096) or not FSock.RecvFrom(from, d) then
        begin
          drained := n < 4096;
          Break;
        end;
        Inc(n);
        if not GoodPkt(d, FTok8, t) or (from.sin_addr.s_addr <> FPeer.sin_addr.s_addr) then
          Continue;
        if (loss > 0) and (Random(100) < loss) then
          Continue;
        FPeer.sin_port := from.sin_port;   // NAT đổi cổng giữa chừng
        lastRecv := GetTickCount64;
        Inc(nRecv);
        case t of
          T_DATA:
            if Length(d) >= 14 then
            begin
              seq := GetU32(d, 11);
              if (seq >= rcvNxt) and (seq < rcvNxt + RING - 1) and not (rcv[seq mod RING].Used and (rcv[seq mod RING].Seq = seq)) then
              begin
                rcv[seq mod RING].Data := Copy(d, 15, MaxInt);
                rcv[seq mod RING].Seq := seq;
                rcv[seq mod RING].Used := True;
              end;
              // giao theo thứ tự cho tDK1
              while rcv[rcvNxt mod RING].Used and (rcv[rcvNxt mod RING].Seq = rcvNxt) do
              begin
                s := rcv[rcvNxt mod RING].Data;
                rcv[rcvNxt mod RING].Used := False;
                rcv[rcvNxt mod RING].Data := '';
                Inc(rcvNxt);
                down.Lock.Enter;
                down.Q.Add(s);
                Inc(down.QBytes, Length(s));
                down.Lock.Leave;
                down.Ev.SetEvent;
              end;
              ackDue := True;
              Inc(dn);
              if dn >= 2 then   // ACK mỗi 2 gói – máy gửi không phải chờ hết lượt
              begin
                SendAck;
                dn := 0;
                ackDue := False;
              end;
            end;
          T_ACK:
            if Length(d) >= 22 then
            begin
              cum := GetU32(d, 11);
              if Length(d) >= 26 then
                rwnd := GetU32(d, 23);
              sack := (QWord(GetU32(d, 15)) shl 32) or GetU32(d, 19);
              while (sndUna < cum) and (sndUna < sndNxt) do
              begin
                MarkAcked(sndUna);
                snd[sndUna mod RING].Used := False;
                snd[sndUna mod RING].Data := '';
                Inc(sndUna);
              end;
              k := -1;
              for i := 0 to 63 do
                if (sack and (QWord(1) shl i)) <> 0 then
                begin
                  MarkAcked(cum + 1 + LongWord(i));
                  k := i;
                end;
              // gửi lại nhanh: mọi lỗ hổng mà đã có ≥ 3 gói sau nó tới (theo SACK), mỗi gói tối đa một lần mỗi RTT
              if k >= 2 then
              begin
                seq := cum;
                while (seq + 3 <= cum + 1 + LongWord(k)) and (seq < sndNxt) do
                begin
                  if snd[seq mod RING].Used and not snd[seq mod RING].Acked and (snd[seq mod RING].Seq = seq) and
                    (GetTickCount64 - snd[seq mod RING].Sent > QWord(srtt + 5)) then
                  begin
                    LossEvent(seq);
                    Resend(snd[seq mod RING]);
                    snd[seq mod RING].Rto := snd[seq mod RING].Rto div 2;   // gửi lại nhanh không tính là hết giờ
                  end;
                  Inc(seq);
                end;
              end;
            end;
          T_FIN:
            fin := True;
          T_PROBE:
            Pkt(T_PROBE_ACK, '');   // máy kia chưa thấy ACK thăm dò
        end;
      end;
      if ackDue then
        SendAck;
      now := GetTickCount64;
      // hết giờ → gửi lại (chỉ khi đã đọc hết gói đang chờ – ACK nằm trong hàng đợi thì chưa phải mất)
      sent := 0;
      seq := sndUna;
      while drained and (seq < sndNxt) and (sent < 64) do
      begin
        if snd[seq mod RING].Used and not snd[seq mod RING].Acked and (now - snd[seq mod RING].Sent > QWord(snd[seq mod RING].Rto)) then
        begin
          if snd[seq mod RING].Tries > 30 then
          begin
            fin := True;   // ~ không tới được nữa
            Break;
          end;
          LossEvent(seq);
          Resend(snd[seq mod RING]);
          Inc(nTo);
          Inc(sent);
        end;
        Inc(seq);
      end;
      // gửi gói mới trong cửa sổ
      up.Lock.Enter;
      try
        k := 0;
        while (up.Q.Count > 0) and (sndNxt - sndUna < LongWord(Trunc(cwnd))) and (sndNxt - sndUna < RING - 1) and
          (sndNxt - sndUna < rwnd) and (k < BURST) do
        begin
          Inc(k);
          // không dùng "with": trường Rto trùng tên biến rto (Pascal không phân biệt hoa thường)
          snd[sndNxt mod RING].Data := up.Q[0];
          snd[sndNxt mod RING].Seq := sndNxt;
          snd[sndNxt mod RING].Sent := now;
          snd[sndNxt mod RING].First := now;
          snd[sndNxt mod RING].Rto := rto;
          snd[sndNxt mod RING].Tries := 1;
          snd[sndNxt mod RING].Used := True;
          snd[sndNxt mod RING].Acked := False;
          Dec(up.QBytes, Length(up.Q[0]));
          up.Q.Delete(0);
          Pkt(T_DATA, U32(sndNxt) + snd[sndNxt mod RING].Data);
          Inc(nSent);
          Inc(sndNxt);
          lastSend := now;
        end;
        if up.Dead and (up.Q.Count = 0) and (sndUna = sndNxt) then
          fin := True;   // phía trên đã đóng, đã gửi hết
      finally
        up.Lock.Leave;
      end;
      // giữ đường NAT mở + báo còn sống
      down.Lock.Enter;
      if down.Dead then fin := True;
      down.Lock.Leave;
      if now - lastSend > 400 then
        SendAck;
      if now - lastRecv > 15000 then
        fin := True;
      if now - lastDbg >= 2000 then
      begin
        lastDbg := now;
        Dbg(Format('rudp: sent=%d re=%d timeout=%d recv=%d cwnd=%.0f inflight=%d srtt=%d rto=%d q=%d',
          [nSent, nRe, nTo, nRecv, cwnd, sndNxt - sndUna, srtt, rto, up.QBytes]));   {noi18n}
      end;
    end;
  finally
    for i := 1 to 3 do
      Pkt(T_FIN, '');
    // đẩy nốt phần đã nhận lên tDK1 trước khi đóng
    for i := 1 to 150 do
    begin
      down.Lock.Enter;
      k := down.Q.Count;
      if down.Dead then k := 0;
      down.Lock.Leave;
      if (k = 0) and (down.QBytes <= 0) then
        Break;
      Sleep(20);
    end;
    fpShutdown(FApp, 2);
    down.Terminate;
    down.Ev.SetEvent;
    up.Terminate;
    up.WaitFor;
    down.WaitFor;
    down.Q.Free;
    down.Ev.Free;
    down.Lock.Free;
    down.Free;
    up.Q.Free;
    up.Lock.Free;
    up.Free;
    CloseSocket(FApp);
    FSock.Free;
  end;
end;

end.

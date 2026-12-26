unit tdk_audio;

{ Âm thanh máy kia (khả năng "audio", tin M_AUDIO):
  - máy được điều khiển (TAudioPump): thu tiếng đang phát ra loa – Windows WASAPI loopback (viết thẳng, ffmpeg không thu được tiếng hệ
    thống trên Windows), Linux nguồn "monitor" của PulseAudio / PipeWire qua ffmpeg – rồi ffmpeg nén Opus 64 kb/s trong Ogg, gửi từng trang Ogg.
  - máy điều khiển (TAudioPlayer): ffmpeg giải Ogg/Opus → Windows waveOut (giữ ≤ ~200 ms trong hàng đợi, trễ thì bỏ bớt) · Linux PulseAudio
    · macOS audiotoolbox.
  Không lưu âm thanh ra đĩa (trừ CLI --save-audio để thử). Luồng nền không gọi giao diện. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, Process;

type
  TAudioSend = function(const S: string): Boolean of object;

  {$IFDEF WINDOWS}
  { WAVEHDR (winmm) }
  PWaveHdrRec = ^TWaveHdrRec;
  TWaveHdrRec = record
    lpData: PAnsiChar;
    dwBufferLength, dwBytesRecorded: LongWord;
    dwUser: PtrUInt;
    dwFlags, dwLoops: LongWord;
    lpNext: PWaveHdrRec;
    reserved: PtrUInt;
  end;
  {$ENDIF}

  TAudioPump = class(TThread)
  private
    FSend: TAudioSend;
    FMic: Boolean;   // True: micro mặc định (đàm thoại) thay vì tiếng loa
    FStop: Boolean;
    FProc: TProcess;
    FLock: SyncObjs.TCriticalSection;
    FErr: string;
    procedure Drain;
    procedure OnOut(const S: string);
  protected
    procedure Execute; override;
  public
    constructor Create(ASend: TAudioSend; AMic: Boolean = False);
    destructor Destroy; override;
    procedure StopPump;
    property Err: string read FErr;
  end;

  TAudioPlayer = class(TThread)
  private
    FQ: TStringList;
    FQBytes: Integer;
    FLock: SyncObjs.TCriticalSection;
    FWake: TEvent;
    FStop: Boolean;
    FProc: TProcess;
    FPLock: SyncObjs.TCriticalSection;
    {$IFDEF WINDOWS}
    FWo: THandle;
    FHdr: array[0..31] of TWaveHdrRec;
    FBlk: array[0..31] of string;
    FPend: string;
    {$ENDIF}
    procedure OnPcm(const S: string);
  protected
    procedure Execute; override;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Feed(const S: string);
    procedure StopPlayer;
  end;

{ máy này thu được tiếng đang phát không (nhớ kết quả 60 giây) }
function AudioCaptureAvailable: Boolean;
{ như trên nhưng thử lại ngay và trả lý do khi không được (CLI --audio-check) }
function AudioCaptureCheck(out Why: string): Boolean;
{ gói Ogg mở đầu một luồng Opus mới (có OpusHead) – máy điều khiển chỉ bắt đầu phát từ gói này }
function IsAudioStreamStart(const S: string): Boolean;
{ được mở bộ phát mới cho luồng vừa bắt đầu không (tối đa 1 lần / giây – máy kia gửi OpusHead liên tục không làm ta mở / đóng ffmpeg liên tục) }
function AudioRestartAllowed(var LastAt: QWord): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows, ActiveX,{$ENDIF}
  tdk_tools, tdk_recorder;

function IsAudioStreamStart(const S: string): Boolean;
begin
  Result := (Copy(S, 1, 4) = 'OggS') and (Pos('OpusHead', S) > 0);
end;

function AudioRestartAllowed(var LastAt: QWord): Boolean;
var
  t: QWord;
begin
  t := GetTickCount64;
  Result := (LastAt = 0) or (t - LastAt >= 1000);
  if Result then
    LastAt := t;
end;

function EncArgs(Voice: Boolean = False): TStringArray;
begin
  if Voice then   // giọng nói: 32 kb/s, chế độ voip của Opus
    Result := ['-c:a', 'libopus', '-b:a', '32k', '-application', 'voip', '-frame_duration', '20', '-f', 'ogg',   {noi18n}
      '-page_duration', '20000', '-flush_packets', '1', 'pipe:1']   {noi18n}
  else
  Result := ['-c:a', 'libopus', '-b:a', '64k', '-application', 'lowdelay', '-frame_duration', '20', '-f', 'ogg',   {noi18n}
    '-page_duration', '20000', '-flush_packets', '1', 'pipe:1'];   {noi18n}
end;

procedure HideProc(P: TProcess);
begin
  P.Options := [poUsePipes, poNoConsole];
  P.ShowWindow := swoHIDE;
end;

{$IFDEF WINDOWS}
{ ---------------- WASAPI (Core Audio) – chỉ phần cần cho thu loopback ---------------- }
const
  CLSID_MMDeviceEnumerator: TGUID = '{BCDE0395-E52F-467C-8E3D-C4579291692E}';
  IID_IMMDeviceEnumerator: TGUID = '{A95664D2-9614-4F35-A746-DE8DB63617E6}';
  IID_IAudioClient: TGUID = '{1CB9AD4C-DBFA-4C32-B178-C2F568A703B2}';
  IID_IAudioCaptureClient: TGUID = '{C8ADBD64-E71E-48A0-A4DE-185C395CD317}';
  KSDATAFORMAT_SUBTYPE_IEEE_FLOAT: TGUID = '{00000003-0000-0010-8000-00AA00389B71}';
  eRender = 0;
  eConsole = 0;
  AUDCLNT_SHAREMODE_SHARED = 0;
  AUDCLNT_STREAMFLAGS_LOOPBACK = $00020000;
  AUDCLNT_BUFFERFLAGS_SILENT = 2;
  WAVE_FORMAT_IEEE_FLOAT = 3;
  WAVE_FORMAT_EXTENSIBLE = $FFFE;

type
  PWaveFmt = ^TWaveFmt;
  TWaveFmt = packed record
    wFormatTag, nChannels: Word;
    nSamplesPerSec, nAvgBytesPerSec: DWORD;
    nBlockAlign, wBitsPerSample, cbSize: Word;
    // WAVEFORMATEXTENSIBLE (cbSize ≥ 22)
    wValidBits: Word;
    dwChannelMask: DWORD;
    SubFormat: TGUID;
  end;

  IMMDevice = interface(IUnknown)
    ['{D666063F-1587-4E43-81F1-B948E807363F}']
    function Activate(const iid: TGUID; dwClsCtx: DWORD; pParams: Pointer; out ppInterface): HRESULT; stdcall;
    function OpenPropertyStore(stgmAccess: DWORD; out ppProperties: IUnknown): HRESULT; stdcall;
    function GetId(out ppstrId: PWideChar): HRESULT; stdcall;
    function GetState(out pdwState: DWORD): HRESULT; stdcall;
  end;

  IMMDeviceEnumerator = interface(IUnknown)
    ['{A95664D2-9614-4F35-A746-DE8DB63617E6}']
    function EnumAudioEndpoints(dataFlow: DWORD; dwStateMask: DWORD; out ppDevices: IUnknown): HRESULT; stdcall;
    function GetDefaultAudioEndpoint(dataFlow: DWORD; role: DWORD; out ppEndpoint: IMMDevice): HRESULT; stdcall;
    function GetDevice(pwstrId: PWideChar; out ppDevice: IMMDevice): HRESULT; stdcall;
    function RegisterEndpointNotificationCallback(pClient: IUnknown): HRESULT; stdcall;
    function UnregisterEndpointNotificationCallback(pClient: IUnknown): HRESULT; stdcall;
  end;

  IAudioClient = interface(IUnknown)
    ['{1CB9AD4C-DBFA-4C32-B178-C2F568A703B2}']
    function Initialize(ShareMode: DWORD; StreamFlags: DWORD; hnsBufferDuration: Int64; hnsPeriodicity: Int64;
      pFormat: PWaveFmt; AudioSessionGuid: PGUID): HRESULT; stdcall;
    function GetBufferSize(out NumBufferFrames: UINT32): HRESULT; stdcall;
    function GetStreamLatency(out phnsLatency: Int64): HRESULT; stdcall;
    function GetCurrentPadding(out NumPaddingFrames: UINT32): HRESULT; stdcall;
    function IsFormatSupported(ShareMode: DWORD; pFormat: PWaveFmt; out ppClosestMatch: PWaveFmt): HRESULT; stdcall;
    function GetMixFormat(out ppDeviceFormat: PWaveFmt): HRESULT; stdcall;
    function GetDevicePeriod(out phnsDefault: Int64; out phnsMinimum: Int64): HRESULT; stdcall;
    function Start: HRESULT; stdcall;
    function Stop: HRESULT; stdcall;
    function Reset: HRESULT; stdcall;
    function SetEventHandle(eventHandle: THandle): HRESULT; stdcall;
    function GetService(const riid: TGUID; out ppv): HRESULT; stdcall;
  end;

  IAudioCaptureClient = interface(IUnknown)
    ['{C8ADBD64-E71E-48A0-A4DE-185C395CD317}']
    function GetBuffer(out ppData: PByte; out NumFramesToRead: UINT32; out pdwFlags: DWORD; pu64DevicePosition: PUInt64;
      pu64QPCPosition: PUInt64): HRESULT; stdcall;
    function ReleaseBuffer(NumFramesRead: UINT32): HRESULT; stdcall;
    function GetNextPacketSize(out pNumFramesInNextPacket: UINT32): HRESULT; stdcall;
  end;

{ waveOut (winmm) }
type
  PWaveHdr = PWaveHdrRec;
  TWaveHdr = TWaveHdrRec;
  TPcmFmt = packed record
    wFormatTag, nChannels: Word;
    nSamplesPerSec, nAvgBytesPerSec: DWORD;
    nBlockAlign, wBitsPerSample, cbSize: Word;
  end;

const
  WHDR_DONE = 1;
  WAVE_MAPPER = UINT(-1);

function waveOutOpen(phwo: PHandle; uDeviceID: UINT; pwfx: Pointer; dwCallback, dwInstance: PtrUInt; fdwOpen: DWORD): UINT; stdcall; external 'winmm.dll';
function waveOutPrepareHeader(hwo: THandle; pwh: PWaveHdr; cbwh: UINT): UINT; stdcall; external 'winmm.dll';
function waveOutUnprepareHeader(hwo: THandle; pwh: PWaveHdr; cbwh: UINT): UINT; stdcall; external 'winmm.dll';
function waveOutWrite(hwo: THandle; pwh: PWaveHdr; cbwh: UINT): UINT; stdcall; external 'winmm.dll';
function waveOutReset(hwo: THandle): UINT; stdcall; external 'winmm.dll';
function waveOutClose(hwo: THandle): UINT; stdcall; external 'winmm.dll';

{ mở thu loopback của loa mặc định; Rate = tần số trộn của Windows (thường 48000 / 44100) }
function OpenLoopback(out Client: IAudioClient; out Cap: IAudioCaptureClient; out Fmt: TWaveFmt; out Err: string): Boolean;
var
  en: IMMDeviceEnumerator;
  dev: IMMDevice;
  pf: PWaveFmt;
  hr: HRESULT;
begin
  Result := False;
  Client := nil;
  Cap := nil;
  FillChar(Fmt, SizeOf(Fmt), 0);
  hr := CoCreateInstance(CLSID_MMDeviceEnumerator, nil, CLSCTX_ALL, IID_IMMDeviceEnumerator, en);
  if Failed(hr) then
  begin
    Err := Format('MMDeviceEnumerator %x', [hr]);   {noi18n}
    Exit;
  end;
  hr := en.GetDefaultAudioEndpoint(eRender, eConsole, dev);
  if Failed(hr) or (dev = nil) then
  begin
    Err := Format('no render endpoint %x', [hr]);   {noi18n}
    Exit;
  end;
  hr := dev.Activate(IID_IAudioClient, CLSCTX_ALL, nil, Client);
  if Failed(hr) then
  begin
    Err := Format('IAudioClient %x', [hr]);   {noi18n}
    Exit;
  end;
  pf := nil;
  hr := Client.GetMixFormat(pf);
  if Failed(hr) or (pf = nil) then
  begin
    Err := Format('GetMixFormat %x', [hr]);   {noi18n}
    Exit;
  end;
  try
    Move(pf^, Fmt, Min(SizeOf(Fmt), 18 + pf^.cbSize));
    hr := Client.Initialize(AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK, 2000000 {200 ms}, 0, pf, nil);
  finally
    CoTaskMemFree(pf);
  end;
  if Failed(hr) then
  begin
    Err := Format('Initialize loopback %x', [hr]);   {noi18n}
    Exit;
  end;
  hr := Client.GetService(IID_IAudioCaptureClient, Cap);
  if Failed(hr) then
  begin
    Err := Format('IAudioCaptureClient %x', [hr]);   {noi18n}
    Exit;
  end;
  Result := True;
end;

function FmtIsFloat(const F: TWaveFmt): Boolean;
begin
  Result := (F.wFormatTag = WAVE_FORMAT_IEEE_FLOAT) or
    ((F.wFormatTag = WAVE_FORMAT_EXTENSIBLE) and (F.cbSize >= 22) and IsEqualGUID(F.SubFormat, KSDATAFORMAT_SUBTYPE_IEEE_FLOAT));
end;

{ khung thu (định dạng trộn của Windows) → PCM s16le 2 kênh }
function ToS16Stereo(Data: PByte; Frames: Integer; const F: TWaveFmt; Silent: Boolean): string;
var
  i, ch, nch, bps: Integer;
  o: PSmallInt;
  v: Single;

  function Smp(Frame, C: Integer): SmallInt;
  var
    p: PByte;
  begin
    p := Data + Frame * F.nBlockAlign + C * bps;
    if FmtIsFloat(F) and (bps = 4) then
    begin
      v := PSingle(p)^;
      if v > 1 then v := 1 else if v < -1 then v := -1;
      Result := Round(v * 32767);
    end
    else if bps = 2 then
      Result := PSmallInt(p)^
    else if bps = 4 then
      Result := PLongInt(p)^ shr 16
    else if bps = 3 then
      Result := SmallInt(PWord(p + 1)^)
    else
      Result := 0;
  end;

begin
  SetLength(Result, Frames * 4);
  if Frames = 0 then
    Exit;
  if Silent or (Data = nil) then
  begin
    FillChar(Result[1], Length(Result), 0);
    Exit;
  end;
  nch := F.nChannels;
  bps := F.wBitsPerSample div 8;
  o := PSmallInt(@Result[1]);
  for i := 0 to Frames - 1 do
    for ch := 0 to 1 do
    begin
      if nch >= 2 then o^ := Smp(i, ch) else o^ := Smp(i, 0);
      Inc(o);
    end;
end;
{$ENDIF}

{ ---------------- máy được điều khiển ---------------- }

var
  GAvailTick: QWord = 0;
  GAvail: Boolean = False;

function AudioCaptureCheck(out Why: string): Boolean;
{$IFDEF WINDOWS}
var
  c: IAudioClient;
  cap: IAudioCaptureClient;
  f: TWaveFmt;
  init: HRESULT;
{$ENDIF}
{$IFDEF UNIX}
var
  o: string;
{$ENDIF}
begin
  Result := False;
  Why := '';
  if FFmpegExe = '' then
  begin
    Why := 'ffmpeg not found';   {noi18n}
    Exit;
  end;
  {$IFDEF WINDOWS}
  init := CoInitializeEx(nil, COINIT_MULTITHREADED);
  try
    Result := OpenLoopback(c, cap, f, Why);
    if Result then
      Why := Format('%d Hz, %d ch, %d bit, tag %x', [f.nSamplesPerSec, f.nChannels, f.wBitsPerSample, f.wFormatTag]);   {noi18n}
    cap := nil;
    c := nil;
  finally
    if Succeeded(init) then
      CoUninitialize;
  end;
  {$ENDIF}
  {$IFDEF LINUX}
  Result := RunCommand('pactl', ['info'], o, [poNoConsole]) and (Pos('Server', o) > 0);   {noi18n}
  if not Result then
    Why := 'no PulseAudio / PipeWire server (pactl info)';   {noi18n}
  {$ENDIF}
end;

function AudioCaptureAvailable: Boolean;
{$IFDEF WINDOWS}
var
  c: IAudioClient;
  cap: IAudioCaptureClient;
  f: TWaveFmt;
  e: string;
  init: HRESULT;
{$ENDIF}
{$IFDEF UNIX}
var
  o: string;
{$ENDIF}
begin
  if (GAvailTick <> 0) and (GetTickCount64 - GAvailTick < 60000) then
    Exit(GAvail);
  GAvail := False;
  if FFmpegExe <> '' then
  begin
    {$IFDEF WINDOWS}
    init := CoInitializeEx(nil, COINIT_MULTITHREADED);
    try
      GAvail := OpenLoopback(c, cap, f, e);
      cap := nil;
      c := nil;
    finally
      if Succeeded(init) then
        CoUninitialize;
    end;
    {$ENDIF}
    {$IFDEF LINUX}
    // có máy chủ âm thanh PulseAudio / PipeWire (pulse) đang chạy cho người dùng này
    GAvail := RunCommand('pactl', ['info'], o, [poNoConsole]) and (Pos('Server', o) > 0);   {noi18n}
    {$ENDIF}
  end;
  GAvailTick := GetTickCount64;
  Result := GAvail;
end;

{ luồng đọc riêng đầu ra ffmpeg: ống trên Windows (FPC 3.2.2) mặc định chỉ 1 KB – một luồng vừa ghi stdin vừa đọc stdout sẽ kẹt cứng khi
  ffmpeg chờ ta đọc còn ta chờ ffmpeg nhận. Đọc ở luồng này thì luồng kia ghi thoải mái; tiến trình bị dừng → Read trả 0 → luồng thoát }
type
  TPipeData = procedure(const S: string) of object;

  TPipeReader = class(TThread)
  private
    FStream: TStream;
    FOn: TPipeData;
  protected
    procedure Execute; override;
  public
    constructor CreateFor(AStream: TStream; AOn: TPipeData);
  end;

constructor TPipeReader.CreateFor(AStream: TStream; AOn: TPipeData);
begin
  FStream := AStream;
  FOn := AOn;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TPipeReader.Execute;
var
  buf: array[0..16383] of Byte;
  n: Integer;
  s: string;
begin
  while not Terminated do
  begin
    try
      n := FStream.Read(buf, SizeOf(buf));
    except
      n := 0;
    end;
    if n <= 0 then
      Break;
    SetString(s, PAnsiChar(@buf[0]), n);
    FOn(s);
  end;
end;

{ dừng tiến trình (an toàn khi gọi từ luồng khác) – gỡ mọi Read / Write đang chờ trên ống }
procedure KillProc(Lock: SyncObjs.TCriticalSection; P: TProcess);
begin
  Lock.Enter;
  try
    if (P <> nil) and P.Running then
      try
        P.Terminate(0);
      except
      end;
  finally
    Lock.Leave;
  end;
end;

constructor TAudioPump.Create(ASend: TAudioSend; AMic: Boolean);
begin
  FSend := ASend;
  FMic := AMic;
  FLock := SyncObjs.TCriticalSection.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TAudioPump.Destroy;
begin
  if not Finished then
  begin
    StopPump;
    WaitFor;
  end;
  FLock.Free;
  inherited Destroy;
end;

procedure TAudioPump.StopPump;
begin
  FStop := True;
  KillProc(FLock, FProc);
end;

procedure TAudioPump.OnOut(const S: string);
begin
  if not FStop and not FSend(S) then
  begin
    FStop := True;
    KillProc(FLock, FProc);
  end;
end;

{ stderr ffmpeg (ít, mức error) – đọc không chờ để ống không đầy }
procedure TAudioPump.Drain;
var
  buf: array[0..4095] of Byte;
  n: Integer;
  s: string;
begin
  while FProc.Stderr.NumBytesAvailable > 0 do
  begin
    n := FProc.Stderr.Read(buf, SizeOf(buf));
    if n <= 0 then
      Break;
    if Length(FErr) < 2000 then
    begin
      SetString(s, PAnsiChar(@buf[0]), n);
      FErr := FErr + s;
    end;
  end;
end;

procedure TAudioPump.Execute;
var
  {$IFDEF WINDOWS}
  client: IAudioClient;
  cap: IAudioCaptureClient;
  fmt: TWaveFmt;
  data: PByte;
  frames, pk: UINT32;
  flags: DWORD;
  t0: QWord;
  written, expect: Int64;
  pcm: string;
  init: HRESULT;
  {$ENDIF}
  e: string;
  rd: TPipeReader;
  pr: TProcess;
begin
  rd := nil;
  pr := TProcess.Create(nil);
  {$IFDEF WINDOWS}
  init := CoInitializeEx(nil, COINIT_MULTITHREADED);
  {$ENDIF}
  try
    pr.Executable := FFmpegExe;
    HideProc(pr);
    pr.PipeBufferSize := 256 * 1024;
    pr.Parameters.AddStrings(['-hide_banner', '-nostats', '-loglevel', 'error']);   {noi18n}
    if FMic then
    begin
      // micro mặc định: Windows dshow (micro đầu tiên), Linux PulseAudio / PipeWire, macOS avfoundation
      {$IFDEF WINDOWS}
      e := FirstMicDevice;
      if e = '' then
      begin
        FErr := 'no microphone';   {noi18n}
        Exit;
      end;
      pr.Parameters.AddStrings(['-f', 'dshow', '-audio_buffer_size', '40', '-i', 'audio=' + e]);   {noi18n}
      {$ELSE}
      {$IFDEF DARWIN}
      pr.Parameters.AddStrings(['-f', 'avfoundation', '-i', ':0']);   {noi18n}
      {$ELSE}
      pr.Parameters.AddStrings(['-f', 'pulse', '-fragment_size', '1920', '-i', 'default']);   {noi18n}
      {$ENDIF}
      {$ENDIF}
      pr.Parameters.AddStrings(['-nostdin', '-ac', '1', '-ar', '48000']);   {noi18n}
      pr.Parameters.AddStrings(EncArgs(True));
    end
    else
    begin
      {$IFDEF WINDOWS}
      if not OpenLoopback(client, cap, fmt, e) then
      begin
        FErr := e;
        Exit;
      end;
      pr.Parameters.AddStrings(['-f', 's16le', '-ar', IntToStr(fmt.nSamplesPerSec), '-ac', '2', '-i', 'pipe:0', '-ar', '48000']);   {noi18n}
      {$ELSE}
      // PulseAudio / PipeWire: nguồn "monitor" của loa mặc định
      pr.Parameters.AddStrings(['-nostdin', '-f', 'pulse', '-fragment_size', '1920', '-i', '@DEFAULT_MONITOR@', '-ac', '2', '-ar', '48000']);   {noi18n}
      {$ENDIF}
      pr.Parameters.AddStrings(EncArgs);
    end;
    if FStop then
      Exit;
    try
      pr.Execute;
    except
      on ex: Exception do
      begin
        FErr := ex.Message;
        Exit;
      end;
    end;
    FLock.Enter;
    FProc := pr;
    FLock.Leave;
    if FStop then
      KillProc(FLock, FProc);
    rd := TPipeReader.CreateFor(pr.Output, @OnOut);
    {$IFDEF WINDOWS}
    if not FMic then
    begin
      client.Start;
      t0 := GetTickCount64;
      written := 0;
      while not FStop and not Terminated and pr.Running do
      begin
        // gói thu được → PCM s16 stereo → stdin ffmpeg (luồng đọc riêng lấy Opus ra)
        pk := 0;
        while not FStop and Succeeded(cap.GetNextPacketSize(pk)) and (pk > 0) do
        begin
          if Failed(cap.GetBuffer(data, frames, flags, nil, nil)) then
            Break;
          pcm := ToS16Stereo(data, frames, fmt, (flags and AUDCLNT_BUFFERFLAGS_SILENT) <> 0);
          cap.ReleaseBuffer(frames);
          try
            pr.Input.WriteBuffer(pcm[1], Length(pcm));
          except
            FStop := True;
            Break;
          end;
          Inc(written, frames);
        end;
        // loa im lặng: Windows không đưa gói nào → bù khoảng lặng theo đồng hồ để luồng Opus đều (không dồn trễ khi có tiếng lại)
        expect := Int64(GetTickCount64 - t0) * fmt.nSamplesPerSec div 1000;
        if expect - written > fmt.nSamplesPerSec div 10 then
        begin
          frames := expect - written - fmt.nSamplesPerSec div 50;
          pcm := ToS16Stereo(nil, frames, fmt, True);
          try
            pr.Input.WriteBuffer(pcm[1], Length(pcm));
          except
            FStop := True;
          end;
          Inc(written, frames);
        end;
        Drain;
        Sleep(10);
      end;
      client.Stop;
    end
    else
    {$ENDIF}
    while not FStop and not Terminated and pr.Running do
    begin
      Drain;
      Sleep(20);
    end;
    if not pr.Running and (FErr = '') and not FStop then
      FErr := 'ffmpeg exited';   {noi18n}
  finally
    KillProc(FLock, pr);
    try
      if pr.Running then
        pr.WaitOnExit(2000);
    except
    end;
    if rd <> nil then
    begin
      rd.WaitFor;
      rd.Free;
    end;
    FLock.Enter;
    FProc := nil;
    FLock.Leave;
    pr.Free;
    {$IFDEF WINDOWS}
    cap := nil;
    client := nil;
    if Succeeded(init) then
      CoUninitialize;
    {$ENDIF}
  end;
end;

{ ---------------- máy điều khiển ---------------- }

constructor TAudioPlayer.Create;
begin
  FQ := TStringList.Create;
  FLock := SyncObjs.TCriticalSection.Create;
  FPLock := SyncObjs.TCriticalSection.Create;
  FWake := TEvent.Create(nil, False, False, '');
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TAudioPlayer.Destroy;
begin
  if not Finished then
  begin
    StopPlayer;
    WaitFor;
  end;
  FQ.Free;
  FLock.Free;
  FPLock.Free;
  FWake.Free;
  inherited Destroy;
end;

procedure TAudioPlayer.Feed(const S: string);
begin
  FLock.Enter;
  try
    if FQBytes > 256 * 1024 then
      Exit;   // ffmpeg đứng – bỏ, không để trễ dồn
    FQ.Add(S);
    Inc(FQBytes, Length(S));
  finally
    FLock.Leave;
  end;
  FWake.SetEvent;
end;

procedure TAudioPlayer.StopPlayer;
begin
  FStop := True;
  FWake.SetEvent;
  KillProc(FPLock, FProc);
end;

{$IFDEF WINDOWS}
{ luồng đọc: PCM đã giải → khối 20 ms → waveOut; quá ~200 ms đang chờ phát thì bỏ khối (đuổi kịp thời gian thực) }
procedure TAudioPlayer.OnPcm(const S: string);
var
  i, busy: Integer;
begin
  FPend := FPend + S;
  while Length(FPend) >= 3840 do
  begin
    busy := 0;
    for i := 0 to High(FHdr) do
      if (FHdr[i].dwFlags and 2) <> 0 then   // WHDR_PREPARED
      begin
        if (FHdr[i].dwFlags and WHDR_DONE) <> 0 then
        begin
          waveOutUnprepareHeader(FWo, @FHdr[i], SizeOf(TWaveHdr));
          FHdr[i].dwFlags := 0;
        end
        else
          Inc(busy);
      end;
    if busy < 10 then
      for i := 0 to High(FHdr) do
        if FHdr[i].dwFlags = 0 then
        begin
          FBlk[i] := Copy(FPend, 1, 3840);
          FillChar(FHdr[i], SizeOf(TWaveHdr), 0);
          FHdr[i].lpData := PAnsiChar(FBlk[i]);
          FHdr[i].dwBufferLength := 3840;
          waveOutPrepareHeader(FWo, @FHdr[i], SizeOf(TWaveHdr));
          waveOutWrite(FWo, @FHdr[i], SizeOf(TWaveHdr));
          Break;
        end;
    Delete(FPend, 1, 3840);
  end;
end;
{$ELSE}
procedure TAudioPlayer.OnPcm(const S: string);
begin
end;
{$ENDIF}

procedure TAudioPlayer.Execute;
var
  p: TProcess;
  s: string;
  buf: array[0..4095] of Byte;
  rd: TPipeReader;
  {$IFDEF WINDOWS}
  wf: TPcmFmt;
  i: Integer;
  {$ENDIF}
begin
  rd := nil;
  p := TProcess.Create(nil);
  {$IFDEF WINDOWS}
  FWo := 0;
  FillChar(FHdr, SizeOf(FHdr), 0);
  FPend := '';
  {$ENDIF}
  try
    p.Executable := FFmpegExe;
    HideProc(p);
    p.PipeBufferSize := 256 * 1024;
    p.Parameters.AddStrings(['-hide_banner', '-nostats', '-loglevel', 'error', '-fflags', 'nobuffer', '-probesize', '32',   {noi18n}
      '-analyzeduration', '0', '-f', 'ogg', '-i', 'pipe:0']);   {noi18n}
    {$IFDEF WINDOWS}
    p.Parameters.AddStrings(['-f', 's16le', '-ar', '48000', '-ac', '2', '-flush_packets', '1', 'pipe:1']);   {noi18n}
    wf.wFormatTag := 1;
    wf.nChannels := 2;
    wf.nSamplesPerSec := 48000;
    wf.wBitsPerSample := 16;
    wf.nBlockAlign := 4;
    wf.nAvgBytesPerSec := 48000 * 4;
    wf.cbSize := 0;
    if waveOutOpen(@FWo, WAVE_MAPPER, @wf, 0, 0, 0) <> 0 then
    begin
      FWo := 0;
      Exit;   // máy này không có thiết bị phát
    end;
    {$ELSE}
    {$IFDEF DARWIN}
    p.Parameters.AddStrings(['-f', 'audiotoolbox', '-']);   {noi18n}
    {$ELSE}
    p.Parameters.AddStrings(['-f', 'pulse', '-buffer_duration', '60', 'tDesKit']);   {noi18n}
    {$ENDIF}
    {$ENDIF}
    if FStop then
      Exit;
    try
      p.Execute;
    except
      Exit;
    end;
    FPLock.Enter;
    FProc := p;
    FPLock.Leave;
    if FStop then
      KillProc(FPLock, p);
    {$IFDEF WINDOWS}
    rd := TPipeReader.CreateFor(p.Output, @OnPcm);
    {$ENDIF}
    while not FStop and not Terminated and p.Running do
    begin
      FWake.WaitFor(20);
      // hàng đợi → stdin ffmpeg (luồng đọc riêng lấy PCM ra nên không kẹt)
      repeat
        s := '';
        FLock.Enter;
        if FQ.Count > 0 then
        begin
          s := FQ[0];
          FQ.Delete(0);
          Dec(FQBytes, Length(s));
        end;
        FLock.Leave;
        if s <> '' then
          try
            p.Input.WriteBuffer(s[1], Length(s));
          except
            FStop := True;
          end;
      until (s = '') or FStop;
      while p.Stderr.NumBytesAvailable > 0 do
        if p.Stderr.Read(buf, SizeOf(buf)) <= 0 then
          Break;
    end;
  finally
    KillProc(FPLock, p);
    try
      if p.Running then
        p.WaitOnExit(2000);
    except
    end;
    if rd <> nil then
    begin
      rd.WaitFor;
      rd.Free;
    end;
    FPLock.Enter;
    FProc := nil;
    FPLock.Leave;
    p.Free;
    {$IFDEF WINDOWS}
    if FWo <> 0 then
    begin
      waveOutReset(FWo);
      for i := 0 to High(FHdr) do
        if (FHdr[i].dwFlags and 2) <> 0 then
          waveOutUnprepareHeader(FWo, @FHdr[i], SizeOf(TWaveHdr));
      waveOutClose(FWo);
    end;
    {$ENDIF}
  end;
end;

end.

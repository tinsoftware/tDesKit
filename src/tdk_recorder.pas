{ tDesKit – Screen Recorder (lõi, không phụ thuộc LCL – giao diện tRecord và tDesKit-cli --record-screen dùng chung).
  Bản sơ bộ (spec mục 7, Phase 2): vùng quay (capture region) tách khỏi khung xuất (output canvas) – Vừa khung (thêm viền),
  Lấp đầy (cắt bớt), Kéo giãn; FPS; chất lượng; con trỏ; micro mặc định. MP4 phân mảnh (hỏng giữa chừng vẫn mở được phần đã ghi)
  hoặc MKV. ffmpeg chạy như chương trình riêng; dừng bằng phím "q" để ffmpeg đóng tệp đúng cách.
  Chưa có (lộ trình): tạm dừng / tiếp tục, âm thanh hệ thống, webcam PiP, vẽ chú thích, đặt lịch. }
unit tdk_recorder;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, Process, tdk_capture;

type
  TRecFit = (rfFit, rfFill, rfStretch);

  TRecordOpts = record
    Region: TCapRect;
    CanvasW, CanvasH: Integer;   // 0 = giữ kích thước vùng quay
    Fit: TRecFit;
    Fps: Integer;
    Quality: Integer;            // 0 nhẹ · 1 cân bằng · 2 nét
    Cursor: Boolean;
    Mic: Boolean;
    MicDevice: string;           // Windows: tên thiết bị dshow; '' = thiết bị đầu tiên
    OutFile: string;
  end;

  TRatioPreset = record
    Name: string;
    W, H: Integer;
  end;

  TScreenRecorder = class(TThread)
  private
    FOpts: TRecordOpts;
    FProc: TProcess;
    FLock: TCriticalSection;
    FStop: Boolean;
    FErr: string;
    FOk, FEarly: Boolean;
    FStarted: QWord;
    FRunning: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(const O: TRecordOpts);
    destructor Destroy; override;
    procedure StopRec;
    function ElapsedSec: Integer;
    function Err: string;
    property Ok: Boolean read FOk;
    { ffmpeg tự dừng giữa chừng (hết chỗ, đổi màn hình…): tệp có nhưng thiếu phần sau, lý do ở Err }
    property Early: Boolean read FEarly;
    property Opts: TRecordOpts read FOpts;
    property IsRecording: Boolean read FRunning;
  end;

const
  RATIO_PRESETS: array[0..9] of TRatioPreset = (
    (Name: 'Native'; W: 0; H: 0),
    (Name: '16:9 · 1920×1080'; W: 1920; H: 1080),
    (Name: '16:9 · 1280×720'; W: 1280; H: 720),
    (Name: '16:9 · 2560×1440'; W: 2560; H: 1440),
    (Name: '16:9 · 3840×2160'; W: 3840; H: 2160),
    (Name: '9:16 · 1080×1920'; W: 1080; H: 1920),
    (Name: '1:1 · 1080×1080'; W: 1080; H: 1080),
    (Name: '4:5 · 1080×1350'; W: 1080; H: 1350),
    (Name: '4:3 · 1440×1080'; W: 1440; H: 1080),
    (Name: '21:9 · 2520×1080'; W: 2520; H: 1080));

{ tham số ffmpeg đầy đủ (không gồm đường dẫn ffmpeg) }
function RecordArgs(const O: TRecordOpts; UseDda: Boolean = False): TStringArray;
{ chuỗi bộ lọc khung xuất (không gồm nguồn) }
function CanvasFilter(const O: TRecordOpts): string;
{ tên tệp mặc định: <thư mục>/tDesKit_2026-12-21_10-30-00.mp4 }
function DefaultRecordFile(const Dir, Ext: string): string;
{ Windows: micro dshow đầu tiên ('' nếu không có) }
function FirstMicDevice: string;
{ "WxH" → W, H }
function ParseSize(const S: string; out W, H: Integer): Boolean;

implementation

uses
  StrUtils, tdk_sys, tdk_tools, tdk_i18n;

function ParseSize(const S: string; out W, H: Integer): Boolean;
var
  p: Integer;
  t: string;
begin
  t := LowerCase(StringReplace(Trim(S), '×', 'x', [rfReplaceAll]));
  p := Pos('x', t);
  W := StrToIntDef(Copy(t, 1, p - 1), 0);
  H := StrToIntDef(Copy(t, p + 1, MaxInt), 0);
  Result := (p > 0) and (W > 0) and (H > 0);
end;

function DefaultRecordFile(const Dir, Ext: string): string;
var
  n: Integer;
begin
  Result := IncludeTrailingPathDelimiter(Dir) + 'tDesKit_' + FormatDateTime('yyyy-mm-dd_hh-nn-ss', Now) + Ext;   {noi18n}
  // hai lần quay trong cùng một giây (ffmpeg chạy với -y) không được đè lên nhau
  n := 2;
  while FileExists(Result) do
  begin
    Result := IncludeTrailingPathDelimiter(Dir) + 'tDesKit_' + FormatDateTime('yyyy-mm-dd_hh-nn-ss', Now) + '_' + IntToStr(n) + Ext;   {noi18n}
    Inc(n);
  end;
end;

function CanvasFilter(const O: TRecordOpts): string;
var
  cw, ch: string;
begin
  if (O.CanvasW <= 0) or (O.CanvasH <= 0) then
    Exit('crop=trunc(iw/2)*2:trunc(ih/2)*2');   // yuv420p cần chiều chẵn – bỏ 1 px lẻ, không kéo giãn   {noi18n}
  cw := IntToStr(EvenDown(O.CanvasW));
  ch := IntToStr(EvenDown(O.CanvasH));
  case O.Fit of
    rfFill:
      Result := 'scale=' + cw + ':' + ch + ':force_original_aspect_ratio=increase:flags=lanczos,crop=' + cw + ':' + ch;   {noi18n}
    rfStretch:
      Result := 'scale=' + cw + ':' + ch + ':flags=lanczos';   {noi18n}
  else
    Result := 'scale=' + cw + ':' + ch + ':force_original_aspect_ratio=decrease:flags=lanczos,pad=' + cw + ':' + ch +
      ':(ow-iw)/2:(oh-ih)/2:color=black';   {noi18n}
  end;
end;

function FirstMicDevice: string;
{$IFDEF WINDOWS}
var
  outp, ln: string;
  L: TStringList;
  i, a, b: Integer;
{$ENDIF}
begin
  Result := '';
  {$IFDEF WINDOWS}
  if FFmpegExe = '' then
    Exit;
  RunCapture(FFmpegExe, ['-hide_banner', '-list_devices', 'true', '-f', 'dshow', '-i', 'dummy'], outp, 10000);
  L := TStringList.Create;
  try
    L.Text := outp;
    for i := 0 to L.Count - 1 do
    begin
      ln := L[i];
      if Pos('(audio)', ln) > 0 then
      begin
        a := Pos('"', ln);
        b := PosEx('"', ln, a + 1);
        if (a > 0) and (b > a) then
          Exit(Copy(ln, a + 1, b - a - 1));
      end;
    end;
  finally
    L.Free;
  end;
  {$ENDIF}
end;

procedure Add(var A: TStringArray; const Items: array of string);
var
  i: Integer;
begin
  for i := 0 to High(Items) do
  begin
    SetLength(A, Length(A) + 1);
    A[High(A)] := Items[i];
  end;
end;

function RecordArgs(const O: TRecordOpts; UseDda: Boolean): TStringArray;
var
  inp: TStringArray;
  flt, vf, crf, ext{$IFDEF WINDOWS}, dev{$ENDIF}: string;
  mi: Integer;
  rel: TCapRect;
  fps: Integer;
begin
  fps := O.Fps;
  if fps < 1 then
    fps := 30;
  if UseDda and MonitorOf(O.Region, ListMonitors, mi, rel) then
    inp := DdaInputArgs(mi, rel, fps, O.Cursor, flt)
  else
    inp := CaptureInputArgs(O.Region, fps, O.Cursor, flt);
  Result := ['-hide_banner', '-loglevel', 'error', '-y'];   // không dùng -thread_queue_size: ffmpeg mới (bản tải về Windows) báo lỗi với tùy chọn này
  Add(Result, inp);
  if O.Mic then
  begin
    {$IFDEF WINDOWS}
    dev := O.MicDevice;
    if dev = '' then
      dev := FirstMicDevice;
    Add(Result, ['-f', 'dshow', '-i', 'audio=' + dev]);
    {$ELSE}
    {$IFDEF DARWIN}
    Add(Result, ['-f', 'avfoundation', '-i', ':0']);
    {$ELSE}
    Add(Result, ['-f', 'pulse', '-i', 'default']);
    {$ENDIF}
    {$ENDIF}
  end;
  vf := CanvasFilter(O) + ',format=yuv420p';
  if flt <> '' then
    vf := flt + ',' + vf;
  case O.Quality of
    0: crf := '28';
    2: crf := '18';
  else
    crf := '23';
  end;
  Add(Result, ['-map', '0:v', '-vf', vf, '-r', IntToStr(fps), '-c:v', 'libx264', '-preset', 'veryfast', '-crf', crf]);
  if O.Mic then
    Add(Result, ['-map', '1:a', '-c:a', 'aac', '-b:a', '160k']);
  ext := LowerCase(ExtractFileExt(O.OutFile));
  if ext = '.mp4' then
    Add(Result, ['-movflags', '+frag_keyframe+empty_moov+default_base_moof']);
  Add(Result, [O.OutFile]);
end;

{ ---------------- TScreenRecorder ---------------- }

constructor TScreenRecorder.Create(const O: TRecordOpts);
begin
  FOpts := O;
  FLock := TCriticalSection.Create;
  FreeOnTerminate := False;
  FRunning := True;
  inherited Create(False);
end;

destructor TScreenRecorder.Destroy;
begin
  StopRec;
  WaitFor;
  FLock.Free;
  inherited Destroy;
end;

procedure TScreenRecorder.StopRec;
begin
  FStop := True;
end;

function TScreenRecorder.ElapsedSec: Integer;
begin
  if FStarted = 0 then
    Exit(0);
  Result := (GetTickCount64 - FStarted) div 1000;
end;

function TScreenRecorder.Err: string;
begin
  FLock.Enter;
  Result := FErr;
  FLock.Leave;
end;

procedure TScreenRecorder.Execute;
var
  a: TStringArray;
  i, n: Integer;
  buf: array[0..4095] of Char;
  log, q: string;
  t: QWord;
  attempt: Integer;
begin
  log := '';
  try
    if FFmpegExe = '' then
    begin
      FErr := _('Chưa có ffmpeg trên máy này.');
      Exit;
    end;
    ForceDirectories(ExtractFileDir(FOpts.OutFile));
    // Windows: gdigrab (nhận biết DPI) trước; ffmpeg thoát ngay (VD "Failed to capture image") thì thử Desktop Duplication
    for attempt := 1 to {$IFDEF WINDOWS}2{$ELSE}1{$ENDIF} do
    begin
      a := RecordArgs(FOpts, attempt = 2);
      FreeAndNil(FProc);
      FProc := TProcess.Create(nil);
      FProc.Executable := FFmpegExe;
      for i := 0 to High(a) do
        FProc.Parameters.Add(a[i]);
      FProc.Options := [poUsePipes, poNoConsole, poStderrToOutPut];
      FProc.ShowWindow := swoHIDE;
      if attempt = 1 then
        FFmpegEnv(FProc.Environment);
      try
        FProc.Execute;
      except
        on E: Exception do
        begin
          FErr := E.Message;
          Exit;
        end;
      end;
      t := GetTickCount64;
      FStarted := t;   // đồng hồ quay tính từ lúc ffmpeg chạy, không phải sau lúc chờ kiểm tra
      while FProc.Running and not FStop and (GetTickCount64 - t < 2500) do
        Sleep(50);
      if FProc.Running or FStop then
        Break;
      while FProc.Output.NumBytesAvailable > 0 do
      begin
        n := FProc.Output.Read(buf, SizeOf(buf));
        if n <= 0 then
          Break;
        log := Copy(log + Copy(string(buf), 1, n), 1, 8000);
      end;
    end;
    if GetEnvironmentVariable('TDK_DEBUG') = '1' then
      WriteLn(StdErr, '[tdk] ffmpeg ', FProc.Parameters.DelimitedText);   {noi18n}
    while FProc.Running and not FStop do
    begin
      n := FProc.Output.NumBytesAvailable;
      if n > 0 then
      begin
        if n > SizeOf(buf) then
          n := SizeOf(buf);
        n := FProc.Output.Read(buf, n);
        if n > 0 then
          log := Copy(log + Copy(string(buf), 1, n), 1, 8000);
      end
      else
        Sleep(50);
    end;
    if FProc.Running then
    begin
      q := 'q';
      try
        FProc.Input.Write(q[1], 1);   // ffmpeg đóng tệp đúng cách (MP4 có chỉ mục)
      except
      end;
      t := GetTickCount64;
      while FProc.Running and (GetTickCount64 - t < 30000) do   // mã hóa nặng (4K60) cần thời gian xả hàng đợi – giết sớm là MKV hỏng chỉ mục
      begin
        if FProc.Output.NumBytesAvailable > 0 then
          FProc.Output.Read(buf, SizeOf(buf));
        Sleep(50);
      end;
      if FProc.Running then
        FProc.Terminate(0);
    end;
    // ffmpeg thoát sớm (lỗi): đọc nốt thông báo còn trong ống
    try
      while FProc.Output.NumBytesAvailable > 0 do
      begin
        n := FProc.Output.Read(buf, SizeOf(buf));
        if n <= 0 then
          Break;
        log := Copy(log + Copy(string(buf), 1, n), 1, 8000);
      end;
    except
    end;
    FOk := FileExists(FOpts.OutFile) and (FileSizeOf(FOpts.OutFile) > 0);
    FEarly := FOk and not FStop and (FProc.ExitStatus <> 0);
    if not FOk or FEarly then
    begin
      FLock.Enter;
      FErr := Trim(log) + ' [ffmpeg ' + IntToStr(FProc.ExitStatus) + ']';   {noi18n}
      if FErr = '' then
        FErr := _('ffmpeg không ghi được tệp.');
      FLock.Leave;
    end;
  finally
    FreeAndNil(FProc);
    FRunning := False;
  end;
end;

end.

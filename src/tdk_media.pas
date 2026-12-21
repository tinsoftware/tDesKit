{ tDesKit – làm việc với media qua ffmpeg (tiến trình riêng): đọc thông tin, lấy khung hình, lấy dạng sóng,
  chạy ffmpeg trong luồng nền có tiến độ (TFFTask), phát thử bằng ffplay. Không phụ thuộc LCL.
  Luồng nền không gọi ngược vào giao diện: giao diện hỏi Pct / Finished theo bộ đếm giờ. }
unit tdk_media;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Process;

type
  TMediaInfo = record
    Ok: Boolean;
    Duration: Double;       // giây
    Width, Height: Integer;
    Fps: Double;
    HasVideo, HasAudio: Boolean;
  end;

  TPeaks = array of Single;   // 0..1, mỗi phần tử = biên độ lớn nhất của một đoạn

  { TFFTask – chạy một lệnh ffmpeg trong luồng nền; Total (giây) để tính phần trăm từ -progress }

  TFFTask = class(TThread)
  private
    FExe: string;
    FArgs: TStringList;
    FTotal: Double;
    FPct: Double;
    FOk: Boolean;
    FErr: string;
    FTail: TStringList;
    FCancel: Boolean;
    FFinished: Boolean;
    FProc: TObject;
    procedure Line(const S: string);
  protected
    procedure Execute; override;
  public
    { Args KHÔNG gồm tên chương trình; tự thêm -y -hide_banner -nostats -progress pipe:1 }
    constructor Create(const Exe: string; const Args: array of string; TotalSec: Double);
    destructor Destroy; override;
    procedure Cancel;
    property Pct: Double read FPct;            // 0..100
    property Ok: Boolean read FOk;
    property Err: string read FErr;
    property Finished: Boolean read FFinished;
  end;

function Probe(const FN: string): TMediaInfo;
{ chạy ffmpeg đồng bộ (việc ngắn: ảnh, khung hình); False + Err (vài dòng cuối) nếu lỗi }
function FFRun(const Args: array of string; out Err: string): Boolean;
{ khung hình tại T giây → PNG, thu vừa MaxW × MaxH (0 = giữ nguyên); VF thêm trước khi thu (có thể '') }
function GrabFrame(const Src: string; T: Double; const VF: string; MaxW, MaxH: Integer; const Dst: string;
  out Err: string): Boolean;
{ dạng sóng: Count đoạn đều nhau trên toàn file (đọc PCM 8 kHz mono) }
function AudioPeaks(const Src: string; Count: Integer; out Peaks: TPeaks; out Err: string): Boolean;
{ đường dẫn dùng trong bộ lọc ffmpeg (ass=…, fontfile=…): C:\a b\x.ass → 'C\:/a b/x.ass' }
function FilterPath(const P: string): string;
{ file tạm không trùng trong DataDir/tmp (Ext gồm dấu chấm) }
function TempName(const Ext: string): string;
procedure CleanTemp;
{ phát thử bằng ffplay từ T giây (Len > 0: chỉ phát Len giây); NoVideo: chỉ tiếng. Gọi StopPlay để dừng. }
function PlayFile(const FN: string; T, Len: Double; NoVideo: Boolean; out Err: string): Boolean;
{ như PlayFile, thêm bộ lọc âm thanh (VD atempo=0.75 – nghe chậm) và phát lặp lại đoạn đó }
function PlayFileEx(const FN: string; T, Len: Double; NoVideo: Boolean; const AF: string; Loop: Boolean; out Err: string): Boolean;
{ ffplay với tham số tự chọn (sau phần chung: -autoexit -hide_banner, cửa sổ 960, tiêu đề) – tRec thanh thời gian:
  danh sách ffconcat, -ss, tua nhanh bằng -vf setpts / -af atempo }
function PlayArgs(const Args: array of string; const Title: string; out Err: string): Boolean;
procedure StopPlay;
function Playing: Boolean;
{ 75.5 → "1:15.5"; 3725 → "1:02:05.0" }
function TimeStr(Sec: Double): string;
{ "1:02:03.5" / "75" / "1:15" → giây; sai → -1 }
function ParseTime(const S: string): Double;
{ số kiểu ffmpeg (dấu chấm thập phân) }
function FNum(V: Double): string;

implementation

uses
  Math, StrUtils, tdk_sys, tdk_tools, tdk_i18n;

var
  GPlay: TProcess = nil;
  GTempSeq: Integer = 0;

function FNum(V: Double): string;
begin
  Result := FormatFloat('0.###', V, DotFmt);
end;

function TempName(const Ext: string): string;
var
  d: string;
begin
  d := DataDir + 'tmp' + PathDelim;
  ForceDirectories(d);
  Inc(GTempSeq);
  Result := d + Format('t%x-%x-%d%s', [GetProcessID, GetTickCount64 and $FFFFFF, GTempSeq, Ext]);
end;

procedure CleanTemp;
var
  d: string;
  sr: TSearchRec;
begin
  d := DataDir + 'tmp' + PathDelim;
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) = 0 then
        DeleteFile(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
end;

function TailLines(const S: string; N: Integer): string;
var
  sl: TStringList;
  i: Integer;
begin
  sl := TStringList.Create;
  try
    sl.Text := S;
    Result := '';
    for i := Max(0, sl.Count - N) to sl.Count - 1 do
      if Trim(sl[i]) <> '' then
        Result := Result + Trim(sl[i]) + LineEnding;
    Result := Trim(Result);
  finally
    sl.Free;
  end;
end;

function FFRun(const Args: array of string; out Err: string): Boolean;
var
  a: array of string;
  i: Integer;
  o: string;
begin
  Err := '';
  if FFmpegExe = '' then
  begin
    Err := _('Chưa có ffmpeg.');
    Exit(False);
  end;
  SetLength(a, Length(Args) + 3);
  a[0] := '-y';
  a[1] := '-hide_banner';
  a[2] := '-nostdin';
  for i := 0 to High(Args) do
    a[i + 3] := Args[i];
  Result := RunCapture(FFmpegExe, a, o, 0) = 0;
  if not Result then
    Err := TailLines(o, 4);
end;

function ParseRate(const S: string): Double;
var
  p: Integer;
  a, b: Double;
begin
  Result := 0;
  p := Pos('/', S);
  if p > 0 then
  begin
    a := StrToFloatDef(Copy(S, 1, p - 1), 0, DotFmt);
    b := StrToFloatDef(Copy(S, p + 1, MaxInt), 0, DotFmt);
    if b > 0 then
      Result := a / b;
  end
  else
    Result := StrToFloatDef(S, 0, DotFmt);
end;

function Probe(const FN: string): TMediaInfo;
var
  o, k, v, l, kind: string;
  sl: TStringList;
  i, p: Integer;
begin
  Result := Default(TMediaInfo);
  if (FFprobeExe = '') or not FileExists(FN) then
    Exit;
  if RunCapture(FFprobeExe, ['-v', 'error', '-show_entries',
    'format=duration:stream=codec_type,width,height,avg_frame_rate', '-of', 'default=nw=1', FN], o, 30000) <> 0 then
    Exit;
  sl := TStringList.Create;
  try
    sl.Text := o;
    kind := '';
    for i := 0 to sl.Count - 1 do
    begin
      l := Trim(sl[i]);
      p := Pos('=', l);
      if p = 0 then
        Continue;
      k := Copy(l, 1, p - 1);
      v := Copy(l, p + 1, MaxInt);
      if k = 'codec_type' then
      begin
        kind := v;
        if v = 'video' then
          Result.HasVideo := True
        else if v = 'audio' then
          Result.HasAudio := True;
      end
      else if (k = 'width') and (kind = 'video') and (Result.Width = 0) then
        Result.Width := StrToIntDef(v, 0)
      else if (k = 'height') and (kind = 'video') and (Result.Height = 0) then
        Result.Height := StrToIntDef(v, 0)
      else if (k = 'avg_frame_rate') and (kind = 'video') and (Result.Fps = 0) then
        Result.Fps := ParseRate(v)
      else if k = 'duration' then
        Result.Duration := StrToFloatDef(v, 0, DotFmt);
    end;
  finally
    sl.Free;
  end;
  // ảnh tĩnh: ffprobe coi là "video" 1 khung, không có thời lượng
  Result.Ok := Result.HasVideo or Result.HasAudio;
end;

function GrabFrame(const Src: string; T: Double; const VF: string; MaxW, MaxH: Integer; const Dst: string;
  out Err: string): Boolean;
var
  f: string;
begin
  f := VF;
  if (MaxW > 0) and (MaxH > 0) then
  begin
    if f <> '' then
      f := f + ',';
    f := f + Format('scale=w=%d:h=%d:force_original_aspect_ratio=decrease', [MaxW, MaxH]);
  end;
  if f = '' then
    f := 'null';
  if T > 0 then
    Result := FFRun(['-ss', FNum(T), '-i', Src, '-frames:v', '1', '-vf', f, Dst], Err)
  else
    Result := FFRun(['-i', Src, '-frames:v', '1', '-vf', f, Dst], Err);
  Result := Result and FileExists(Dst);
  if (not Result) and (Err = '') then
    Err := _('Không lấy được khung hình.');
end;

function AudioPeaks(const Src: string; Count: Integer; out Peaks: TPeaks; out Err: string): Boolean;
const
  RATE = 8000;
var
  raw: string;
  fs: TFileStream;
  n, per: Int64;
  i, j, got, k, m: Integer;
  buf: array of SmallInt;
begin
  Peaks := nil;
  Result := False;
  if Count < 1 then
    Count := 1;
  raw := TempName('.pcm');
  try
    if not FFRun(['-i', Src, '-vn', '-ac', '1', '-ar', IntToStr(RATE), '-f', 's16le', '-acodec', 'pcm_s16le', raw], Err) then
      Exit;
    fs := TFileStream.Create(raw, fmOpenRead or fmShareDenyNone);
    try
      n := fs.Size div 2;
      SetLength(Peaks, Count);
      if n = 0 then
        Exit(True);
      per := Max(1, n div Count);
      SetLength(buf, per);
      for i := 0 to Count - 1 do
      begin
        got := Integer(fs.Read(buf[0], per * 2) div 2);
        m := 0;
        for j := 0 to got - 1 do
        begin
          k := Abs(buf[j]);
          if k > m then
            m := k;
        end;
        Peaks[i] := m / 32768;
        if got < per then
          Break;
      end;
      Result := True;
    finally
      fs.Free;
    end;
  finally
    DeleteFile(raw);
  end;
end;

function FilterPath(const P: string): string;
begin
  Result := StringReplace(P, '\', '/', [rfReplaceAll]);
  Result := StringReplace(Result, ':', '\:', [rfReplaceAll]);
  Result := StringReplace(Result, '''', '\''', [rfReplaceAll]);
  Result := '''' + Result + '''';
end;

function PlayFile(const FN: string; T, Len: Double; NoVideo: Boolean; out Err: string): Boolean;
begin
  Result := PlayFileEx(FN, T, Len, NoVideo, '', False, Err);
end;

function PlayFileEx(const FN: string; T, Len: Double; NoVideo: Boolean; const AF: string; Loop: Boolean; out Err: string): Boolean;
var
  exe: string;
begin
  Err := '';
  StopPlay;
  exe := FFplayExe;
  if exe = '' then
  begin
    Err := _('Chưa có ffplay (đi kèm ffmpeg) để phát thử.');
    Exit(False);
  end;
  GPlay := TProcess.Create(nil);
  GPlay.Executable := exe;
  if Loop then
  begin
    GPlay.Parameters.Add('-loop');
    GPlay.Parameters.Add('0');
  end
  else
    GPlay.Parameters.Add('-autoexit');
  if AF <> '' then
  begin
    GPlay.Parameters.Add('-af');
    GPlay.Parameters.Add(AF);
  end;
  GPlay.Parameters.Add('-hide_banner');
  GPlay.Parameters.Add('-loglevel');
  GPlay.Parameters.Add('error');
  if NoVideo then
    GPlay.Parameters.Add('-nodisp')
  else
  begin
    GPlay.Parameters.Add('-x');
    GPlay.Parameters.Add('960');
    GPlay.Parameters.Add('-window_title');
    GPlay.Parameters.Add('tDesKit');   {noi18n}
  end;
  if T > 0 then
  begin
    GPlay.Parameters.Add('-ss');
    GPlay.Parameters.Add(FNum(T));
  end;
  if Len > 0 then
  begin
    GPlay.Parameters.Add('-t');
    GPlay.Parameters.Add(FNum(Len));
  end;
  GPlay.Parameters.Add(FN);
  GPlay.Options := [poNoConsole];
  try
    GPlay.Execute;
    Result := True;
  except
    on E: Exception do
    begin
      Err := E.Message;
      FreeAndNil(GPlay);
      Result := False;
    end;
  end;
end;

function PlayArgs(const Args: array of string; const Title: string; out Err: string): Boolean;
var
  exe: string;
  i: Integer;
begin
  Err := '';
  StopPlay;
  exe := FFplayExe;
  if exe = '' then
  begin
    Err := _('Chưa có ffplay (đi kèm ffmpeg) để phát thử.');
    Exit(False);
  end;
  GPlay := TProcess.Create(nil);
  GPlay.Executable := exe;
  GPlay.Parameters.AddStrings(['-autoexit', '-hide_banner', '-loglevel', 'error', '-x', '960', '-window_title', Title]);
  for i := 0 to High(Args) do
    GPlay.Parameters.Add(Args[i]);
  GPlay.Options := [poNoConsole];
  try
    GPlay.Execute;
    Result := True;
  except
    on E: Exception do
    begin
      Err := E.Message;
      FreeAndNil(GPlay);
      Result := False;
    end;
  end;
end;

procedure StopPlay;
begin
  if GPlay = nil then
    Exit;
  if GPlay.Running then
    GPlay.Terminate(0);
  FreeAndNil(GPlay);
end;

function Playing: Boolean;
begin
  Result := (GPlay <> nil) and GPlay.Running;
end;

function TimeStr(Sec: Double): string;
var
  h, m: Integer;
  s: Double;
begin
  if Sec < 0 then
    Sec := 0;
  h := Trunc(Sec) div 3600;
  m := (Trunc(Sec) div 60) mod 60;
  s := Sec - h * 3600 - m * 60;
  if h > 0 then
    Result := Format('%d:%.2d:%s', [h, m, FormatFloat('00.0', s, DotFmt)])
  else
    Result := Format('%d:%s', [m, FormatFloat('00.0', s, DotFmt)]);
end;

function ParseTime(const S: string): Double;
var
  t: string;
  i, n: Integer;
  v: Double;
begin
  Result := -1;
  t := Trim(StringReplace(S, ',', '.', [rfReplaceAll]));
  if t = '' then
    Exit;
  n := WordCount(t, [':']);
  if (n > 3) or (Pos('::', t) > 0) or (t[1] = ':') or (t[Length(t)] = ':') then
    Exit;
  Result := 0;
  for i := 1 to n do
  begin
    v := StrToFloatDef(Trim(ExtractWord(i, t, [':'])), -1, DotFmt);
    if v < 0 then
      Exit(-1);
    Result := Result * 60 + v;
  end;
end;

{ TFFTask }

constructor TFFTask.Create(const Exe: string; const Args: array of string; TotalSec: Double);
var
  a: string;
begin
  FExe := Exe;
  FArgs := TStringList.Create;
  FArgs.Add('-y');
  FArgs.Add('-hide_banner');
  FArgs.Add('-nostdin');
  FArgs.Add('-nostats');
  FArgs.Add('-progress');
  FArgs.Add('pipe:1');
  for a in Args do
    FArgs.Add(a);
  FTotal := TotalSec;
  FTail := TStringList.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TFFTask.Destroy;
begin
  FArgs.Free;
  FTail.Free;
  inherited Destroy;
end;

procedure TFFTask.Cancel;
begin
  FCancel := True;
end;

procedure TFFTask.Line(const S: string);
var
  v: Double;
begin
  if AnsiStartsStr('out_time_us=', S) or AnsiStartsStr('out_time_ms=', S) then
  begin
    // cả hai khoá đều tính bằng micro giây (out_time_ms ghi nhầm tên từ lâu)
    v := StrToFloatDef(Copy(S, Pos('=', S) + 1, MaxInt), 0, DotFmt) / 1000000;
    if FTotal > 0 then
      FPct := EnsureRange(v / FTotal * 100, 0, 99.9);
  end
  else if (Pos('=', S) = 0) or (Pos(' ', S) > 0) then
  begin
    FTail.Add(S);
    while FTail.Count > 6 do
      FTail.Delete(0);
  end;
end;

procedure TFFTask.Execute;
var
  p: TLineProcess;
begin
  FOk := False;
  if FExe = '' then
  begin
    FErr := _('Chưa có ffmpeg.');
    FFinished := True;
    Exit;
  end;
  p := TLineProcess.Create(FExe, FArgs);
  FProc := p;
  try
    p.OnLine := @Line;
    try
      p.Start;
      while p.Pump do
      begin
        if FCancel then
        begin
          p.Stop(1500);
          Break;
        end;
        Sleep(40);
      end;
      FOk := (not FCancel) and (p.ExitCode = 0);
      if FCancel then
        FErr := _('Đã dừng.')
      else if not FOk then
        FErr := Trim(FTail.Text);
    except
      on E: Exception do
        FErr := E.Message;
    end;
  finally
    FProc := nil;
    p.Free;
  end;
  if FOk then
    FPct := 100;
  FFinished := True;
end;

finalization
  StopPlay;

end.

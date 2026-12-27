{ tDesKit – công cụ ngoài, app tự tải về ToolsDir (theo khuôn tva_ytdlp.InstallTools + tva_subs của tVideoAuto):
  - ffmpeg + ffprobe + ffplay (Windows: gói yt-dlp/FFmpeg-Builds; macOS: evermeet.cx; Linux: trình quản lý gói).
  ffmpeg quay màn hình (gdigrab / x11grab / avfoundation), nén H.264 cho Remote Desktop và giải mã ở máy điều khiển; ffprobe đọc thông tin tệp quay.
  Không phụ thuộc LCL. Thử: TDK_FFMPEG_DIR (thư mục có ffmpeg sẵn), . }
unit tdk_tools;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TToolLog = procedure(const Msg: string) of object;


function FFmpegExe: string;
function FFprobeExe: string;
function FFplayExe: string;
function FFmpegReady: Boolean;
{ tải ffmpeg / ffprobe / ffplay về ToolsDir (curl có sẵn trong Windows 10+ / macOS) }
function InstallFFmpeg(Log: TToolLog; out Err: string): Boolean;
{ ADB chính thức của Google (cài app lên TV): chỉ tải khi dùng tới, khoảng 8 MB, giữ lại đúng các tệp cần }
function AdbExe: string;
function InstallAdb(out Err: string): Boolean;

implementation

uses
  StrUtils, zipper, tdk_sys, tdk_i18n, tkit_link;

function ToolPath(const Base: string): string;
var
  d: string;
begin
  d := GetEnvironmentVariable('TDK_FFMPEG_DIR');
  if (d <> '') and FileExists(IncludeTrailingPathDelimiter(d) + ExeName(Base)) then
    Exit(IncludeTrailingPathDelimiter(d) + ExeName(Base));
  // chế độ dịch vụ (LocalSystem): không tìm ở nơi khác – thư mục người dùng / PATH có thể bị thay tệp
  if GetEnvironmentVariable('TDK_FFMPEG_ONLY') = '1' then
    Exit('');
  Result := FindTool(Base);
end;

function FFmpegExe: string;
begin
  Result := ToolPath('ffmpeg');
end;

function FFprobeExe: string;
begin
  Result := ToolPath('ffprobe');
end;

function FFplayExe: string;
begin
  Result := ToolPath('ffplay');
end;

function AdbExe: string;
begin
  Result := GetEnvironmentVariable('TDK_ADB');
  if (Result = '') or not FileExists(Result) then
    Result := FindTool('adb');
end;

function FFmpegReady: Boolean;
begin
  Result := (FFmpegExe <> '') and (FFprobeExe <> '');
end;

function Fetch(const Url, Dest: string; Log: TToolLog; out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  if Assigned(Log) then
    Log(Format(_('Đang tải %s …'), [Url]));
  // không để tải treo mãi: nối ≤ 20 giây, dưới 1 KB/giây trong 60 giây là bỏ
  Result := (RunCapture(CurlExe, ['-L', '--fail', '--retry', '3', '-sS', '--connect-timeout', '20', '--speed-time', '60',
    '--speed-limit', '1024', '-o', Dest, Url], o, 0) = 0) and
    (FileSizeOf(Dest) > 0);
  if not Result then
    Err := _('Lỗi tải: ') + Trim(o);
end;

procedure RemoveDir(const Dir: string);
begin
  // xoá bằng Pascal (không qua cmd: đường dẫn có "&", "%" bị cmd hiểu thành lệnh khác); không đi theo junction / symlink
  KitDeleteTree(Dir);
end;

{ giải nén Zip rồi chuyển các file tên Wanted (ở thư mục con bất kỳ) vào Dest; trả về số file lấy được }
function UnzipPick(const Zip, Dest: string; const Wanted: array of string): Integer;
var
  uz: TUnZipper;
  tmp, nm: string;
  found, i: Integer;

  procedure Scan(const Dir: string);
  var
    s: TSearchRec;
    w: string;
  begin
    if FindFirst(Dir + '*', faAnyFile, s) = 0 then
    try
      repeat
        if (s.Name = '.') or (s.Name = '..') then
          Continue;
        if (s.Attr and faDirectory) <> 0 then
          Scan(Dir + s.Name + PathDelim)
        else
          for w in Wanted do
            if SameText(s.Name, w) then
            begin
              if FileExists(Dest + w) then
                DeleteFile(Dest + w);
              if RenameFile(Dir + s.Name, Dest + w) then
                Inc(found);
            end;
      until FindNext(s) <> 0;
    finally
      FindClose(s);
    end;
  end;

begin
  found := 0;
  tmp := Dest + 'unzip' + PathDelim;
  ForceDirectories(tmp);
  uz := TUnZipper.Create;
  try
    uz.FileName := Zip;
    uz.OutputPath := tmp;
    uz.Examine;
    // TUnZipper không chặn "..": tên mục không được thoát ra ngoài thư mục tạm
    for i := 0 to uz.Entries.Count - 1 do
    begin
      nm := StringReplace(uz.Entries[i].ArchiveFileName, '\', '/', [rfReplaceAll]);
      if (nm = '') or (nm[1] = '/') or (Pos(':', nm) > 0) or (Pos('../', nm + '/') > 0) then
        Exit(0);
    end;
    uz.UnZipAllFiles;
  finally
    uz.Free;
  end;
  Scan(tmp);
  RemoveDir(tmp);
  DeleteFile(Zip);
  Result := found;
end;

procedure MakeExec(const FN: string);
{$IFNDEF WINDOWS}
var
  o: string;
{$ENDIF}
begin
  {$IFNDEF WINDOWS}
  RunCapture('chmod', ['+x', FN], o, 5000);
  {$IFDEF DARWIN}
  RunCapture('xattr', ['-d', 'com.apple.quarantine', FN], o, 5000);
  {$ENDIF}
  {$ENDIF}
end;

function InstallAdb(out Err: string): Boolean;
var
  d: string;
begin
  Err := '';
  if AdbExe <> '' then
    Exit(True);
  d := ToolsDir;
  ForceDirectories(d);
  Result := Fetch('https://dl.google.com/android/repository/platform-tools-latest-' +
    {$IF defined(WINDOWS)}'windows'{$ELSEIF defined(DARWIN)}'darwin'{$ELSE}'linux'{$ENDIF} + '.zip', d + 'adb.zip', nil, Err);   {noi18n}
  if not Result then
    Exit;
  UnzipPick(d + 'adb.zip', d, [ExeName('adb'){$IFDEF WINDOWS}, 'AdbWinApi.dll', 'AdbWinUsbApi.dll', 'libwinpthread-1.dll'{$ENDIF}]);
  MakeExec(d + ExeName('adb'));
  Result := AdbExe <> '';
  if not Result then
    Err := _('Không tìm thấy đủ file trong gói tải về.');
end;

function InstallFFmpeg(Log: TToolLog; out Err: string): Boolean;
var
  d: string;
begin
  Err := '';
  if FFmpegReady then
    Exit(True);
  d := ToolsDir;
  ForceDirectories(d);
  {$IF defined(WINDOWS)}
  Result := Fetch('https://github.com/yt-dlp/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip',
    d + 'ffmpeg.zip', Log, Err);
  if Result then
  begin
    if Assigned(Log) then
      Log(_('Đang giải nén ffmpeg…'));
    UnzipPick(d + 'ffmpeg.zip', d, ['ffmpeg.exe', 'ffprobe.exe', 'ffplay.exe']);
    Result := FileExists(d + 'ffmpeg.exe') and FileExists(d + 'ffprobe.exe');
    if not Result then
      Err := _('Không tìm thấy đủ file trong gói tải về.');
  end;
  {$ELSEIF defined(DARWIN)}
  Result := Fetch('https://evermeet.cx/ffmpeg/getrelease/zip', d + 'ffmpeg.zip', Log, Err) and
    (UnzipPick(d + 'ffmpeg.zip', d, ['ffmpeg']) = 1);
  if Result and Fetch('https://evermeet.cx/ffmpeg/getrelease/ffprobe/zip', d + 'ffprobe.zip', Log, Err) then
    UnzipPick(d + 'ffprobe.zip', d, ['ffprobe']);
  if Fetch('https://evermeet.cx/ffmpeg/getrelease/ffplay/zip', d + 'ffplay.zip', Log, Err) then
    UnzipPick(d + 'ffplay.zip', d, ['ffplay']);
  MakeExec(d + 'ffmpeg');
  MakeExec(d + 'ffprobe');
  MakeExec(d + 'ffplay');
  Result := FFmpegReady;
  if not Result and (Err = '') then
    Err := _('Không tìm thấy đủ file trong gói tải về.');
  {$ELSE}
  Result := False;
  Err := _('Linux: cài ffmpeg bằng trình quản lý gói (VD: sudo apt install ffmpeg) rồi mở lại.');
  {$ENDIF}
end;

end.

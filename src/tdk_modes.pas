{ tDesKit – các chế độ (theo spec: CONNECT · CAPTURE): tên, mô tả, biểu tượng và nhận chế độ theo đuôi file.
  Chỉ liệt kê chế độ đã chạy được (spec mục 23.1 – không có nút giả); thêm Chụp màn hình, Ghi âm, Truyền file… khi làm xong.
  Không phụ thuộc LCL – dùng chung cho bản giao diện và tDesKit-cli. }
unit tdk_modes;

{$mode objfpc}{$H+}

interface

type
  TMode = (mdRemote, mdRecord, mdShare, mdTv);

const
  MODE_KEYS: array[TMode] of string = ('tremote', 'trecord', 'tshare', 'ttvkit');
  MODE_NAMES: array[TMode] of string = ('tRemote', 'tRecord', 'tShare', 'tTVKit');
  { biểu tượng Lucide (scripts/gen_assets.py, màu D + B) }
  MODE_ICONS: array[TMode] of string = ('screen-share', 'circle-dot', 'presentation', 'tv');

{ "Điều khiển từ xa", "Quay màn hình" (đã dịch) }
function ModeTitle(M: TMode): string;
{ một câu mô tả ngắn (đã dịch) }
function ModeDesc(M: TMode): string;
{ chế độ hợp với file; False nếu không nhận ra đuôi file }
function ModeOfFile(const FileName: string; out M: TMode): Boolean;
{ 'tremote' → mdRemote; False nếu sai tên }
function ModeOfKey(const Key: string; out M: TMode): Boolean;

type
  TFileKind = (fkUnknown, fkVideo, fkImage, fkCamList);

function FileKindOf(const FileName: string): TFileKind;

implementation

uses
  SysUtils, tdk_i18n;

const
  EXT_VID = '.mp4 .mkv .mov .webm .avi';
  EXT_PIX = '.png .jpg .jpeg .webp .bmp';

function ModeTitle(M: TMode): string;
begin
  case M of
    mdRemote: Result := _('Điều khiển từ xa');
    mdRecord: Result := _('Quay màn hình');
    mdShare: Result := _('Trình chiếu & chia sẻ');
    mdTv: Result := _('Soạn màn hình TV');
  end;
end;

function ModeDesc(M: TMode): string;
begin
  case M of
    mdRemote: Result := _('Xem và điều khiển máy khác bằng ID – trong mạng nội bộ hoặc qua Internet; truyền tệp; cho phép máy khác điều khiển máy này. Mã hóa đầu cuối, có mật khẩu và xác nhận.');
    mdRecord: Result := _('Quay toàn màn hình, một màn hình hoặc vùng chọn chính xác X, Y, rộng, cao; khung xuất 16:9, 9:16, 1:1 không méo hình.');
    mdShare: Result := _('Trình chiếu màn hình cho nhiều người cùng xem trong mạng nội bộ bằng mã tham gia, chiếu lên TV; xem trình chiếu của máy khác.');
    mdTv: Result := _('Soạn màn hình chờ mang thương hiệu cho Android TV / Google TV: logo, nền, đồng hồ, thông báo, mã QR – xem trước ngay trên PC rồi gửi sang TV.');
  end;
end;

function InList(const Ext, List: string): Boolean;
begin
  Result := (Ext <> '') and (Pos(' ' + Ext + ' ', ' ' + List + ' ') > 0);
end;

function FileKindOf(const FileName: string): TFileKind;
var
  ext: string;
begin
  ext := LowerCase(ExtractFileExt(FileName));
  if InList(ext, EXT_VID) then
    Result := fkVideo
  else if InList(ext, EXT_PIX) then
    Result := fkImage
  else
    Result := fkUnknown;
end;

function ModeOfFile(const FileName: string; out M: TMode): Boolean;
begin
  Result := FileKindOf(FileName) = fkVideo;
  if Result then
    M := mdRecord
  else if LowerCase(ExtractFileExt(FileName)) = '.zip' then
  begin
    M := mdTv;                 // hồ sơ tTVKit – chế độ duy nhất dùng .zip
    Result := True;
  end;
end;

function ModeOfKey(const Key: string; out M: TMode): Boolean;
var
  x: TMode;
begin
  for x := Low(TMode) to High(TMode) do
    if SameText(Key, MODE_KEYS[x]) or SameText(Key, MODE_NAMES[x]) then
    begin
      M := x;
      Exit(True);
    end;
  Result := False;
end;

end.

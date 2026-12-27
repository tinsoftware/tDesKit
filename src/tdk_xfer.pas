{ tDesKit – **truyền tệp** trong phiên (SHARE): gửi tệp sang máy kia, duyệt thư mục và lấy tệp về. Đi trong cùng kênh mã hóa
  tDK1 (mỗi khung AEAD có xác thực – không cần băm lại), xen với hình: khung 32 KB, luồng gửi riêng nhường chỗ cho tin điều khiển.
  Tin (mở rộng tương thích: chỉ dùng khi máy kia báo khả năng "file" trong M_ACCEPT):
    M_FILE_OFFER {id, name, size, rel}  →  M_FILE_DATA [id u32][dữ liệu]…  →  M_FILE_END {id}  ←  M_FILE_ACK {id, ok, err, path}
    M_FILE_LIST {path} (điều khiển hỏi) ← M_FILE_LIST {path, parent, items[{n, d, s, t}], err}
    M_FILE_GET {path} (điều khiển xin) → máy được điều khiển gửi lại bằng OFFER / DATA / END.
  Máy được điều khiển: nhận vào Tải về\tDesKit (chế độ dịch vụ: C:\Users\Public\Downloads\tDesKit), cho duyệt / lấy tệp chỉ khi
  phiên có quyền điều khiển; chế độ dịch vụ chỉ cho duyệt trong C:\Users\Public (không lộ tệp ngoài quyền người dùng).
  Không phụ thuộc LCL. }
unit tdk_xfer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs;

const
  XFER_CHUNK = 32 * 1024;
  XFER_MAX = Int64(64) * 1024 * 1024 * 1024;   // 64 GB / tệp

type
  TXferSendFn = function(T: Byte; const P: string): Boolean of object;
  { True = đang có tin quan trọng hơn chờ gửi (chuột / phím / ping) – bên gửi tệp nhường }
  TXferBusyFn = function: Boolean of object;

  TXferItem = record
    Id: LongWord;
    Name, Path: string;
    Size, Done: Int64;
    Upload: Boolean;        // máy này gửi đi
    State: Integer;         // 0 đang chạy · 1 xong · 2 lỗi / huỷ
    Err: string;
    Replace: Boolean;       // (đồng bộ) thay tệp cùng tên – bản cũ vào Thùng rác
    MTime: Int64;           // (đồng bộ) giờ sửa của tệp gốc, giây Unix UTC – đặt lại cho tệp nhận
  end;
  TXferItems = array of TXferItem;

  { một tệp cần gửi: Rel = thư mục con tương đối (gửi cả thư mục, '/' ngăn cách), Dir = thư mục đích bên nhận ('' = Tải về\tDesKit) }
  TXferJob = record
    Id: LongWord;
    Path, Rel, Dir: string;
    Replace: Boolean;   // đồng bộ: thay tệp đã có bên nhận (bản cũ vào Thùng rác bên đó)
    MTime: Int64;       // đồng bộ: giờ sửa tệp gốc (giây Unix UTC)
  end;
  TXferJobs = array of TXferJob;

  { theo dõi mọi lượt truyền của một phiên (cả hai chiều) + nhận dữ liệu }
  TXferBook = class
  private
    FLock: TCriticalSection;
    FItems: TXferItems;
    FHint: Integer;
    FStreams: TList;        // song song FItems: TFileStream nhận (nil nếu gửi)
    FRecvDir: string;
    FNextId: LongWord;
    FAnyDir: Boolean;       // máy được điều khiển: nhận vào thư mục máy kia chọn (có thật, trong FRoot nếu có)
    FRoot: string;
    FAllowed: TStringList;  // máy điều khiển: chỉ các thư mục chính mình đã yêu cầu lấy về (Objects = lúc yêu cầu)
    FLastIn: QWord;         // lần cuối nhận dữ liệu tệp – quyền nhận vào thư mục đã yêu cầu hết hạn sau 2 phút yên
    function IndexOf(Id: LongWord): Integer;
    function TargetDir(const Dir, Rel: string; out Err: string): string;
  public
    constructor Create(const ARecvDir: string);
    destructor Destroy; override;
    function NewId: LongWord;
    procedure AddUpload(Id: LongWord; const Name, Path: string; Size: Int64);
    procedure Progress(Id: LongWord; Done: Int64);
    procedure Finish(Id: LongWord; Ok: Boolean; const Err, Path: string);
    { phía nhận: OFFER → mở tệp .part; DATA → ghi; END → đổi tên, trả đường dẫn }
    function OnOffer(const Json: string; out Id: LongWord; out Err: string): Boolean;
    function OnData(const P: string): Boolean;
    function OnEnd(const Json: string; out Id: LongWord; out Path, Err: string): Boolean;
    procedure CancelAll;
    function Snapshot: TXferItems;
    property RecvDir: string read FRecvDir write FRecvDir;
    { máy điều khiển: chỉ nhận tệp mình đã yêu cầu – OFFER không có "dir" chỉ được nhận khi còn lượt (máy kia bản cũ) }
    procedure AddPlainBudget(N: Integer);
  public
    StrictDir: Boolean;
    PlainBudget: Integer;
    { thư mục đích theo "dir" của OFFER: AnyDir (máy được điều khiển, giới hạn Root) hoặc AllowDir (máy điều khiển tự đăng ký) }
    procedure SetAnyDir(const ARoot: string);
    procedure AllowDir(const Dir: string);
    function AllowedNow(const D: string): Boolean;
  end;

  { luồng gửi một tệp: OFFER → DATA… → END; Backlog > 0 thì chờ (máy điều khiển có hàng đợi tin riêng) }
  TXferSender = class(TThread)
  private
    FBook: TXferBook;
    FSend: TXferSendFn;
    FJobs: TXferJobs;
    FCancel: Boolean;
    FBusy: TXferBusyFn;
    function SendOne(const J: TXferJob): Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(ABook: TXferBook; ASend: TXferSendFn; const APath: string; AId: LongWord);
    { gửi lần lượt nhiều tệp (cả thư mục) trong một luồng }
    constructor CreateJobs(ABook: TXferBook; ASend: TXferSendFn; const AJobs: TXferJobs; ABusy: TXferBusyFn = nil);
    procedure Cancel;
  end;

{ Path là tệp → một việc; là thư mục → mọi tệp bên trong (đệ quy, tối đa 100 000 tệp), Rel = tên thư mục ‖ đường dẫn con.
  Id lấy từ Book (IdMask = $80000000 cho tệp máy được điều khiển gửi), đã AddUpload sẵn để giao diện thấy cả hàng đợi }
procedure XferCollect(Book: TXferBook; const Path, Dir: string; IdMask: LongWord; var Jobs: TXferJobs);

{ thư mục nhận mặc định của máy này }
function DefaultRecvDir(ServiceMode: Boolean): string;
{ tên tệp an toàn (bỏ đường dẫn, ký tự cấm Windows), không rỗng }
function SafeFileNameOf(const S: string): string;
{ đường dẫn chưa có: "a.txt" → "a (2).txt" }
function UniquePath(const Dir, Name: string): string;
{ JSON danh sách thư mục cho M_FILE_LIST; Root <> '' = chỉ cho duyệt trong Root }
function DirListJson(const Path, Root: string): string;
{ JSON mọi tệp dưới Path (đệ quy, tối đa 50 000, bỏ liên kết): {"path","files":[{"r":"a/b.txt","s":cỡ,"m":giờ sửa Unix UTC}],"err"};
  thư mục chưa có → err "notfound" }
function TreeListJson(const Path, Root: string): string;
{ giờ sửa tệp, giây Unix UTC (0 nếu không đọc được) }
function FileMTimeUtc(const P: string): Int64;
{ một việc gửi tệp lẻ (đồng bộ): Rel = thư mục con bên nhận, Replace / MTime như TXferJob }
function XferJobFor(Book: TXferBook; const Path, Rel, Dir: string; Replace: Boolean; MTime: Int64): TXferJob;
function XferU32(V: LongWord): string;
function XferGetU32(const S: string; P: Integer): LongWord;
{ thao tác trên thư mục (cửa sổ Tệp): Op = mkdir (Path = thư mục cha, NewName = tên mới) · ren (Path = mục, NewName) · del (Path = tệp /
  thư mục cả cây). Root <> '' = chỉ trong Root. Không đụng gốc ổ đĩa / gốc Root. **Xoá chỉ do người dùng máy này** (cửa sổ Tệp, cột Máy
  này – máy được điều khiển từ chối M_FILE_OP "del"). Trash = True: đưa vào Thùng rác (Windows: SHFileOperation; Linux: chuẩn freedesktop
  ~/.local/share/Trash) – không vào được Thùng rác thì KHÔNG xoá (không lặng lẽ xoá hẳn). Err đã dịch }
function XferFileOp(const Op, Path, NewName, Root: string; Trash: Boolean; out Err: string; out Trashed: Boolean): Boolean;
{ Path nằm trong Root và không cấp nào từ Root trở xuống là junction / symlink (Root = '' → luôn True) }
function InRoot(const Path, Root: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi,{$ELSE}BaseUnix,{$ENDIF}
  StrUtils, DateUtils, fpjson, jsonparser, tdk_sys, tdk_i18n, tdk_proto;

{$IFNDEF WINDOWS}
function FileIsSymlink(const P: string): Boolean;
var
  t: RawByteString;
begin
  Result := FileGetSymLinkTarget(RawByteString(P), t);
end;
{$ENDIF}

function IsTopLevel(const P: string): Boolean;
var
  q: string;
begin
  q := ExcludeTrailingPathDelimiter(ExpandFileName(P));
  Result := (q = '') or (ExtractFileDir(q) = q) {$IFDEF WINDOWS} or (Length(q) <= 3){$ENDIF};
end;

function DelTree(const D: string): Boolean;
var
  sr: TSearchRec;
  f: string;
  {$IFNDEF WINDOWS}
  st: Stat;
  {$ENDIF}
begin
  Result := True;
  {$IFNDEF WINDOWS}
  // chính D là symlink (trỏ tới thư mục): chỉ gỡ liên kết
  if (fpLStat(PChar(ExcludeTrailingPathDelimiter(D)), st) = 0) and fpS_ISLNK(st.st_mode) then
    Exit(fpUnlink(PChar(ExcludeTrailingPathDelimiter(D))) = 0);
  {$ENDIF}
  if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faSymLink, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      f := IncludeTrailingPathDelimiter(D) + sr.Name;
      {$IFNDEF WINDOWS}
      // Linux / macOS: FindFirst đi theo symlink (báo là thư mục) – hỏi thẳng lstat; liên kết chỉ gỡ liên kết, không xoá nội dung đích
      if (fpLStat(PChar(f), st) = 0) and fpS_ISLNK(st.st_mode) then
      begin
        Result := (fpUnlink(PChar(f)) = 0) and Result;
        Continue;
      end;
      {$ENDIF}
      // Windows: junction / symlink thư mục (reparse point) – RemoveDir chỉ gỡ liên kết
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        Result := DelTree(f) and Result
      else if (sr.Attr and faDirectory) <> 0 then
        Result := RemoveDir(f) and Result
      else
        Result := SysUtils.DeleteFile(f) and Result;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  Result := RemoveDir(D) and Result;
end;

{$IFNDEF WINDOWS}
function UrlPath(const P: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(P) do
    if P[i] in ['A'..'Z', 'a'..'z', '0'..'9', '/', '-', '_', '.', '~'] then
      Result := Result + P[i]
    else
      Result := Result + '%' + IntToHex(Ord(P[i]), 2);
end;

{ Thùng rác chuẩn freedesktop (Nautilus, Dolphin… khôi phục được): ~/.local/share/Trash/files + info/<tên>.trashinfo; chỉ đổi chỗ
  trong cùng ổ đĩa (khác ổ → False, không xoá) }
function ToRecycleBin(const P: string): Boolean;
var
  base, nm, dst, info: string;
  n: Integer;
  sl: TStringList;
begin
  Result := False;
  base := IncludeTrailingPathDelimiter(EnvUtf8('XDG_DATA_HOME'));
  if base = PathDelim then
    base := IncludeTrailingPathDelimiter(EnvUtf8('HOME')) + '.local/share/';
  base := base + 'Trash/';
  if not ForceDirectories(base + 'files') or not ForceDirectories(base + 'info') then
    Exit;
  nm := ExtractFileName(ExcludeTrailingPathDelimiter(P));
  dst := nm;
  n := 1;
  while FileExists(base + 'files/' + dst) or DirectoryExists(base + 'files/' + dst) or FileExists(base + 'info/' + dst + '.trashinfo') do
  begin
    Inc(n);
    dst := nm + '.' + IntToStr(n);
  end;
  info := base + 'info/' + dst + '.trashinfo';
  sl := TStringList.Create;
  try
    sl.Add('[Trash Info]');   {noi18n}
    sl.Add('Path=' + UrlPath(ExpandFileName(ExcludeTrailingPathDelimiter(P))));   {noi18n}
    sl.Add('DeletionDate=' + FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now));   {noi18n}
    try
      sl.SaveToFile(info);
    except
      Exit;
    end;
  finally
    sl.Free;
  end;
  Result := RenameFile(ExcludeTrailingPathDelimiter(P), base + 'files/' + dst);
  if not Result then
    SysUtils.DeleteFile(info);
end;
{$ENDIF}

{$IFDEF WINDOWS}
function GetVolumeNameForVolumeMountPointW(lpszVolumeMountPoint: PWideChar; lpszVolumeName: PWideChar; cchBufferLength: DWORD): BOOL;
  stdcall; external 'kernel32.dll';

{ tổng cỡ (byte) – dừng sớm khi vượt Limit }
function TreeSize(const P: string; Limit: Int64): Int64;
var
  sr: TSearchRec;
begin
  Result := 0;
  if FindFirst(IncludeTrailingPathDelimiter(P) + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        Inc(Result, TreeSize(IncludeTrailingPathDelimiter(P) + sr.Name, Limit - Result))
      else
        Inc(Result, sr.Size);
      if Result > Limit then
        Exit;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

{ Windows tự XOÁ HẲN (không hỏi, vì FOF_NOCONFIRMATION) khi mục không vào được Thùng rác: ổ mạng / USB, ổ đã tắt Thùng rác
  (NukeOnDelete), mục lớn hơn sức chứa Thùng rác của ổ. Kiểm trước – không chắc vào được thì không xoá }
function RecycleAllowed(const P: string): Boolean;
var
  root, vol: UnicodeString;
  buf: array[0..MAX_PATH] of WideChar;
  key: HKEY;
  v, sz: DWORD;
  capMb: Int64;
  total: Int64;
begin
  Result := False;
  root := UnicodeString(ExtractFileDrive(ExpandFileName(P)));
  if (Length(root) <> 2) or (root[2] <> ':') then
    Exit;   // đường mạng \\máy\chia sẻ
  root := root + '\';
  if GetDriveTypeW(PWideChar(root)) <> DRIVE_FIXED then
    Exit;
  capMb := -1;
  if GetVolumeNameForVolumeMountPointW(PWideChar(root), @buf[0], Length(buf)) then
  begin
    vol := buf;   // \\?\Volume{GUID}\
    if (Pos('{', vol) > 0) and (Pos('}', vol) > Pos('{', vol)) then
    begin
      vol := Copy(vol, Pos('{', vol), Pos('}', vol) - Pos('{', vol) + 1);
      if RegOpenKeyExW(HKEY_CURRENT_USER, PWideChar(UnicodeString('Software\Microsoft\Windows\CurrentVersion\Explorer\BitBucket\Volume\') + vol),
        0, KEY_READ, key) = ERROR_SUCCESS then
      try
        sz := SizeOf(v);
        if (RegQueryValueExW(key, 'NukeOnDelete', nil, nil, @v, @sz) = ERROR_SUCCESS) and (v <> 0) then
          Exit;   // ổ này đặt "xoá ngay, không vào Thùng rác"
        sz := SizeOf(v);
        if RegQueryValueExW(key, 'MaxCapacity', nil, nil, @v, @sz) = ERROR_SUCCESS then
          capMb := v;
      finally
        RegCloseKey(key);
      end;
    end;
  end;
  if capMb > 0 then
  begin
    if DirectoryExists(P) then
      total := TreeSize(P, capMb * 1024 * 1024)
    else
      total := FileSizeOf(P);
    if total > capMb * 1024 * 1024 then
      Exit;
  end;
  Result := True;
end;

function ToRecycleBin(const P: string): Boolean;
var
  op: TSHFileOpStructW;
  w: UnicodeString;
begin
  if not RecycleAllowed(P) then
    Exit(False);
  w := UnicodeString(P) + #0#0;
  FillChar(op, SizeOf(op), 0);
  op.wFunc := FO_DELETE;
  op.pFrom := PWideChar(w);
  op.fFlags := FOF_ALLOWUNDO or FOF_NOCONFIRMATION or FOF_SILENT or FOF_NOERRORUI;
  Result := (SHFileOperationW(@op) = 0) and not op.fAnyOperationsAborted and not (FileExists(P) or DirectoryExists(P));
end;
{$ENDIF}

function XferFileOp(const Op, Path, NewName, Root: string; Trash: Boolean; out Err: string; out Trashed: Boolean): Boolean;
var
  p, nm, dst: string;
begin
  Result := False;
  Trashed := False;
  Err := '';
  p := ExcludeTrailingPathDelimiter(Trim(Path));
  nm := Trim(NewName);
  if (p = '') or not InRoot(p, Root) then
  begin
    Err := _('Chỉ được thao tác trong thư mục được phép.');
    Exit;
  end;
  if (Op = 'mkdir') or (Op = 'ren') then   {noi18n}
    if (nm = '') or (nm = '.') or (nm = '..') or (SafeFileNameOf(nm) <> nm) or (Length(nm) > 200) then
    begin
      Err := _('Tên không hợp lệ (không dùng \ / : * ? " < > |).');
      Exit;
    end;
  try
    if Op = 'mkdir' then   {noi18n}
    begin
      if not DirectoryExists(p) then
      begin
        Err := _('Không thấy thư mục.');
        Exit;
      end;
      dst := IncludeTrailingPathDelimiter(p) + nm;
      if FileExists(dst) or DirectoryExists(dst) then
      begin
        Err := _('Đã có mục trùng tên.');
        Exit;
      end;
      Result := CreateDir(dst);
    end
    else if Op = 'ren' then   {noi18n}
    begin
      if IsTopLevel(p) or ((Root <> '') and SameText(ExcludeTrailingPathDelimiter(ExpandFileName(p)), ExcludeTrailingPathDelimiter(ExpandFileName(Root)))) then
      begin
        Err := _('Không đổi tên / xoá được ổ đĩa hoặc thư mục gốc.');
        Exit;
      end;
      if not (FileExists(p) or DirectoryExists(p)) then
      begin
        Err := _('Không thấy tệp / thư mục.');
        Exit;
      end;
      dst := IncludeTrailingPathDelimiter(ExtractFileDir(p)) + nm;
      if (FileExists(dst) or DirectoryExists(dst)) and not SameText(dst, p) then
      begin
        Err := _('Đã có mục trùng tên.');
        Exit;
      end;
      Result := RenameFile(p, dst);
    end
    else if Op = 'del' then   {noi18n}
    begin
      if IsTopLevel(p) or ((Root <> '') and SameText(ExcludeTrailingPathDelimiter(ExpandFileName(p)), ExcludeTrailingPathDelimiter(ExpandFileName(Root)))) then
      begin
        Err := _('Không đổi tên / xoá được ổ đĩa hoặc thư mục gốc.');
        Exit;
      end;
      if not (FileExists(p) or DirectoryExists(p)) then
      begin
        Err := _('Không thấy tệp / thư mục.');
        Exit;
      end;
      if Trash then
      begin
        // chỉ vào Thùng rác; không được (ổ mạng, USB, khác ổ đĩa…) thì báo lỗi, KHÔNG xoá hẳn
        Result := ToRecycleBin(p);
        Trashed := Result;
        if not Result then
          Err := _('Không đưa vào Thùng rác được (ổ mạng, USB hoặc khác ổ đĩa) – chưa xoá gì. Xoá bằng trình quản lý tệp của máy nếu chắc chắn.');
        Exit;
      end;
      if DirectoryExists(p) and not FileExists(p) then
        Result := DelTree(p)
      else
        Result := SysUtils.DeleteFile(p);
    end
    else
      Err := 'op';   {noi18n}
  except
    on E: Exception do
      Err := E.Message;
  end;
  if not Result and (Err = '') then
    Err := _('Không thực hiện được (tệp đang mở hoặc không có quyền).');
end;

function XferU32(V: LongWord): string;
begin
  SetLength(Result, 4);
  Result[1] := Chr(V shr 24);
  Result[2] := Chr((V shr 16) and $FF);
  Result[3] := Chr((V shr 8) and $FF);
  Result[4] := Chr(V and $FF);
end;

function XferGetU32(const S: string; P: Integer): LongWord;
begin
  Result := (LongWord(Ord(S[P])) shl 24) or (LongWord(Ord(S[P + 1])) shl 16) or (LongWord(Ord(S[P + 2])) shl 8) or
    LongWord(Ord(S[P + 3]));
end;

function DefaultRecvDir(ServiceMode: Boolean): string;
var
  pub: string;
begin
  {$IFDEF WINDOWS}
  if ServiceMode then
  begin
    pub := EnvUtf8('PUBLIC');
    if pub = '' then
      pub := 'C:\Users\Public';   {noi18n}
    Exit(IncludeTrailingPathDelimiter(pub) + 'Downloads' + PathDelim + 'tDesKit' + PathDelim);   {noi18n}
  end;
  Result := IncludeTrailingPathDelimiter(EnvUtf8('USERPROFILE')) + 'Downloads' + PathDelim + 'tDesKit' + PathDelim;   {noi18n}
  {$ELSE}
  pub := '';
  Result := IncludeTrailingPathDelimiter(EnvUtf8('HOME')) + 'Downloads' + PathDelim + 'tDesKit' + PathDelim;   {noi18n}
  {$ENDIF}
end;

function SafeFileNameOf(const S: string): string;
var
  i: Integer;
  {$IFDEF WINDOWS}
  b: string;
  {$ENDIF}
begin
  Result := S;
  for i := Length(Result) downto 1 do
    if Result[i] in ['/', '\'] then
    begin
      Result := Copy(Result, i + 1, MaxInt);
      Break;
    end;
  for i := 1 to Length(Result) do
    if (Result[i] in [':', '*', '?', '"', '<', '>', '|']) or (Ord(Result[i]) < 32) then
      Result[i] := '_';
  Result := Trim(Result);
  while (Result <> '') and (Result[Length(Result)] in ['.', ' ']) do
    Delete(Result, Length(Result), 1);
  if (Result = '') or (Result = '.') or (Result = '..') then
    Result := 'file';   {noi18n}
  // tên thiết bị Windows (CON, NUL, COM1, LPT1… kể cả có đuôi) – ghi vào là ghi ra thiết bị. Chỉ máy nhận là Windows
  // ("con" là chữ tiếng Việt bình thường trên Linux)
  {$IFDEF WINDOWS}
  b := UpperCase(Result);
  if Pos('.', b) > 0 then
    b := Copy(b, 1, Pos('.', b) - 1);
  b := TrimRight(b);
  if (b = 'CON') or (b = 'PRN') or (b = 'AUX') or (b = 'NUL') or (b = 'CONIN$') or (b = 'CONOUT$') or   {noi18n}
    ((Length(b) = 4) and ((Copy(b, 1, 3) = 'COM') or (Copy(b, 1, 3) = 'LPT')) and (b[4] in ['0'..'9'])) then   {noi18n}
    Result := '_' + Result;
  {$ENDIF}
end;

function UniquePath(const Dir, Name: string): string;
var
  base, ext: string;
  n: Integer;
begin
  Result := IncludeTrailingPathDelimiter(Dir) + Name;
  if not FileExists(Result) and not FileExists(Result + '.part') then
    Exit;
  ext := ExtractFileExt(Name);
  base := Copy(Name, 1, Length(Name) - Length(ext));
  n := 2;
  repeat
    Result := IncludeTrailingPathDelimiter(Dir) + base + ' (' + IntToStr(n) + ')' + ext;
    Inc(n);
  until (not FileExists(Result) and not FileExists(Result + '.part')) or (n > 9999);
  // hết số: thêm đuôi ngẫu nhiên – không bao giờ trả tên đã có (đổi tên .part sẽ đè tệp cũ trên Linux)
  while FileExists(Result) or FileExists(Result + '.part') do
    Result := IncludeTrailingPathDelimiter(Dir) + base + ' (' + IntToHex(Random($7FFFFFFF), 8) + ')' + ext;
end;

{ Path nằm trong Root (so theo chữ) VÀ không cấp nào từ Root trở xuống là junction / symlink: chế độ dịch vụ chạy LocalSystem, một junction
  trong C:\Users\Public (người dùng thường tạo được) trỏ ra C:\ sẽ vượt giới hạn nếu chỉ so chữ. Cấp chưa có (tệp / thư mục sắp tạo) bỏ qua. }
function InRoot(const Path, Root: string): Boolean;
var
  p, r, cur: string;
  parts: TStringArray;
  i: Integer;
  {$IFDEF WINDOWS}
  a: DWORD;
  {$ENDIF}
begin
  if Root = '' then
    Exit(True);
  p := IncludeTrailingPathDelimiter(ExpandFileName(Path));
  r := IncludeTrailingPathDelimiter(ExpandFileName(Root));
  {$IFDEF WINDOWS}
  Result := Pos(LowerCase(r), LowerCase(p)) = 1;
  {$ELSE}
  Result := Pos(r, p) = 1;
  {$ENDIF}
  if not Result then
    Exit;
  parts := Copy(p, Length(r) + 1, MaxInt).Split([PathDelim]);
  cur := ExcludeTrailingPathDelimiter(r);
  for i := 0 to High(parts) do
  begin
    if parts[i] = '' then
      Continue;
    if (parts[i] = '.') or (parts[i] = '..') then
      Exit(False);
    cur := cur + PathDelim + parts[i];
    {$IFDEF WINDOWS}
    a := GetFileAttributesW(PWideChar(UnicodeString(cur)));
    if (a <> DWORD($FFFFFFFF)) and ((a and FILE_ATTRIBUTE_REPARSE_POINT) <> 0) then
      Exit(False);
    {$ELSE}
    if FileIsSymlink(cur) then
      Exit(False);
    {$ENDIF}
  end;
end;

function DirListJson(const Path, Root: string): string;
var
  o, it: TJSONObject;
  a: TJSONArray;
  sr: TSearchRec;
  p, par: string;
  {$IFDEF WINDOWS}
  c: Char;
  {$ENDIF}
begin
  o := TJSONObject.Create;
  try
    p := Path;
    if (p = '') and (Root <> '') then
      p := Root;
    if p = '' then
      {$IFDEF WINDOWS}
      p := ''   // gốc: danh sách ổ đĩa
      {$ELSE}
      p := EnvUtf8('HOME')
      {$ENDIF};
    a := TJSONArray.Create;
    o.Add('path', p);
    o.Add('items', a);
    if (p <> '') and not InRoot(p, Root) then
    begin
      o.Add('err', _('Chỉ được xem trong thư mục được phép.'));
      Exit(o.AsJSON);
    end;
    {$IFDEF WINDOWS}
    if p = '' then
    begin
      for c := 'A' to 'Z' do
        if DirectoryExists(c + ':\') then
        begin
          it := TJSONObject.Create;
          it.Add('n', c + ':\');
          it.Add('d', True);
          a.Add(it);
        end;
      o.Add('parent', '');
      Exit(o.AsJSON);
    end;
    {$ENDIF}
    par := ExtractFileDir(ExcludeTrailingPathDelimiter(p));
    if (par = ExcludeTrailingPathDelimiter(p)) {$IFDEF WINDOWS} or (Length(ExcludeTrailingPathDelimiter(p)) <= 2){$ENDIF} then
      par := '';
    if (Root <> '') and not InRoot(par, Root) then
      par := '';
    o.Add('parent', par);
    if FindFirst(IncludeTrailingPathDelimiter(p) + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faHidden) <> 0) then
          Continue;
        it := TJSONObject.Create;
        it.Add('n', sr.Name);
        it.Add('d', (sr.Attr and faDirectory) <> 0);
        if (sr.Attr and faDirectory) = 0 then
          it.Add('s', sr.Size);
        it.Add('t', FormatDateTime('yyyy-mm-dd hh:nn', FileDateToDateTime(sr.Time)));
        a.Add(it);
        if a.Count >= 5000 then
          Break;
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end
    else if not DirectoryExists(p) then
      o.Add('err', _('Không mở được thư mục.'));
    Result := o.AsJSON;
  finally
    o.Free;
  end;
end;

{ ---------------- TXferBook ---------------- }

constructor TXferBook.Create(const ARecvDir: string);
begin
  FLock := SyncObjs.TCriticalSection.Create;
  FStreams := TList.Create;
  FRecvDir := ARecvDir;
  FNextId := 1;
  FAllowed := TStringList.Create;
  FAllowed.CaseSensitive := {$IFDEF WINDOWS}False{$ELSE}True{$ENDIF};
end;

destructor TXferBook.Destroy;
begin
  CancelAll;
  FAllowed.Free;
  FStreams.Free;
  FLock.Free;
  inherited Destroy;
end;

const
  TREE_MAX_BYTES = 6 * 1024 * 1024;

function FileMTimeUtc(const P: string): Int64;
var
  a: LongInt;
begin
  a := FileAge(P);
  if a = -1 then
    Exit(0);
  Result := DateTimeToUnix(LocalTimeToUniversal(FileDateToDateTime(a)));
end;

function XferJobFor(Book: TXferBook; const Path, Rel, Dir: string; Replace: Boolean; MTime: Int64): TXferJob;
begin
  Result := Default(TXferJob);
  Result.Id := Book.NewId;
  Result.Path := Path;
  Result.Rel := Rel;
  Result.Dir := Dir;
  Result.Replace := Replace;
  Result.MTime := MTime;
  Book.AddUpload(Result.Id, IfThen(Rel = '', '', Rel + '/') + ExtractFileName(Path), Path, FileSizeOf(Path));
end;

function TreeListJson(const Path, Root: string): string;
var
  o: TJSONObject;
  arr: TJSONArray;
  base: string;
  n: Integer;
  bytes: Int64;

  procedure Walk(const D, Rel: string; Depth: Integer);
  var
    sr: TSearchRec;
    it: TJSONObject;
    r: string;
  begin
    if (Depth > 32) or (n >= 50000) or (bytes > TREE_MAX_BYTES) then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink) <> 0) then
          Continue;
        if Rel = '' then r := sr.Name else r := Rel + '/' + sr.Name;
        if (sr.Attr and faDirectory) <> 0 then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, r, Depth + 1)
        else if not AnsiEndsText('.part', sr.Name) and (n < 50000) then
        begin
          // một khung tDK1 tối đa 8 MB – dừng trước khi danh sách vượt (đánh dấu "more", máy kia báo chưa đủ)
          Inc(bytes, Length(r) * 2 + 48);
          if bytes > TREE_MAX_BYTES then
            Exit;
          it := TJSONObject.Create;
          it.Add('r', r);
          it.Add('s', sr.Size);
          it.Add('m', DateTimeToUnix(LocalTimeToUniversal(FileDateToDateTime(sr.Time))));
          arr.Add(it);
          Inc(n);
        end;
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  o := TJSONObject.Create;
  try
    base := ExcludeTrailingPathDelimiter(Path);
    o.Add('path', base);
    arr := TJSONArray.Create;
    o.Add('files', arr);
    n := 0;
    bytes := 0;
    {$IFDEF WINDOWS}
    o.Add('ci', True);   // tên tệp không phân biệt hoa thường
    {$ENDIF}
    if (base = '') or ((Root <> '') and not InRoot(base, Root)) then
      o.Add('err', 'denied')   {noi18n}
    else if not DirectoryExists(base) then
      o.Add('err', 'notfound')   {noi18n}
    else
    begin
      Walk(base, '', 0);
      if (n >= 50000) or (bytes > TREE_MAX_BYTES) then
        o.Add('more', True);
    end;
    Result := o.AsJSON;
  finally
    o.Free;
  end;
end;

procedure XferCollect(Book: TXferBook; const Path, Dir: string; IdMask: LongWord; var Jobs: TXferJobs);
var
  cnt: Integer;   // số việc thật (mảng tăng gấp đôi – không SetLength(+1) từng tệp)

  procedure Add(const F, Rel: string; Size: Int64);
  var
    j: TXferJob;
  begin
    if cnt >= 100000 then
      Exit;
    j := Default(TXferJob);
    j.Id := Book.NewId or IdMask;
    j.Path := F;
    j.Rel := Rel;
    j.Dir := Dir;
    Book.AddUpload(j.Id, IfThen(Rel = '', '', Rel + '/') + ExtractFileName(F), F, Size);
    if cnt > High(Jobs) then
      SetLength(Jobs, Length(Jobs) * 2 + 64);
    Jobs[cnt] := j;
    Inc(cnt);
  end;

  procedure Walk(const D, Rel: string; Depth: Integer);
  var
    sr: TSearchRec;
    subs: TStringList;
    k: Integer;
  begin
    if Depth > 32 then
      Exit;
    subs := TStringList.Create;
    try
      if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile, sr) = 0 then
      try
        repeat
          if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink) <> 0) then
            Continue;
          if (sr.Attr and faDirectory) <> 0 then
            subs.Add(sr.Name)
          else
            Add(IncludeTrailingPathDelimiter(D) + sr.Name, Rel, sr.Size);
        until FindNext(sr) <> 0;
      finally
        SysUtils.FindClose(sr);
      end;
      for k := 0 to subs.Count - 1 do
        Walk(IncludeTrailingPathDelimiter(D) + subs[k], Rel + '/' + subs[k], Depth + 1);
    finally
      subs.Free;
    end;
  end;

var
  p: string;
begin
  cnt := Length(Jobs);
  p := ExcludeTrailingPathDelimiter(Path);
  if DirectoryExists(p) and not FileExists(p) then
    Walk(p, ExtractFileName(p), 0)
  else if FileExists(p) then
    Add(p, '', FileSizeOf(p));
  SetLength(Jobs, cnt);
end;

procedure TXferBook.AddPlainBudget(N: Integer);
begin
  FLock.Enter;
  Inc(PlainBudget, N);
  FLock.Leave;
end;

procedure TXferBook.SetAnyDir(const ARoot: string);
begin
  FAnyDir := True;
  FRoot := ARoot;
end;

procedure TXferBook.AllowDir(const Dir: string);
var
  i: Integer;
begin
  FLock.Enter;
  try
    i := FAllowed.IndexOf(ExcludeTrailingPathDelimiter(Dir));
    if i < 0 then
      i := FAllowed.Add(ExcludeTrailingPathDelimiter(Dir));
    FAllowed.Objects[i] := TObject(PtrUInt(GetTickCount64 div 1000));
  finally
    FLock.Leave;
  end;
end;

{ thư mục đã yêu cầu lấy về còn nhận không: trong 2 phút sau khi yêu cầu, hoặc khi dữ liệu tệp vẫn đang đến (lấy cả thư mục lớn).
  Yên quá 2 phút → máy kia không tự đẩy thêm tệp vào được nữa (phải yêu cầu lại). Gọi khi giữ FLock }
function TXferBook.AllowedNow(const D: string): Boolean;
var
  i: Integer;
  now: QWord;
begin
  i := FAllowed.IndexOf(D);
  if i < 0 then
    Exit(False);
  now := GetTickCount64;
  Result := (now div 1000 - QWord(PtrUInt(FAllowed.Objects[i])) < 120) or ((FLastIn <> 0) and (now - FLastIn < 120000));
end;

{ thư mục lưu một tệp nhận: Dir (nếu được phép) ‖ các cấp của Rel đã làm sạch (không '..', không ổ đĩa / gốc) }
function TXferBook.TargetDir(const Dir, Rel: string; out Err: string): string;
var
  parts: TStringArray;
  k, n: Integer;
  c, d: string;
  ok: Boolean;
begin
  Err := '';
  Result := FRecvDir;
  d := ExcludeTrailingPathDelimiter(Trim(Dir));
  if d <> '' then
  begin
    FLock.Enter;
    try
      ok := (FAnyDir and DirectoryExists(d) and ((FRoot = '') or InRoot(d, FRoot))) or AllowedNow(d);
    finally
      FLock.Leave;
    end;
    if not ok then
    begin
      Err := _('Không được ghi vào thư mục này.');
      Exit;
    end;
    Result := d;
  end;
  parts := StringReplace(Rel, '\', '/', [rfReplaceAll]).Split(['/']);
  n := 0;
  for k := 0 to High(parts) do
  begin
    c := Trim(parts[k]);
    if (c = '') or (c = '.') or (c = '..') then
      Continue;
    Inc(n);
    if n > 32 then
      Break;
    Result := IncludeTrailingPathDelimiter(Result) + SafeFileNameOf(c);
  end;
  // giới hạn gốc (dịch vụ LocalSystem – chỉ trong Public): thư mục con "rel" có sẵn có thể là junction / symlink do người dùng thường
  // tạo trỏ ra ngoài (VD C:\Windows\System32) – kiểm cả đường dẫn cuối cùng, không chỉ "dir"
  if (FRoot <> '') and not InRoot(Result, FRoot) then
  begin
    Err := _('Không được ghi vào thư mục này.');
    Result := '';
  end;
end;

function TXferBook.NewId: LongWord;
begin
  FLock.Enter;
  Result := FNextId;
  Inc(FNextId);
  FLock.Leave;
end;

function TXferBook.IndexOf(Id: LongWord): Integer;
var
  i: Integer;
begin
  // gợi ý: lượt đang chạy thường là lượt vừa tra hoặc ngay sau (gửi thư mục 100 000 tệp, mỗi khung 32 KB tra một lần)
  for i := FHint to FHint + 1 do
    if (i >= 0) and (i <= High(FItems)) and (FItems[i].Id = Id) then
    begin
      FHint := i;
      Exit(i);
    end;
  for i := 0 to High(FItems) do
    if FItems[i].Id = Id then
    begin
      FHint := i;
      Exit(i);
    end;
  Result := -1;
end;

procedure TXferBook.AddUpload(Id: LongWord; const Name, Path: string; Size: Int64);
begin
  FLock.Enter;
  try
    SetLength(FItems, Length(FItems) + 1);
    FItems[High(FItems)] := Default(TXferItem);
    FItems[High(FItems)].Id := Id;
    FItems[High(FItems)].Name := Name;
    FItems[High(FItems)].Path := Path;
    FItems[High(FItems)].Size := Size;
    FItems[High(FItems)].Upload := True;
    FStreams.Add(nil);
  finally
    FLock.Leave;
  end;
end;

procedure TXferBook.Progress(Id: LongWord; Done: Int64);
var
  i: Integer;
begin
  FLock.Enter;
  i := IndexOf(Id);
  if i >= 0 then
    FItems[i].Done := Done;
  FLock.Leave;
end;

procedure TXferBook.Finish(Id: LongWord; Ok: Boolean; const Err, Path: string);
var
  i: Integer;
begin
  FLock.Enter;
  i := IndexOf(Id);
  if (i >= 0) and (FItems[i].State = 0) then
  begin
    if Ok then
    begin
      FItems[i].State := 1;
      FItems[i].Done := FItems[i].Size;
    end
    else
      FItems[i].State := 2;
    FItems[i].Err := Err;
    if Path <> '' then
      FItems[i].Path := Path;
  end;
  FLock.Leave;
end;

function TXferBook.OnOffer(const Json: string; out Id: LongWord; out Err: string): Boolean;
var
  d: TJSONData;
  nm, fn, dir, rel, tgt: string;
  sz, freeB, total, mt: Int64;
  fs: TFileStream;
  repl: Boolean;
  k: Integer;
begin
  Result := False;
  repl := False;
  mt := 0;
  Err := '';
  Id := 0;
  nm := '';
  sz := 0;
  try
    d := GetJSON(AsUtf8(Json));
    try
      if d is TJSONObject then
      begin
        Id := TJSONObject(d).Get('id', Int64(0));
        nm := TJSONObject(d).Get('name', '');
        sz := TJSONObject(d).Get('size', Int64(0));
        dir := TJSONObject(d).Get('dir', '');
        rel := TJSONObject(d).Get('rel', '');
        repl := TJSONObject(d).Get('replace', False);
        mt := TJSONObject(d).Get('mtime', Int64(0));
      end;
    finally
      d.Free;
    end;
  except
    Err := 'json';   {noi18n}
    Exit;
  end;
  if (Id = 0) or (sz < 0) or (sz > XFER_MAX) then
  begin
    Err := _('Tệp quá lớn.');
    Exit;
  end;
  if StrictDir and (dir = '') then
  begin
    FLock.Enter;
    try
      if PlainBudget > 0 then
        Dec(PlainBudget)
      else
        Err := _('Không nhận tệp máy kia tự gửi sang (chưa yêu cầu lấy về).');
    finally
      FLock.Leave;
    end;
    if Err <> '' then
      Exit;
  end;
  // cùng mã với một tệp đang nhận dở: tệp cũ sẽ không bao giờ đóng (rò handle, .part kẹt) – từ chối
  FLock.Enter;
  try
    k := IndexOf(Id);
    if (k >= 0) and not FItems[k].Upload and (FStreams[k] <> nil) then
      Err := 'id';   {noi18n}
  finally
    FLock.Leave;
  end;
  if Err <> '' then
    Exit;
  nm := SafeFileNameOf(nm);
  tgt := TargetDir(dir, rel, Err);
  if Err <> '' then
    Exit;
  try
    EnsureDir(tgt);
    // kiểm lại sau khi tạo thư mục (một cấp có thể vừa bị thay bằng junction trong lúc tạo)
    if (FRoot <> '') and not InRoot(tgt, FRoot) then
    begin
      Err := _('Không được ghi vào thư mục này.');
      Exit;
    end;
    freeB := DiskFreeOf(tgt, total);
    if (freeB >= 0) and (freeB < sz + 64 * 1024 * 1024) then
    begin
      Err := _('Ổ đĩa máy nhận không đủ chỗ.');
      Exit;
    end;
    // đồng bộ (chỉ máy được điều khiển nhận – máy điều khiển StrictDir không cho máy kia ghi đè): giữ đúng tên, thay khi xong
    if repl and not StrictDir then
      fn := IncludeTrailingPathDelimiter(tgt) + nm
    else
    begin
      repl := False;
      fn := UniquePath(tgt, nm);
    end;
    fs := TFileStream.Create(fn + '.part', fmCreate);
  except
    on E: Exception do
    begin
      Err := E.Message;
      Exit;
    end;
  end;
  FLock.Enter;
  try
    SetLength(FItems, Length(FItems) + 1);
    FItems[High(FItems)] := Default(TXferItem);
    FItems[High(FItems)].Id := Id;
    FItems[High(FItems)].Name := nm;
    FItems[High(FItems)].Path := fn;
    FItems[High(FItems)].Size := sz;
    FItems[High(FItems)].Replace := repl;
    FItems[High(FItems)].MTime := mt;
    FStreams.Add(fs);
  finally
    FLock.Leave;
  end;
  Result := True;
end;

function TXferBook.OnData(const P: string): Boolean;
var
  i: Integer;
  id: LongWord;
  fs: TFileStream;
begin
  Result := False;
  if Length(P) < 5 then
    Exit;
  id := XferGetU32(P, 1);
  FLock.Enter;
  try
    i := IndexOf(id);
    if (i < 0) or (FStreams[i] = nil) or (FItems[i].State <> 0) then
      Exit;
    fs := TFileStream(FStreams[i]);
    if FItems[i].Done + Length(P) - 4 > FItems[i].Size then
      Exit;   // nhiều hơn kích thước đã báo
    FLastIn := GetTickCount64;
    try
      fs.WriteBuffer(P[5], Length(P) - 4);
    except
      on E: Exception do
      begin
        // hết chỗ, rút USB…: bỏ tệp này, phiên điều khiển vẫn chạy; máy gửi được báo ở OnEnd
        FItems[i].State := 2;
        FItems[i].Err := E.Message;
        FStreams[i] := nil;
        try
          fs.Free;
        except
        end;
        SysUtils.DeleteFile(FItems[i].Path + '.part');
        Exit;
      end;
    end;
    Inc(FItems[i].Done, Length(P) - 4);
    Result := True;
  finally
    FLock.Leave;
  end;
end;

function TXferBook.OnEnd(const Json: string; out Id: LongWord; out Path, Err: string): Boolean;
var
  d: TJSONData;
  i: Integer;
  ok: Boolean;
begin
  Result := False;
  Id := 0;
  Path := '';
  Err := '';
  try
    d := GetJSON(AsUtf8(Json));
    try
      if d is TJSONObject then
        Id := TJSONObject(d).Get('id', Int64(0));
    finally
      d.Free;
    end;
  except
  end;
  FLock.Enter;
  try
    i := IndexOf(Id);
    if (i >= 0) and (FItems[i].State = 2) then
      Err := FItems[i].Err;
    if (i < 0) or (FStreams[i] = nil) then
      Exit;
    TFileStream(FStreams[i]).Free;
    FStreams[i] := nil;
    ok := FItems[i].Done = FItems[i].Size;
    // kiểm lại gốc lúc thay tên (thư mục có thể bị đổi thành junction trong lúc nhận)
    if ok and (FRoot <> '') and not InRoot(ExtractFileDir(FItems[i].Path), FRoot) then
    begin
      SysUtils.DeleteFile(FItems[i].Path + '.part');
      FItems[i].State := 2;
      Err := _('Không được ghi vào thư mục này.');
      FItems[i].Err := Err;
      Exit;
    end;
    // đồng bộ: bản cũ cùng tên vào Thùng rác (khôi phục được); không vào được thì KHÔNG thay
    if ok and FItems[i].Replace and FileExists(FItems[i].Path) then
      if not ToRecycleBin(FItems[i].Path) then
      begin
        SysUtils.DeleteFile(FItems[i].Path + '.part');
        FItems[i].State := 2;
        Err := _('Không cập nhật được: không chuyển được bản cũ vào Thùng rác.');
        FItems[i].Err := Err;
        Exit;
      end;
    if ok then
      ok := RenameFile(FItems[i].Path + '.part', FItems[i].Path);
    if ok and (FItems[i].MTime > 0) then
      FileSetDate(FItems[i].Path, DateTimeToFileDate(UniversalTimeToLocal(UnixToDateTime(FItems[i].MTime))));
    if ok then
    begin
      FItems[i].State := 1;
      Path := FItems[i].Path;
      Result := True;
    end
    else
    begin
      SysUtils.DeleteFile(FItems[i].Path + '.part');
      FItems[i].State := 2;
      Err := _('Tệp nhận không đủ dữ liệu.');
      FItems[i].Err := Err;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TXferBook.CancelAll;
var
  i: Integer;
begin
  FLock.Enter;
  try
    for i := 0 to FStreams.Count - 1 do
      if FStreams[i] <> nil then
      begin
        TFileStream(FStreams[i]).Free;
        FStreams[i] := nil;
        SysUtils.DeleteFile(FItems[i].Path + '.part');
        if FItems[i].State = 0 then
          FItems[i].State := 2;
      end;
  finally
    FLock.Leave;
  end;
end;

function TXferBook.Snapshot: TXferItems;
begin
  FLock.Enter;
  Result := Copy(FItems);
  FLock.Leave;
end;

{ ---------------- TXferSender ---------------- }

constructor TXferSender.Create(ABook: TXferBook; ASend: TXferSendFn; const APath: string; AId: LongWord);
var
  j: TXferJobs;
begin
  SetLength(j, 1);
  j[0].Id := AId;
  j[0].Path := APath;
  j[0].Rel := '';
  j[0].Dir := '';
  CreateJobs(ABook, ASend, j);
end;

constructor TXferSender.CreateJobs(ABook: TXferBook; ASend: TXferSendFn; const AJobs: TXferJobs; ABusy: TXferBusyFn);
begin
  FBook := ABook;
  FSend := ASend;
  FBusy := ABusy;
  FJobs := AJobs;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TXferSender.Cancel;
begin
  FCancel := True;
end;

procedure TXferSender.Execute;
var
  k: Integer;
begin
  for k := 0 to High(FJobs) do
  begin
    if FCancel or Terminated then
    begin
      FBook.Finish(FJobs[k].Id, False, _('Đã huỷ.'), '');
      Continue;
    end;
    // lỗi đọc giữa chừng (ổ mạng / USB rút ra…) làm TFileStream.Read ném ngoại lệ: chỉ hỏng tệp này – luồng không chết im,
    // các tệp sau vẫn gửi, giao diện không treo ở "đang gửi"
    try
      if not SendOne(FJobs[k]) and FCancel then
        Continue;
    except
      on E: Exception do
      begin
        FSend(M_FILE_END, Format('{"id":%d,"cancel":true}', [FJobs[k].Id]));   {noi18n}
        FBook.Finish(FJobs[k].Id, False, E.Message, '');
      end;
    end;
  end;
end;

function TXferSender.SendOne(const J: TXferJob): Boolean;
var
  fs: TFileStream;
  buf: string;
  n: Integer;
  done: Int64;
  o: TJSONObject;
  k: Integer;
begin
  Result := False;
  try
    fs := TFileStream.Create(J.Path, fmOpenRead or fmShareDenyWrite);
  except
    on E: Exception do
    begin
      FBook.Finish(J.Id, False, E.Message, '');
      Exit;
    end;
  end;
  try
    o := TJSONObject.Create;
    try
      o.Add('id', Int64(J.Id));
      o.Add('name', ExtractFileName(J.Path));
      o.Add('size', fs.Size);
      if J.Dir <> '' then
        o.Add('dir', J.Dir);
      if J.Rel <> '' then
        o.Add('rel', J.Rel);
      if J.Replace then
        o.Add('replace', True);
      if J.MTime > 0 then
        o.Add('mtime', J.MTime);
      if not FSend(M_FILE_OFFER, o.AsJSON) then
      begin
        FBook.Finish(J.Id, False, _('Mất kết nối.'), '');
        FCancel := True;
        Exit;
      end;
    finally
      o.Free;
    end;
    done := 0;
    SetLength(buf, XFER_CHUNK);
    while not FCancel and not Terminated do
    begin
      n := fs.Read(buf[1], XFER_CHUNK);
      if n <= 0 then
        Break;
      if not FSend(M_FILE_DATA, BCat([XferU32(J.Id), Copy(buf, 1, n)])) then
      begin
        FBook.Finish(J.Id, False, _('Mất kết nối.'), '');
        FCancel := True;
        Exit;
      end;
      Inc(done, n);
      FBook.Progress(J.Id, done);
      // nhường đường cho chuột / phím / ping (mỗi khung tệp giữ kết nối tới khi gửi xong – mạng chậm thì thao tác trễ theo)
      k := 0;
      while Assigned(FBusy) and FBusy() and not FCancel and (k < 25) do
      begin
        Sleep(2);
        Inc(k);
      end;
      Sleep(0);
    end;
    if FCancel then
    begin
      FSend(M_FILE_END, Format('{"id":%d,"cancel":true}', [J.Id]));   {noi18n}
      FBook.Finish(J.Id, False, _('Đã huỷ.'), '');
      Exit;
    end;
    FSend(M_FILE_END, Format('{"id":%d}', [J.Id]));   {noi18n}
    Result := True;
    // chờ M_FILE_ACK của máy kia (nơi nhận gọi Finish)
  finally
    fs.Free;
  end;
end;

end.

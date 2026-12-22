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

  TXferItem = record
    Id: LongWord;
    Name, Path: string;
    Size, Done: Int64;
    Upload: Boolean;        // máy này gửi đi
    State: Integer;         // 0 đang chạy · 1 xong · 2 lỗi / huỷ
    Err: string;
  end;
  TXferItems = array of TXferItem;

  { theo dõi mọi lượt truyền của một phiên (cả hai chiều) + nhận dữ liệu }
  TXferBook = class
  private
    FLock: TCriticalSection;
    FItems: TXferItems;
    FStreams: TList;        // song song FItems: TFileStream nhận (nil nếu gửi)
    FRecvDir: string;
    FNextId: LongWord;
    function IndexOf(Id: LongWord): Integer;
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
  end;

  { luồng gửi một tệp: OFFER → DATA… → END; Backlog > 0 thì chờ (máy điều khiển có hàng đợi tin riêng) }
  TXferSender = class(TThread)
  private
    FBook: TXferBook;
    FSend: TXferSendFn;
    FPath: string;
    FId: LongWord;
    FCancel: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(ABook: TXferBook; ASend: TXferSendFn; const APath: string; AId: LongWord);
    procedure Cancel;
  end;

{ thư mục nhận mặc định của máy này }
function DefaultRecvDir(ServiceMode: Boolean): string;
{ tên tệp an toàn (bỏ đường dẫn, ký tự cấm Windows), không rỗng }
function SafeFileNameOf(const S: string): string;
{ đường dẫn chưa có: "a.txt" → "a (2).txt" }
function UniquePath(const Dir, Name: string): string;
{ JSON danh sách thư mục cho M_FILE_LIST; Root <> '' = chỉ cho duyệt trong Root }
function DirListJson(const Path, Root: string): string;
function XferU32(V: LongWord): string;
function XferGetU32(const S: string; P: Integer): LongWord;

implementation

uses
  fpjson, jsonparser, tdk_sys, tdk_i18n, tdk_proto;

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
end;

function InRoot(const Path, Root: string): Boolean;
var
  p, r: string;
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
      FindClose(sr);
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
  FLock := TCriticalSection.Create;
  FStreams := TList.Create;
  FRecvDir := ARecvDir;
  FNextId := 1;
end;

destructor TXferBook.Destroy;
begin
  CancelAll;
  FStreams.Free;
  FLock.Free;
  inherited Destroy;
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
  for i := 0 to High(FItems) do
    if FItems[i].Id = Id then
      Exit(i);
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
  nm, fn: string;
  sz, freeB, total: Int64;
  fs: TFileStream;
begin
  Result := False;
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
  nm := SafeFileNameOf(nm);
  try
    ForceDirectories(FRecvDir);
    freeB := DiskFreeOf(FRecvDir, total);
    if (freeB >= 0) and (freeB < sz + 64 * 1024 * 1024) then
    begin
      Err := _('Ổ đĩa máy nhận không đủ chỗ.');
      Exit;
    end;
    fn := UniquePath(FRecvDir, nm);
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
    fs.WriteBuffer(P[5], Length(P) - 4);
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
    if (i < 0) or (FStreams[i] = nil) then
      Exit;
    TFileStream(FStreams[i]).Free;
    FStreams[i] := nil;
    ok := FItems[i].Done = FItems[i].Size;
    if ok then
      ok := RenameFile(FItems[i].Path + '.part', FItems[i].Path);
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
begin
  FBook := ABook;
  FSend := ASend;
  FPath := APath;
  FId := AId;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TXferSender.Cancel;
begin
  FCancel := True;
end;

procedure TXferSender.Execute;
var
  fs: TFileStream;
  buf: string;
  n: Integer;
  done: Int64;
  o: TJSONObject;
begin
  try
    fs := TFileStream.Create(FPath, fmOpenRead or fmShareDenyWrite);
  except
    on E: Exception do
    begin
      FBook.Finish(FId, False, E.Message, '');
      Exit;
    end;
  end;
  try
    o := TJSONObject.Create;
    try
      o.Add('id', Int64(FId));
      o.Add('name', ExtractFileName(FPath));
      o.Add('size', fs.Size);
      if not FSend(M_FILE_OFFER, o.AsJSON) then
      begin
        FBook.Finish(FId, False, _('Mất kết nối.'), '');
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
      if not FSend(M_FILE_DATA, BCat([XferU32(FId), Copy(buf, 1, n)])) then
      begin
        FBook.Finish(FId, False, _('Mất kết nối.'), '');
        Exit;
      end;
      Inc(done, n);
      FBook.Progress(FId, done);
      Sleep(0);
    end;
    if FCancel then
    begin
      FSend(M_FILE_END, Format('{"id":%d,"cancel":true}', [FId]));   {noi18n}
      FBook.Finish(FId, False, _('Đã huỷ.'), '');
      Exit;
    end;
    FSend(M_FILE_END, Format('{"id":%d}', [FId]));   {noi18n}
    // chờ M_FILE_ACK của máy kia (nơi nhận gọi Finish)
  finally
    fs.Free;
  end;
end;

end.

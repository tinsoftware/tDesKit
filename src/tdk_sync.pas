unit tdk_sync;

{ Đồng bộ thư mục một chiều: thư mục máy này → cùng thư mục trên một / nhiều máy đã tin (mật khẩu cố định đã lưu).
  - Chỉ gửi tệp mới (bên kia chưa có) và tệp đã đổi (khác cỡ, giờ sửa máy này mới hơn > 2 giây).
  - KHÔNG xoá gì bên máy kia (tệp chỉ có ở máy kia giữ nguyên). Tệp được thay: bản cũ vào Thùng rác máy kia (TXferBook.OnEnd) –
    không vào được Thùng rác thì không thay.
  - Bên kia mới hơn mà khác cỡ = xung đột (có người sửa bên đó) → bỏ qua, báo lại; không đè.
  - Giờ sửa của tệp gốc được đặt lại cho tệp nhận, lần sau không gửi lại.
  - Xem trước (DryRun): chỉ so sánh, báo số tệp, không gửi.
  Không LCL; giao diện (tdk_syncform) và CLI (--sync) gọi Tick theo bộ đếm giờ. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tdk_client, tdk_xfer, tdk_batch;

type
  TSyncState = (syConnecting, syListing, syMaking, sySending, syDone, syFailed);

  { so sánh ở luồng nền (quét thư mục máy này + đối chiếu danh sách máy kia – có thể hàng chục nghìn tệp) }
  TSyncScan = class(TThread)
  protected
    procedure Execute; override;
  public
    TreeJson, LocalDir, RemoteDir: string;
    Book: TXferBook;
    Dry: Boolean;
    Err: string;
    NewCount, ChangedCount, SameCount, ConflictCount: Integer;
    SendBytes: Int64;
    Conflicts: TStringList;
    Jobs: TXferJobs;
    constructor Create;
    destructor Destroy; override;
    function Stopping: Boolean;
  end;

  TSyncJob = class
  private
    FClient: TRemoteClient;
    FLocal, FRemote: string;
    FDry: Boolean;
    FMkTried: Boolean;   // đã thử tạo thư mục đích một lần
    FState: TSyncState;
    FMsg: string;
    FT0, FQuiet: QWord;
    FSent, FBad: Integer;
    FDone, FTotalBytes: Int64;
    FScan: TSyncScan;
    procedure SetFail(const M: string);
    procedure Finish;
    procedure StopScan;
    procedure Compare(const TreeJson: string);
    procedure CompareDone;
  public
    Target: TBatchTarget;
    NewCount, ChangedCount, SameCount, ConflictCount: Integer;
    SendBytes: Int64;
    Conflicts: TStringList;
    constructor Create(const T: TBatchTarget; const LocalDir, RemoteDir: string; DryRun: Boolean);
    destructor Destroy; override;
    procedure Tick;
    function Percent: Integer;
    property State: TSyncState read FState;
    property Msg: string read FMsg;
    property Sent: Integer read FSent;
    property Bad: Integer read FBad;
  end;

function SyncStateText(J: TSyncJob): string;
function SyncSummary(J: TSyncJob): string;

implementation

uses
  SyncObjs, DateUtils, fpjson, jsonparser, tdk_i18n, tdk_proto;

const
  SYNC_MAX_FILES = 50000;

{ tệp máy này: đường dẫn tương đối ('/') → cỡ / giờ sửa }
type
  TLocalFile = record
    Rel, Full: string;
    Size, MTime: Int64;
  end;

type
  TLocalFiles = array of TLocalFile;

var
  // quét thư mục máy này một lần cho mọi máy đích của cùng lượt (giữ 30 giây)
  GScanLock: SyncObjs.TCriticalSection;
  GCacheDir: string;
  GCacheAt: QWord;
  GCache: TLocalFiles;
  GCacheN: Integer;

procedure Walk(const D, Rel: string; Depth: Integer; var L: TLocalFiles; var N: Integer; Stop: TSyncScan);
var
  sr: TSearchRec;
  r: string;
begin
  if (Depth > 32) or (N > SYNC_MAX_FILES) or ((Stop <> nil) and Stop.Stopping) then
    Exit;   // đóng cửa sổ / thoát app giữa lúc quét thư mục lớn (ổ mạng) – không bắt giao diện chờ quét xong
  if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink) <> 0) then
        Continue;
      if Rel = '' then r := sr.Name else r := Rel + '/' + sr.Name;
      if (sr.Attr and faDirectory) <> 0 then
        Walk(IncludeTrailingPathDelimiter(D) + sr.Name, r, Depth + 1, L, N, Stop)
      else if N <= SYNC_MAX_FILES then
      begin
        if N > High(L) then
          SetLength(L, Length(L) * 2 + 64);
        L[N].Rel := r;
        L[N].Full := IncludeTrailingPathDelimiter(D) + sr.Name;
        L[N].Size := sr.Size;
        L[N].MTime := DateTimeToUnix(LocalTimeToUniversal(FileDateToDateTime(sr.Time)));
        Inc(N);
      end;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

{ khoá so khớp: từng cấp làm sạch như bên nhận (SafeFileNameOf), máy kia Windows → không phân biệt hoa thường }
function MatchKey(const Rel: string; CaseIns: Boolean): string;
var
  parts: TStringArray;
  i: Integer;
begin
  parts := Rel.Split(['/']);
  Result := '';
  for i := 0 to High(parts) do
  begin
    if Result <> '' then
      Result := Result + '/';
    Result := Result + SafeFileNameOf(parts[i]);
  end;
  if CaseIns then
    Result := UTF8Encode(WideLowerCase(UTF8Decode(Result)));
end;

{ phần thư mục của đường dẫn bên máy kia (máy kia có thể là Windows hoặc Linux – tách theo cả '\' lẫn '/') }
procedure SplitRemote(const P: string; out Parent, Name: string);
var
  i: Integer;
  q: string;
begin
  q := P;
  while (Length(q) > 1) and (q[Length(q)] in ['\', '/']) do
    Delete(q, Length(q), 1);
  i := Length(q);
  while (i > 0) and not (q[i] in ['\', '/']) do
    Dec(i);
  Parent := Copy(q, 1, i - 1);
  if (Parent = '') and (i = 1) then
    Parent := '/';
  if (Length(Parent) = 2) and (Parent[2] = ':') then
    Parent := Parent + '\';
  Name := Copy(q, i + 1, MaxInt);
end;

constructor TSyncJob.Create(const T: TBatchTarget; const LocalDir, RemoteDir: string; DryRun: Boolean);
var
  h: string;
  pt: Integer;
begin
  Target := T;
  FLocal := ExcludeTrailingPathDelimiter(LocalDir);
  FRemote := Trim(RemoteDir);
  FDry := DryRun;
  Conflicts := TStringList.Create;
  FState := syConnecting;
  FT0 := GetTickCount64;
  if not DirectoryExists(FLocal) then
  begin
    SetFail(_('Thư mục máy này không có.'));
    Exit;
  end;
  if FRemote = '' then
  begin
    SetFail(_('Chưa nhập thư mục bên máy kia.'));
    Exit;
  end;
  SplitHostPort(T.Target, h, pt);
  FClient := TRemoteClient.Create;
  FClient.Host := h;
  FClient.Port := pt;
  FClient.Password := T.Pass;
  FClient.ExpectFp := T.Fp;   // mật khẩu đã lưu chỉ gửi cho đúng máy đã lưu
  FClient.ViewOnly := False;
  FClient.RememberPass := False;
  FClient.NoDecode := True;
  FClient.Quality := 0;
  FClient.Fps := 5;
  FClient.MaxW := 320;
  FClient.SetAudioOn(False);
  FClient.Go;
end;

destructor TSyncJob.Destroy;
begin
  StopScan;
  if FClient <> nil then
  begin
    FreeClientLater(FClient);
  end;
  Conflicts.Free;
  inherited Destroy;
end;

procedure TSyncJob.SetFail(const M: string);
begin
  StopScan;
  FState := syFailed;
  FMsg := M;
  if FClient <> nil then
  begin
    FreeClientLater(FClient);
  end;
end;

procedure TSyncJob.Finish;
begin
  StopScan;
  FState := syDone;
  if FClient <> nil then
  begin
    FreeClientLater(FClient);
  end;
end;

constructor TSyncScan.Create;
begin
  Conflicts := TStringList.Create;
  FreeOnTerminate := False;
  inherited Create(True);
end;

function TSyncScan.Stopping: Boolean;
begin
  Result := Terminated;
end;

destructor TSyncScan.Destroy;
begin
  Conflicts.Free;
  inherited Destroy;
end;

procedure TSyncScan.Execute;
var
  d: TJSONData;
  arr: TJSONArray;
  remote: TStringList;   // khoá → chỉ số trong rs / rm
  rs, rm: array of Int64;
  i, k, nj: Integer;
  o: TJSONObject;
  ci: Boolean;
  loc: TLocalFiles;
  locN: Integer;
  relDir: string;
  isNew, isChanged: Boolean;
begin
  remote := TStringList.Create;
  remote.Sorted := True;
  remote.Duplicates := dupIgnore;
  remote.CaseSensitive := True;
  try
    try
      d := GetJSON(AsUtf8(TreeJson));
      try
        if not (d is TJSONObject) then
          raise Exception.Create('json');   {noi18n}
        if TJSONObject(d).Get('more', False) then
        begin
          Err := Format(_('Thư mục bên máy kia quá nhiều tệp (trên %d) – chọn thư mục nhỏ hơn.'), [SYNC_MAX_FILES]);
          Exit;
        end;
        ci := TJSONObject(d).Get('ci', False);
        if TJSONObject(d).Find('files') is TJSONArray then
        begin
          arr := TJSONArray(TJSONObject(d).Find('files'));
          SetLength(rs, arr.Count);
          SetLength(rm, arr.Count);
          for i := 0 to arr.Count - 1 do
            if arr.Items[i] is TJSONObject then
            begin
              o := TJSONObject(arr.Items[i]);
              rs[i] := o.Get('s', Int64(0));
              rm[i] := o.Get('m', Int64(0));
              remote.AddObject(MatchKey(o.Get('r', ''), ci), TObject(PtrInt(i)));
            end;
        end;
      finally
        d.Free;
      end;
    except
      Err := _('Máy kia trả danh sách không đọc được.');
      Exit;
    end;
    // thư mục máy này: quét một lần cho mọi máy đích (giữ 30 giây)
    GScanLock.Enter;
    try
      if (GCacheDir <> LocalDir) or (GetTickCount64 - GCacheAt > 30000) then
      begin
        GCache := nil;
        GCacheN := 0;
        Walk(LocalDir, '', 0, GCache, GCacheN, Self);
        if Terminated then
        begin
          GCacheDir := '';   // quét dở – không giữ làm bản nhớ
          Exit;
        end;
        GCacheDir := LocalDir;
        GCacheAt := GetTickCount64;
      end;
      loc := GCache;
      locN := GCacheN;
    finally
      GScanLock.Leave;
    end;
    if locN > SYNC_MAX_FILES then
    begin
      Err := Format(_('Thư mục máy này quá nhiều tệp (trên %d) – chọn thư mục nhỏ hơn.'), [SYNC_MAX_FILES]);
      Exit;
    end;
    Jobs := nil;
    nj := 0;
    for i := 0 to locN - 1 do
    begin
      if Terminated then
        Exit;
      isNew := not remote.Find(MatchKey(loc[i].Rel, ci), k);
      isChanged := False;
      if not isNew then
      begin
        k := PtrInt(remote.Objects[k]);
        if (rs[k] = loc[i].Size) and (Abs(rm[k] - loc[i].MTime) <= 2) then
          isChanged := False
        else if rm[k] > loc[i].MTime + 2 then
        begin
          // bên kia sửa sau máy này → xung đột, không đè
          Inc(ConflictCount);
          if Conflicts.Count < 200 then
            Conflicts.Add(loc[i].Rel);
          Continue;
        end
        else
          isChanged := True;
      end;
      if not isNew and not isChanged then
      begin
        Inc(SameCount);
        Continue;
      end;
      if isNew then Inc(NewCount) else Inc(ChangedCount);
      Inc(SendBytes, loc[i].Size);
      if not Dry then
      begin
        relDir := '';
        if Pos('/', loc[i].Rel) > 0 then
          relDir := Copy(loc[i].Rel, 1, LastDelimiter('/', loc[i].Rel) - 1);
        if nj > High(Jobs) then
          SetLength(Jobs, Length(Jobs) * 2 + 64);
        Jobs[nj] := XferJobFor(Book, loc[i].Full, relDir, RemoteDir, not isNew, loc[i].MTime);
        Inc(nj);
      end;
    end;
    SetLength(Jobs, nj);
  finally
    remote.Free;
  end;
end;

procedure TSyncJob.StopScan;
begin
  if FScan <> nil then
  begin
    FScan.Terminate;
    FScan.WaitFor;
    FreeAndNil(FScan);
  end;
end;

procedure TSyncJob.Compare(const TreeJson: string);
begin
  FScan := TSyncScan.Create;
  FScan.TreeJson := TreeJson;
  FScan.LocalDir := FLocal;
  FScan.RemoteDir := FRemote;
  FScan.Book := FClient.XferBook;
  FScan.Dry := FDry;
  FState := syListing;
  FScan.Start;
end;

procedure TSyncJob.CompareDone;
var
  sc: TSyncScan;
begin
  sc := FScan;
  FScan := nil;
  try
    if sc.Err <> '' then
    begin
      SetFail(sc.Err);
      Exit;
    end;
    NewCount := sc.NewCount;
    ChangedCount := sc.ChangedCount;
    SameCount := sc.SameCount;
    ConflictCount := sc.ConflictCount;
    SendBytes := sc.SendBytes;
    Conflicts.Assign(sc.Conflicts);
    if FDry or (Length(sc.Jobs) = 0) then
    begin
      Finish;
      Exit;
    end;
    FClient.SendJobs(sc.Jobs);
    FState := sySending;
    FT0 := GetTickCount64;
    FQuiet := 0;
  finally
    sc.Free;
  end;
end;

{ khoá "err" ở gốc danh sách (không dò chuỗi – tệp tên "err" không được làm hỏng) }
function TreeErr(const Js: string): string;
var
  d: TJSONData;
begin
  Result := '';
  try
    d := GetJSON(AsUtf8(Js));
    try
      if d is TJSONObject then
        Result := TJSONObject(d).Get('err', '');
    finally
      d.Free;
    end;
  except
    Result := '';
  end;
end;

procedure TSyncJob.Tick;
var
  js, err, parent, nm: string;
  xs: TXferItems;
  i, run: Integer;
begin
  if (FClient = nil) or (FState in [syDone, syFailed]) then
    Exit;
  if FScan <> nil then
  begin
    if FScan.Finished then
      CompareDone
    else if FClient.State = csClosed then
      SetFail(_('Mất kết nối'));
    Exit;
  end;
  if FClient.State = csClosed then
  begin
    if FClient.ErrText <> '' then SetFail(FClient.ErrText) else SetFail(_('Mất kết nối'));
    Exit;
  end;
  case FState of
    syConnecting:
      begin
        if FClient.State <> csActive then
        begin
          if GetTickCount64 - FT0 > 90000 then
            SetFail(_('Không kết nối được trong 90 giây (máy tắt / ngoài mạng?)'));
          Exit;
        end;
        if not FClient.HasCap('sync') then   {noi18n}
        begin
          SetFail(_('Máy kia chưa hỗ trợ đồng bộ (cập nhật tDesKit trên máy đó).'));
          Exit;
        end;
        if not FClient.CanControl then
        begin
          SetFail(_('Máy kia không cho quyền điều khiển nên không nhận tệp.'));
          Exit;
        end;
        FClient.RequestTree(FRemote);
        FState := syListing;
        FT0 := GetTickCount64;
      end;
    syListing:
      if FClient.PopTree(js) then
      begin
        err := TreeErr(js);
        if err = 'denied' then   {noi18n}
          SetFail(_('Máy kia không cho ghi vào thư mục này.'))
        else if err = 'notfound' then   {noi18n}
        begin
          if FDry then
            Compare('{"files":[]}')   {noi18n}
          else if FMkTried then
            SetFail(_('Không tạo được thư mục bên máy kia (thư mục cha phải có sẵn).'))
          else
          begin
            // tạo thư mục đích (cấp cuối) rồi coi như bên kia trống
            SplitRemote(FRemote, parent, nm);
            FClient.FileOp('mkdir', parent, nm);   {noi18n}
            FMkTried := True;
            FState := syMaking;
            FT0 := GetTickCount64;
          end;
        end
        else
          Compare(js);
      end
      else if GetTickCount64 - FT0 > 60000 then
        SetFail(_('Máy kia không trả danh sách tệp.'));
    syMaking:
      if FClient.PopOp(js) then
      begin
        if Pos('"ok":true', js) > 0 then
          Compare('{"files":[]}')   {noi18n}
        else
        begin
          // có thể vừa có người (phiên khác) tạo – hỏi lại danh sách một lần
          FClient.RequestTree(FRemote);
          FState := syListing;
          FT0 := GetTickCount64;
        end;
      end
      else if GetTickCount64 - FT0 > 30000 then
        SetFail(_('Không tạo được thư mục bên máy kia (thư mục cha phải có sẵn).'));
    sySending:
      begin
        xs := FClient.Transfers;
        run := 0;
        FSent := 0;
        FBad := 0;
        FDone := 0;
        FTotalBytes := 0;
        for i := 0 to High(xs) do
          if xs[i].Upload then
          begin
            Inc(FTotalBytes, xs[i].Size);
            Inc(FDone, xs[i].Done);
            case xs[i].State of
              0: Inc(run);
              1: Inc(FSent);
            else
              begin
                Inc(FBad);
                if FMsg = '' then
                  FMsg := xs[i].Name + ': ' + xs[i].Err;
              end;
            end;
          end;
        if run > 0 then
        begin
          FQuiet := 0;
          Exit;
        end;
        if FQuiet = 0 then
          FQuiet := GetTickCount64
        else if GetTickCount64 - FQuiet >= 1500 then
          Finish;
      end;
  end;
end;

function TSyncJob.Percent: Integer;
begin
  if FState = syDone then
    Exit(100);
  if FTotalBytes <= 0 then
    Exit(0);
  Result := Round(FDone * 100 / FTotalBytes);
  if Result > 99 then
    Result := 99;
end;

function SyncSummary(J: TSyncJob): string;
begin
  Result := Format(_('%d mới · %d cập nhật · %d giống'), [J.NewCount, J.ChangedCount, J.SameCount]);
  if J.ConflictCount > 0 then
    Result := Result + ' · ' + Format(_('%d xung đột (bản máy kia mới hơn – bỏ qua)'), [J.ConflictCount]);
end;

function SyncStateText(J: TSyncJob): string;
begin
  case J.State of
    syConnecting: Result := _('Đang kết nối…');
    syListing, syMaking: Result := _('Đang so sánh…');
    sySending: Result := Format(_('Đang gửi %d%%'), [J.Percent]) + ' · ' + SyncSummary(J);
    syDone:
      if J.Bad > 0 then
        Result := Format(_('Xong, %d tệp lỗi – %s'), [J.Bad, J.Msg]) + ' · ' + SyncSummary(J)
      else
        Result := _('Xong') + ' · ' + SyncSummary(J);
  else
    Result := _('Lỗi: ') + J.Msg;
  end;
end;

initialization
  GScanLock := SyncObjs.TCriticalSection.Create;

finalization
  GScanLock.Free;

end.

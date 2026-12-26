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
    procedure SetFail(const M: string);
    procedure Finish;
    procedure Compare(const TreeJson: string);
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
  fpjson, jsonparser, tdk_i18n, tdk_proto;

{ tệp máy này: đường dẫn tương đối ('/') → cỡ / giờ sửa }
type
  TLocalFile = record
    Rel, Full: string;
    Size, MTime: Int64;
  end;

var
  GScan: array of TLocalFile;
  GScanN: Integer;

procedure Walk(const D, Rel: string; Depth: Integer);
var
  sr: TSearchRec;
  r: string;
begin
  if (Depth > 32) or (GScanN >= 50000) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink) <> 0) then
        Continue;
      if Rel = '' then r := sr.Name else r := Rel + '/' + sr.Name;
      if (sr.Attr and faDirectory) <> 0 then
        Walk(IncludeTrailingPathDelimiter(D) + sr.Name, r, Depth + 1)
      else if GScanN < 50000 then
      begin
        if GScanN > High(GScan) then
          SetLength(GScan, Length(GScan) * 2 + 64);
        GScan[GScanN].Rel := r;
        GScan[GScanN].Full := IncludeTrailingPathDelimiter(D) + sr.Name;
        GScan[GScanN].Size := sr.Size;
        GScan[GScanN].MTime := FileMTimeUtc(GScan[GScanN].Full);
        Inc(GScanN);
      end;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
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
  if FClient <> nil then
  begin
    FClient.Disconnect;
    FreeAndNil(FClient);
  end;
  Conflicts.Free;
  inherited Destroy;
end;

procedure TSyncJob.SetFail(const M: string);
begin
  FState := syFailed;
  FMsg := M;
  if FClient <> nil then
  begin
    FClient.Disconnect;
    FreeAndNil(FClient);
  end;
end;

procedure TSyncJob.Finish;
begin
  FState := syDone;
  if FClient <> nil then
  begin
    FClient.Disconnect;
    FreeAndNil(FClient);
  end;
end;

procedure TSyncJob.Compare(const TreeJson: string);
var
  d: TJSONData;
  arr: TJSONArray;
  remote: TStringList;   // rel → "cỡ|giờ"
  i, k: Integer;
  o: TJSONObject;
  jobs: TXferJobs;
  rs, rm: Int64;
  v, relDir: string;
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
        if (d is TJSONObject) and (TJSONObject(d).Find('files') is TJSONArray) then
        begin
          arr := TJSONArray(TJSONObject(d).Find('files'));
          for i := 0 to arr.Count - 1 do
            if arr.Items[i] is TJSONObject then
            begin
              o := TJSONObject(arr.Items[i]);
              remote.Values[o.Get('r', '')] := IntToStr(o.Get('s', Int64(0))) + '|' + IntToStr(o.Get('m', Int64(0)));
            end;
        end;
      finally
        d.Free;
      end;
    except
      SetFail(_('Máy kia trả danh sách không đọc được.'));
      Exit;
    end;
    GScan := nil;
    GScanN := 0;
    Walk(FLocal, '', 0);
    jobs := nil;
    for i := 0 to GScanN - 1 do
    begin
      k := remote.IndexOfName(GScan[i].Rel);
      isNew := k < 0;
      isChanged := False;
      if not isNew then
      begin
        v := remote.ValueFromIndex[k];
        rs := StrToInt64Def(Copy(v, 1, Pos('|', v) - 1), -1);
        rm := StrToInt64Def(Copy(v, Pos('|', v) + 1, MaxInt), 0);
        if (rs = GScan[i].Size) and (Abs(rm - GScan[i].MTime) <= 2) then
          isChanged := False
        else if rm > GScan[i].MTime + 2 then
        begin
          // bên kia sửa sau máy này → xung đột, không đè
          Inc(ConflictCount);
          if Conflicts.Count < 200 then
            Conflicts.Add(GScan[i].Rel);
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
      Inc(SendBytes, GScan[i].Size);
      if not FDry then
      begin
        relDir := '';
        if Pos('/', GScan[i].Rel) > 0 then
          relDir := Copy(GScan[i].Rel, 1, LastDelimiter('/', GScan[i].Rel) - 1);
        SetLength(jobs, Length(jobs) + 1);
        jobs[High(jobs)] := XferJobFor(FClient.XferBook, GScan[i].Full, relDir, FRemote, not isNew, GScan[i].MTime);
      end;
    end;
    GScan := nil;
    if FDry or (Length(jobs) = 0) then
    begin
      Finish;
      Exit;
    end;
    FClient.SendJobs(jobs);
    FState := sySending;
    FT0 := GetTickCount64;
    FQuiet := 0;
  finally
    remote.Free;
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
        err := '';
        if Pos('"err"', js) > 0 then
        begin
          if Pos('notfound', js) > 0 then err := 'notfound'   {noi18n}
          else err := 'denied';   {noi18n}
        end;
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

end.

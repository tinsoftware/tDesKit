unit tdk_batch;

{ Gửi tệp tới nhiều máy: mỗi máy đích một TRemoteClient (không giải mã hình, khung nhỏ, không âm thanh) → khi vào phiên gửi cùng danh sách
  tệp / thư mục vào cùng thư mục đích → xong (mọi lượt gửi kết thúc, yên 1,5 giây) thì ngắt. Chỉ máy đã tin có mật khẩu cố định đã lưu –
  không có ai phải bấm Chấp nhận. Không LCL: giao diện (tdk_batchform) và dòng lệnh (--send-many) gọi Tick theo bộ đếm giờ. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tdk_client, tdk_xfer;

type
  TBatchTarget = record
    Name, Target, Pass, Fp: string;
  end;
  TBatchTargets = array of TBatchTarget;

  TBatchState = (bsConnecting, bsSending, bsDone, bsFailed);

  TBatchJob = class
  private
    FClient: TRemoteClient;
    FItems: TStringList;
    FDir: string;
    FStarted: Boolean;
    FT0, FQuiet: QWord;
    FState: TBatchState;
    FMsg: string;
    FDone, FTotal: Int64;
    FFiles, FFilesOk: Integer;
    procedure Finish(St: TBatchState; const M: string);
    procedure SendCollected;
  public
    Target: TBatchTarget;
    constructor Create(const T: TBatchTarget; Items: TStrings; const Dir: string);
    destructor Destroy; override;
    procedure Tick;
    procedure Cancel;
    function Percent: Integer;
    property State: TBatchState read FState;
    property Msg: string read FMsg;
    property Files: Integer read FFiles;
    property FilesOk: Integer read FFilesOk;
    property TotalBytes: Int64 read FTotal;
  end;

{ máy đã tin có mật khẩu cố định đã lưu (known_hosts.txt + saved_pass.dat); nhắm bằng ID nếu có }
function BatchTargets: TBatchTargets;
function BatchStateText(J: TBatchJob): string;

implementation

uses
  tdk_sys, tdk_i18n, tdk_proto;

var
  // danh sách tệp của lượt gửi: quét một lần cho mọi máy (giữ 30 giây) – không quét lại thư mục cho từng máy
  GBookTmp: TXferBook;
  GKey: string;
  GAt: QWord;
  GJobs: TXferJobs;

procedure TBatchJob.SendCollected;
var
  key, d: string;
  i: Integer;
  jobs: TXferJobs;
begin
  key := FItems.Text;
  if (key <> GKey) or (GetTickCount64 - GAt > 30000) then
  begin
    FreeAndNil(GBookTmp);   // sổ tạm chỉ để XferCollect cấp số – bỏ mỗi lần quét lại
    GBookTmp := TXferBook.Create('');
    GJobs := nil;
    for i := 0 to FItems.Count - 1 do
      XferCollect(GBookTmp, FItems[i], '', 0, GJobs);
    GKey := key;
    GAt := GetTickCount64;
  end;
  // mỗi phiên số hiệu + mục tiến độ riêng; máy kia không báo "fdir" → vào thư mục nhận mặc định bên đó
  d := '';
  if FClient.HasCap('fdir') then   {noi18n}
    d := FDir;
  SetLength(jobs, Length(GJobs));
  for i := 0 to High(GJobs) do
    jobs[i] := XferJobFor(FClient.XferBook, GJobs[i].Path, GJobs[i].Rel, d, False, 0);
  FClient.SendJobs(jobs);
end;

function BatchTargets: TBatchTargets;
var
  L: TStringList;
  i: Integer;
  p: TStringArray;
  pw: string;
begin
  Result := nil;
  L := TStringList.Create;
  try
    if FileExists(IncludeTrailingPathDelimiter(DataDir) + 'known_hosts.txt') then   {noi18n}
      L.LoadFromFile(IncludeTrailingPathDelimiter(DataDir) + 'known_hosts.txt');   {noi18n}
    for i := 0 to L.Count - 1 do
    begin
      p := L[i].Split([#9]);
      if Length(p) < 3 then
        Continue;
      pw := SavedPassword(p[0]);
      if pw = '' then
        Continue;
      SetLength(Result, Length(Result) + 1);
      with Result[High(Result)] do
      begin
        Fp := p[0];
        Name := p[1];
        Pass := pw;
        if (Length(p) > 3) and (p[3] <> '') then Target := p[3] else Target := p[2];
      end;
    end;
  finally
    L.Free;
  end;
end;

constructor TBatchJob.Create(const T: TBatchTarget; Items: TStrings; const Dir: string);
var
  h: string;
  pt: Integer;
begin
  Target := T;
  FItems := TStringList.Create;
  FItems.Assign(Items);
  FDir := Dir;
  FState := bsConnecting;
  FT0 := GetTickCount64;
  SplitHostPort(T.Target, h, pt);
  FClient := TRemoteClient.Create;
  FClient.Host := h;
  FClient.Port := pt;
  FClient.Password := T.Pass;
  FClient.ExpectFp := T.Fp;   // mật khẩu đã lưu chỉ gửi cho đúng máy đã lưu
  FClient.ViewOnly := False;      // máy kia chỉ nhận tệp khi phiên có quyền điều khiển
  FClient.RememberPass := False;
  FClient.NoDecode := True;       // không cần hình
  FClient.Quality := 0;
  FClient.Fps := 5;
  FClient.MaxW := 320;
  FClient.SetAudioOn(False);
  FClient.Go;
end;

destructor TBatchJob.Destroy;
begin
  Cancel;
  FItems.Free;
  inherited Destroy;
end;

procedure TBatchJob.Cancel;
begin
  if FClient = nil then
    Exit;
  FreeClientLater(FClient);
  if FState in [bsConnecting, bsSending] then
  begin
    FState := bsFailed;
    FMsg := _('Đã huỷ');
  end;
end;

procedure TBatchJob.Finish(St: TBatchState; const M: string);
begin
  FState := St;
  FMsg := M;
  if FClient <> nil then
  begin
    FreeClientLater(FClient);
  end;
end;

procedure TBatchJob.Tick;
var
  xs: TXferItems;
  i, run, bad: Integer;
  firstErr: string;
begin
  if (FClient = nil) or (FState in [bsDone, bsFailed]) then
    Exit;
  if FClient.State = csClosed then
  begin
    if FClient.ErrText <> '' then
      Finish(bsFailed, FClient.ErrText)
    else
      Finish(bsFailed, _('Mất kết nối'));
    Exit;
  end;
  if FClient.State <> csActive then
  begin
    if GetTickCount64 - FT0 > 90000 then
      Finish(bsFailed, _('Không kết nối được trong 90 giây (máy tắt / ngoài mạng?)'));
    Exit;
  end;
  if not FStarted then
  begin
    if not FClient.HasCap('file') then   {noi18n}
    begin
      Finish(bsFailed, _('Máy kia chưa hỗ trợ truyền tệp (bản tDesKit cũ).'));
      Exit;
    end;
    if not FClient.CanControl then
    begin
      Finish(bsFailed, _('Máy kia không cho quyền điều khiển nên không nhận tệp.'));
      Exit;
    end;
    SendCollected;
    FStarted := True;
    FState := bsSending;
    FT0 := GetTickCount64;
    Exit;
  end;
  // tiến độ + xong khi mọi lượt gửi kết thúc và yên 1,5 giây (thư mục gửi lần lượt từng tệp)
  xs := FClient.Transfers;
  run := 0;
  bad := 0;
  FDone := 0;
  FTotal := 0;
  FFiles := 0;
  FFilesOk := 0;
  firstErr := '';
  for i := 0 to High(xs) do
    if xs[i].Upload then
    begin
      Inc(FFiles);
      Inc(FTotal, xs[i].Size);
      Inc(FDone, xs[i].Done);
      case xs[i].State of
        0: Inc(run);
        1: Inc(FFilesOk);
      else
        begin
          Inc(bad);
          if firstErr = '' then
            firstErr := xs[i].Name + ': ' + xs[i].Err;
        end;
      end;
    end;
  if (FFiles = 0) or (run > 0) then
  begin
    FQuiet := 0;
    if (FFiles = 0) and (GetTickCount64 - FT0 > 30000) then
      Finish(bsFailed, _('Không có tệp nào được gửi (đường dẫn sai?)'));
    Exit;
  end;
  if FQuiet = 0 then
  begin
    FQuiet := GetTickCount64;
    Exit;
  end;
  if GetTickCount64 - FQuiet < 1500 then
    Exit;
  if bad = 0 then
    Finish(bsDone, '')
  else
    Finish(bsFailed, Format(_('%d tệp lỗi – %s'), [bad, firstErr]));
end;

function TBatchJob.Percent: Integer;
begin
  if FState = bsDone then
    Exit(100);
  if FTotal <= 0 then
    Exit(0);
  Result := Round(FDone * 100 / FTotal);
  if Result > 99 then
    Result := 99;
end;

function BatchStateText(J: TBatchJob): string;
begin
  case J.State of
    bsConnecting: Result := _('Đang kết nối…');
    bsSending: Result := Format(_('Đang gửi %d%%'), [J.Percent]);
    bsDone: Result := Format(_('Xong – %d tệp'), [J.FilesOk]);
  else
    Result := _('Lỗi: ') + J.Msg;
  end;
end;

finalization
  GBookTmp.Free;

end.

{ tDesKit – danh sách file / project mở gần đây (DataDir/recent.txt: mỗi dòng "chế độ<TAB>giờ Unix<TAB>đường dẫn",
  mới nhất ở đầu, tối đa RECENT_MAX). Không phụ thuộc LCL. }
unit tdk_recent;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tdk_modes;

const
  RECENT_MAX = 30;

type
  TRecentItem = record
    Mode: TMode;
    Path: string;
    When: TDateTime;
  end;
  TRecentItems = array of TRecentItem;

{ ghi nhận một file vừa mở / lưu ở chế độ M (đưa lên đầu, bỏ bản trùng) }
procedure RecentAdd(M: TMode; const Path: string);
{ danh sách còn tồn tại trên đĩa, mới nhất trước }
function RecentList: TRecentItems;
procedure RecentClear;

implementation

uses
  DateUtils, Math, StrUtils, tdk_sys;

function RecentFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'recent.txt';
end;

function Load: TRecentItems;
var
  sl: TStringList;
  i: Integer;
  p: TStringArray;
  m: TMode;
begin
  Result := nil;
  if not FileExists(RecentFile) then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(RecentFile);
    except
      Exit;
    end;
    for i := 0 to sl.Count - 1 do
    begin
      p := sl[i].Split([#9], 3);
      if (Length(p) < 3) or not ModeOfKey(p[0], m) then
        Continue;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)].Mode := m;
      Result[High(Result)].When := UnixToDateTime(StrToInt64Def(p[1], 0), False);
      Result[High(Result)].Path := p[2];
    end;
  finally
    sl.Free;
  end;
end;

procedure Save(const A: TRecentItems);
var
  sl: TStringList;
  i: Integer;
begin
  sl := TStringList.Create;
  try
    for i := 0 to Min(High(A), RECENT_MAX - 1) do
      sl.Add(MODE_KEYS[A[i].Mode] + #9 + IntToStr(DateTimeToUnix(A[i].When, False)) + #9 + A[i].Path);
    try
      ForceDirectories(DataDir);
      sl.SaveToFile(RecentFile);
    except
      // thư mục dữ liệu chỉ đọc – bỏ qua, không làm phiền người dùng
    end;
  finally
    sl.Free;
  end;
end;

procedure RecentAdd(M: TMode; const Path: string);
var
  a, r: TRecentItems;
  i: Integer;
  fn: string;
begin
  if Path = '' then
    Exit;
  fn := ExpandFileName(Path);
  // file tạm của app (bản làm việc, gói KFN / MP3+G đã giải nén) không đưa vào danh sách
  if AnsiStartsText(IncludeTrailingPathDelimiter(DataDir), fn) then
    Exit;
  a := Load;
  SetLength(r, 1);
  r[0].Mode := M;
  r[0].Path := fn;
  r[0].When := Now;
  for i := 0 to High(a) do
    if not SameFileName(a[i].Path, fn) then
    begin
      SetLength(r, Length(r) + 1);
      r[High(r)] := a[i];
    end;
  Save(r);
end;

function RecentList: TRecentItems;
var
  a: TRecentItems;
  i: Integer;
begin
  Result := nil;
  a := Load;
  for i := 0 to High(a) do
    if FileExists(a[i].Path) or DirectoryExists(a[i].Path) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := a[i];
    end;
end;

procedure RecentClear;
begin
  if FileExists(RecentFile) then
    DeleteFile(RecentFile);
end;

end.

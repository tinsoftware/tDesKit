{ tDesKit – chạy chương trình con (ffmpeg) đọc stdout / stderr qua ống dẫn, có thể chọn **desktop** để chạy.
  FPC 3.2.2 TProcess trên Windows bỏ qua thuộc tính Desktop → chế độ dịch vụ (tiến trình phụ chạy bằng LocalSystem trong phiên
  console) phải tự gọi CreateProcessW với STARTUPINFO.lpDesktop = "winsta0\Default" hoặc "winsta0\Winlogon" (màn hình khoá /
  đăng nhập / UAC). Desktop = '' → dùng TProcess như thường (mọi nền tảng). Không phụ thuộc LCL. }
unit tdk_capproc;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Process;

type
  TCapProc = class
  private
    FProc: TProcess;
    {$IFDEF WINDOWS}
    FHProc, FHThread, FOutR, FErrR, FInW: THandle;
    {$ENDIF}
    FDesk: string;
    FStarted: Boolean;
  public
    Exe: string;
    Args: TStringList;
    Env: TStringList;       // rỗng = kế thừa môi trường
    constructor Create(const ADesktop: string);
    destructor Destroy; override;
    function Start(out Err: string): Boolean;
    function Running: Boolean;
    function OutAvail: Integer;
    function OutRead(var Buf; N: Integer): Integer;
    function ErrAvail: Integer;
    function ErrRead(var Buf; N: Integer): Integer;
    procedure Kill;
    property Desktop: string read FDesk;
  end;

implementation

{$IFDEF WINDOWS}
uses
  Windows;

function QuoteArg(const S: string): string;
var
  i, bs: Integer;
begin
  if (S <> '') and (Pos(' ', S) = 0) and (Pos(#9, S) = 0) and (Pos('"', S) = 0) then
    Exit(S);
  Result := '"';
  bs := 0;
  for i := 1 to Length(S) do
    if S[i] = '\' then
      Inc(bs)
    else if S[i] = '"' then
    begin
      Result := Result + StringOfChar('\', bs * 2 + 1) + '"';
      bs := 0;
    end
    else
    begin
      Result := Result + StringOfChar('\', bs) + S[i];
      bs := 0;
    end;
  Result := Result + StringOfChar('\', bs * 2) + '"';
end;
{$ENDIF}

constructor TCapProc.Create(const ADesktop: string);
begin
  inherited Create;
  FDesk := ADesktop;
  Args := TStringList.Create;
  Env := TStringList.Create;
end;

destructor TCapProc.Destroy;
begin
  Kill;
  {$IFDEF WINDOWS}
  if FHProc <> 0 then CloseHandle(FHProc);
  if FHThread <> 0 then CloseHandle(FHThread);
  if FOutR <> 0 then CloseHandle(FOutR);
  if FErrR <> 0 then CloseHandle(FErrR);
  if FInW <> 0 then CloseHandle(FInW);
  {$ENDIF}
  FreeAndNil(FProc);
  Args.Free;
  Env.Free;
  inherited Destroy;
end;

function TCapProc.Start(out Err: string): Boolean;
{$IFDEF WINDOWS}
var
  sa: TSecurityAttributes;
  outW, errW, inR: THandle;
  si: TStartupInfoW;
  pi: TProcessInformation;
  cmd, envBlk: UnicodeString;
  desk: UnicodeString;
  i: Integer;
  pEnv: Pointer;
{$ENDIF}
begin
  Result := False;
  Err := '';
  if FDesk = '' then
  begin
    FProc := TProcess.Create(nil);
    FProc.Executable := Exe;
    FProc.Parameters.Assign(Args);
    if Env.Count > 0 then
      FProc.Environment.Assign(Env);
    FProc.Options := [poUsePipes, poNoConsole];
    FProc.ShowWindow := swoHIDE;
    FProc.PipeBufferSize := 1 shl 20;   // như nhánh dịch vụ (CreatePipe 1 MB) – Windows mặc định chỉ 1 KB
    try
      FProc.Execute;
      FStarted := True;
      Result := True;
    except
      on E: Exception do
      begin
        Err := E.Message;
        FreeAndNil(FProc);
      end;
    end;
    Exit;
  end;
  {$IFDEF WINDOWS}
  FillChar(sa, SizeOf(sa), 0);
  sa.nLength := SizeOf(sa);
  sa.bInheritHandle := True;
  outW := 0; errW := 0; inR := 0;
  if not CreatePipe(FOutR, outW, @sa, 1 shl 20) or not CreatePipe(FErrR, errW, @sa, 65536) or
    not CreatePipe(inR, FInW, @sa, 4096) then
  begin
    Err := 'CreatePipe ' + IntToStr(GetLastError);
    Exit;
  end;
  // đầu đọc / ghi của tiến trình này không cho con kế thừa
  SetHandleInformation(FOutR, HANDLE_FLAG_INHERIT, 0);
  SetHandleInformation(FErrR, HANDLE_FLAG_INHERIT, 0);
  SetHandleInformation(FInW, HANDLE_FLAG_INHERIT, 0);
  cmd := UnicodeString(QuoteArg(Exe));
  for i := 0 to Args.Count - 1 do
    cmd := cmd + ' ' + UnicodeString(QuoteArg(Args[i]));
  desk := UnicodeString(FDesk);
  FillChar(si, SizeOf(si), 0);
  si.cb := SizeOf(si);
  PPointer(@si.lpDesktop)^ := PWideChar(desk);   // FPC khai báo lpDesktop của TStartupInfoW là PChar
  si.dwFlags := STARTF_USESTDHANDLES or STARTF_USESHOWWINDOW;
  si.wShowWindow := SW_HIDE;
  si.hStdInput := inR;
  si.hStdOutput := outW;
  si.hStdError := errW;
  pEnv := nil;
  envBlk := '';
  if Env.Count > 0 then
  begin
    for i := 0 to Env.Count - 1 do
      envBlk := envBlk + UnicodeString(Env[i]) + #0;
    envBlk := envBlk + #0;
    pEnv := PWideChar(envBlk);
  end;
  FillChar(pi, SizeOf(pi), 0);
  UniqueString(cmd);
  if CreateProcessW(nil, PWideChar(cmd), nil, nil, True, CREATE_NO_WINDOW or CREATE_UNICODE_ENVIRONMENT, pEnv, nil,
    si, pi) then
  begin
    FHProc := pi.hProcess;
    FHThread := pi.hThread;
    FStarted := True;
    Result := True;
  end
  else
    Err := 'CreateProcess ' + IntToStr(GetLastError);
  CloseHandle(outW);
  CloseHandle(errW);
  CloseHandle(inR);
  {$ELSE}
  Err := 'desktop';
  {$ENDIF}
end;

function TCapProc.Running: Boolean;
{$IFDEF WINDOWS}
var
  code: DWORD;
{$ENDIF}
begin
  if FProc <> nil then
    Exit(FProc.Running);
  Result := False;
  {$IFDEF WINDOWS}
  if (FHProc <> 0) and GetExitCodeProcess(FHProc, code) then
    Result := code = STILL_ACTIVE;
  {$ENDIF}
end;

function TCapProc.OutAvail: Integer;
{$IFDEF WINDOWS}
var
  n: DWORD;
{$ENDIF}
begin
  if FProc <> nil then
    Exit(FProc.Output.NumBytesAvailable);
  Result := 0;
  {$IFDEF WINDOWS}
  n := 0;
  if (FOutR <> 0) and PeekNamedPipe(FOutR, nil, 0, nil, @n, nil) then
    Result := n;
  {$ENDIF}
end;

function TCapProc.OutRead(var Buf; N: Integer): Integer;
{$IFDEF WINDOWS}
var
  got: DWORD;
{$ENDIF}
begin
  if FProc <> nil then
    Exit(FProc.Output.Read(Buf, N));
  Result := 0;
  {$IFDEF WINDOWS}
  got := 0;
  if ReadFile(FOutR, Buf, N, got, nil) then
    Result := got;
  {$ENDIF}
end;

function TCapProc.ErrAvail: Integer;
{$IFDEF WINDOWS}
var
  n: DWORD;
{$ENDIF}
begin
  if FProc <> nil then
    Exit(FProc.Stderr.NumBytesAvailable);
  Result := 0;
  {$IFDEF WINDOWS}
  n := 0;
  if (FErrR <> 0) and PeekNamedPipe(FErrR, nil, 0, nil, @n, nil) then
    Result := n;
  {$ENDIF}
end;

function TCapProc.ErrRead(var Buf; N: Integer): Integer;
{$IFDEF WINDOWS}
var
  got: DWORD;
{$ENDIF}
begin
  if FProc <> nil then
    Exit(FProc.Stderr.Read(Buf, N));
  Result := 0;
  {$IFDEF WINDOWS}
  got := 0;
  if ReadFile(FErrR, Buf, N, got, nil) then
    Result := got;
  {$ENDIF}
end;

procedure TCapProc.Kill;
begin
  if not FStarted then
    Exit;
  try
    if FProc <> nil then
    begin
      if FProc.Running then
      begin
        FProc.Terminate(0);
        // chờ thoát hẳn (tối đa 2 giây): ffmpeg cũ còn giữ Desktop Duplication thì ffmpeg mới của phiên sau không chụp được
        FProc.WaitOnExit(2000);
      end;
    end
    {$IFDEF WINDOWS}
    else if (FHProc <> 0) and Running then
    begin
      TerminateProcess(FHProc, 0);
      WaitForSingleObject(FHProc, 2000);
    end
    {$ENDIF};
  except
  end;
end;

end.

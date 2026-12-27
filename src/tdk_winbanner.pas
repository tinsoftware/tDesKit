{ tDesKit – dải báo "đang bị điều khiển" của tiến trình phụ chế độ dịch vụ (không LCL): cửa sổ Win32 luôn nổi trên cùng, giữa mép
  trên màn hình chính, chữ "<ai> đang điều khiển máy này" + nút Ngắt. Luồng riêng tự chuyển sang desktop đang nhận nhập (Default /
  Winlogon) để dải báo hiện cả trên màn hình khoá. Không có chế độ ẩn – có phiên là có dải báo (quy tắc bảo mật của tDesKit). }
unit tdk_winbanner;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs;

type
  TWinBanner = class(TThread)
  private
    FLock: TCriticalSection;
    FText, FBtn: string;
    FKick: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(const BtnCaption: string);
    destructor Destroy; override;
    { '' = ẩn }
    procedure SetText(const S: string);
    { người dùng vừa bấm Ngắt (đọc xong tự xoá) }
    function TakeKick: Boolean;
  end;

implementation

{$IFDEF WINDOWS}
uses
  Windows, tdk_capture;

function SetThreadDesktop_(h: THandle): BOOL; stdcall; external 'user32.dll' name 'SetThreadDesktop';
function OpenInputDesktop_(dwFlags: DWORD; fInherit: BOOL; dwDesiredAccess: DWORD): THandle; stdcall;
  external 'user32.dll' name 'OpenInputDesktop';
function CloseDesktop_(h: THandle): BOOL; stdcall; external 'user32.dll' name 'CloseDesktop';

const
  CLS = 'tDesKitSessionBanner';   {noi18n}
  ID_KICK = 101;
  BW = 560;
  BH = 44;

var
  GBanner: TWinBanner;
  GBrush: HBRUSH;
  GFont: HFONT;

function WndProc(h: HWND; msg: UINT; wp: WPARAM; lp: LPARAM): LRESULT; stdcall;
var
  ps: TPaintStruct;
  dc: HDC;
  r: TRect;
  t: UnicodeString;
begin
  case msg of
    WM_ERASEBKGND:
      begin
        GetClientRect(h, r);
        FillRect(HDC(wp), r, GBrush);
        Exit(1);
      end;
    WM_PAINT:
      begin
        dc := BeginPaint(h, ps);
        GetClientRect(h, r);
        r.Left := 14;
        r.Right := r.Right - 110;
        SetBkMode(dc, TRANSPARENT);
        SetTextColor(dc, $FFFFFF);
        SelectObject(dc, GFont);
        GBanner.FLock.Enter;
        t := UnicodeString(GBanner.FText);
        GBanner.FLock.Leave;
        DrawTextW(dc, PWideChar(t), -1, r, DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS or DT_NOPREFIX);
        EndPaint(h, ps);
        Exit(0);
      end;
    WM_COMMAND:
      if LOWORD(wp) = ID_KICK then
      begin
        GBanner.FLock.Enter;
        GBanner.FKick := True;
        GBanner.FLock.Leave;
        Exit(0);
      end;
    WM_MOUSEACTIVATE:
      Exit(MA_NOACTIVATE);
  end;
  Result := DefWindowProcW(h, msg, wp, lp);
end;

procedure TWinBanner.Execute;
var
  wc: TWndClassW;
  wnd, btn: HWND;
  m: TMsg;
  cur, want: string;
  shown: string;
  hd, hdPrev: THandle;
  btnCap: UnicodeString;
  x: Integer;
begin
  GBanner := Self;
  hdPrev := 0;
  GBrush := CreateSolidBrush($00261A16);   // nền tối (BGR) như dải báo bản giao diện
  GFont := CreateFontW(-15, 0, 0, 0, FW_SEMIBOLD, 0, 0, 0, DEFAULT_CHARSET, 0, 0, 5 {CLEARTYPE_QUALITY}, 0, 'Segoe UI');
  FillChar(wc, SizeOf(wc), 0);
  wc.lpfnWndProc := @WndProc;
  wc.hInstance := HInstance;
  wc.hCursor := LoadCursor(0, IDC_ARROW);
  wc.lpszClassName := CLS;
  RegisterClassW(wc);
  wnd := 0;
  cur := '';
  shown := '';
  btnCap := UnicodeString(FBtn);
  while not Terminated do
  begin
    FLock.Enter;
    want := FText;
    FLock.Leave;
    // desktop đang nhận nhập đổi (khoá / mở khoá / UAC) → huỷ cửa sổ, chuyển luồng sang desktop mới
    if want <> '' then
    begin
      if InputDesktopName <> cur then
      begin
        if wnd <> 0 then
        begin
          DestroyWindow(wnd);
          wnd := 0;
        end;
        hd := OpenInputDesktop_(0, False, $01FF);
        if (hd <> 0) and SetThreadDesktop_(hd) then
        begin
          cur := InputDesktopName;
          if hdPrev <> 0 then
            CloseDesktop_(hdPrev);   // desktop cũ luồng không còn gắn – đóng (không rò mỗi lần khoá / UAC)
          hdPrev := hd;
        end
        else if hd <> 0 then
          CloseDesktop_(hd);
      end;
      if wnd = 0 then
      begin
        x := (GetSystemMetrics(SM_CXSCREEN) - BW) div 2;
        wnd := CreateWindowExW(WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE, CLS, 'tDesKit', WS_POPUP or WS_BORDER,
          x, 0, BW, BH, 0, 0, HInstance, nil);
        btn := CreateWindowExW(0, 'BUTTON', PWideChar(btnCap), WS_CHILD or WS_VISIBLE or BS_PUSHBUTTON, BW - 100, 7, 90, BH - 16,
          wnd, ID_KICK, HInstance, nil);
        SendMessageW(btn, WM_SETFONT, WPARAM(GFont), 1);
        ShowWindow(wnd, SW_SHOWNOACTIVATE);
        shown := '';
      end;
      if want <> shown then
      begin
        InvalidateRect(wnd, nil, True);
        shown := want;
      end;
      SetWindowPos(wnd, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
    end
    else if wnd <> 0 then
    begin
      DestroyWindow(wnd);
      wnd := 0;
    end;
    while PeekMessageW(m, 0, 0, 0, PM_REMOVE) do
    begin
      TranslateMessage(m);
      DispatchMessageW(m);
    end;
    Sleep(100);
  end;
  if wnd <> 0 then
    DestroyWindow(wnd);
end;
{$ELSE}
procedure TWinBanner.Execute;
begin
  while not Terminated do
    Sleep(200);
end;
{$ENDIF}

constructor TWinBanner.Create(const BtnCaption: string);
begin
  FLock := SyncObjs.TCriticalSection.Create;
  FBtn := BtnCaption;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TWinBanner.Destroy;
begin
  Terminate;
  WaitFor;
  FLock.Free;
  inherited Destroy;
end;

procedure TWinBanner.SetText(const S: string);
begin
  FLock.Enter;
  FText := S;
  FLock.Leave;
end;

function TWinBanner.TakeKick: Boolean;
begin
  FLock.Enter;
  Result := FKick;
  FKick := False;
  FLock.Leave;
end;

end.

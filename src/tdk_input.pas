{ tDesKit – Input Engine: đưa chuột / bàn phím từ máy điều khiển vào máy này (chỉ khi người dùng đã cấp quyền điều khiển).
  Không phụ thuộc LCL. Một bộ cho cả tiến trình (khoá riêng), nhớ phím / nút đang giữ để nhả hết khi mất kết nối.
  - Windows: SendInput (toạ độ tuyệt đối trên desktop ảo; chữ Unicode qua KEYEVENTF_UNICODE – gõ tiếng Việt từ bộ gõ máy kia).
    Không giả lập được Ctrl+Alt+Del và cửa sổ UAC (secure desktop) – đúng chính sách Windows.
  - Linux X11: XTest (libXtst nạp động – máy không có X vẫn chạy bản dòng lệnh); chữ ngoài bàn phím: gán tạm một mã phím trống.
  - macOS: chưa có (cần quyền Trợ năng + CGEvent) – báo không hỗ trợ.
  Mã phím ảo theo kiểu Windows (trùng VK_* của LCL). }
unit tdk_input;

{$mode objfpc}{$H+}
{$PACKRECORDS C}

interface

uses
  SysUtils;

{ máy này nhận điều khiển được không; Why = lý do (đã dịch) }
function InputSupported(out Why: string): Boolean;
{ X, Y: pixel trên desktop ảo }
procedure InjectMove(X, Y: Integer);
{ Btn: 1 trái, 2 phải, 3 giữa }
procedure InjectButton(Btn: Integer; Down: Boolean);
{ 120 = một nấc; dương = lên / phải }
procedure InjectWheel(DY, DX: Integer);
procedure InjectKey(Vk: Integer; Down: Boolean);
procedure InjectText(const Utf8: string);
{ nhả mọi phím / nút đang giữ (mất kết nối, đổi quyền) }
procedure InjectReleaseAll;
{ Ctrl+Alt+Del (Secure Attention Sequence): chỉ chế độ dịch vụ Windows – SendSAS của sas.dll (Windows cho dịch vụ gọi khi chính sách
  SoftwareSASGeneration bật – trình cài dịch vụ của tDesKit bật mức "Dịch vụ"). False nếu không làm được }
function InjectSAS: Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}dynlibs, ctypes,{$ENDIF}
  SyncObjs, tdk_i18n, tdk_capture;

var
  Lock: TCriticalSection;
  KeysDown: array[0..255] of Boolean;
  BtnDown: array[1..3] of Boolean;

{ ==================== Windows ==================== }
{$IFDEF WINDOWS}
type
  TMouseInp = record
    dx, dy: LongInt;
    mouseData, dwFlags, time: DWORD;
    dwExtraInfo: PtrUInt;
  end;
  TKbdInp = record
    wVk, wScan: Word;
    dwFlags, time: DWORD;
    dwExtraInfo: PtrUInt;
  end;
  TInp = record
    itype: DWORD;
    case Integer of
      0: (mi: TMouseInp);
      1: (ki: TKbdInp);
  end;

const
  INPUT_MOUSE = 0;
  INPUT_KEYBOARD = 1;
  MEF_MOVE = $0001;
  MEF_LEFTDOWN = $0002;
  MEF_LEFTUP = $0004;
  MEF_RIGHTDOWN = $0008;
  MEF_RIGHTUP = $0010;
  MEF_MIDDLEDOWN = $0020;
  MEF_MIDDLEUP = $0040;
  MEF_WHEEL = $0800;
  MEF_HWHEEL = $1000;
  MEF_VIRTUALDESK = $4000;
  MEF_ABSOLUTE = $8000;
  KEF_EXTENDED = $0001;
  KEF_KEYUP = $0002;
  KEF_UNICODE = $0004;

function SendInput_(n: UINT; p: Pointer; cb: Integer): UINT; stdcall; external 'user32.dll' name 'SendInput';
function MapVirtualKeyW_(code, mapType: UINT): UINT; stdcall; external 'user32.dll' name 'MapVirtualKeyW';

procedure SendOne(var I: TInp);
begin
  AttachInputDesktop;   // chế độ dịch vụ: gửi phím / chuột vào desktop đang hiện (kể cả màn hình khoá, UAC)
  SendInput_(1, @I, SizeOf(TInp));
end;

function InputSupported(out Why: string): Boolean;
begin
  Why := '';
  Result := True;
end;

procedure InjectMove(X, Y: Integer);
var
  i: TInp;
  vx, vy, vw, vh: Integer;
begin
  vx := GetSystemMetrics(76);   // SM_XVIRTUALSCREEN
  vy := GetSystemMetrics(77);
  vw := GetSystemMetrics(78);
  vh := GetSystemMetrics(79);
  if (vw < 2) or (vh < 2) then
    Exit;
  FillChar(i, SizeOf(i), 0);
  i.itype := INPUT_MOUSE;
  i.mi.dx := Round((X - vx) * 65535 / (vw - 1));
  i.mi.dy := Round((Y - vy) * 65535 / (vh - 1));
  i.mi.dwFlags := MEF_MOVE or MEF_ABSOLUTE or MEF_VIRTUALDESK;
  SendOne(i);
end;

procedure RawButton(Btn: Integer; Down: Boolean);
var
  i: TInp;
begin
  FillChar(i, SizeOf(i), 0);
  i.itype := INPUT_MOUSE;
  case Btn of
    1: if Down then i.mi.dwFlags := MEF_LEFTDOWN else i.mi.dwFlags := MEF_LEFTUP;
    2: if Down then i.mi.dwFlags := MEF_RIGHTDOWN else i.mi.dwFlags := MEF_RIGHTUP;
    3: if Down then i.mi.dwFlags := MEF_MIDDLEDOWN else i.mi.dwFlags := MEF_MIDDLEUP;
  else
    Exit;
  end;
  SendOne(i);
end;

procedure RawWheel(DY, DX: Integer);
var
  i: TInp;
begin
  if DY <> 0 then
  begin
    FillChar(i, SizeOf(i), 0);
    i.itype := INPUT_MOUSE;
    i.mi.dwFlags := MEF_WHEEL;
    i.mi.mouseData := DWORD(LongInt(DY));
    SendOne(i);
  end;
  if DX <> 0 then
  begin
    FillChar(i, SizeOf(i), 0);
    i.itype := INPUT_MOUSE;
    i.mi.dwFlags := MEF_HWHEEL;
    i.mi.mouseData := DWORD(LongInt(DX));
    SendOne(i);
  end;
end;

function IsExtended(Vk: Integer): Boolean;
begin
  case Vk of
    $21..$28, $2C, $2D, $2E, $5B, $5C, $5D, $6F, $90, $A3, $A5: Result := True;
  else
    Result := False;
  end;
end;

procedure RawKey(Vk: Integer; Down: Boolean);
var
  i: TInp;
begin
  FillChar(i, SizeOf(i), 0);
  i.itype := INPUT_KEYBOARD;
  i.ki.wVk := Vk;
  i.ki.wScan := MapVirtualKeyW_(Vk, 0);
  if IsExtended(Vk) then
    i.ki.dwFlags := KEF_EXTENDED;
  if not Down then
    i.ki.dwFlags := i.ki.dwFlags or KEF_KEYUP;
  SendOne(i);
end;

procedure RawUnit(U: Word; Down: Boolean);
var
  i: TInp;
begin
  FillChar(i, SizeOf(i), 0);
  i.itype := INPUT_KEYBOARD;
  i.ki.wScan := U;
  i.ki.dwFlags := KEF_UNICODE;
  if not Down then
    i.ki.dwFlags := i.ki.dwFlags or KEF_KEYUP;
  SendOne(i);
end;

procedure RawText(const Utf8: string);
var
  w: UnicodeString;
  k: Integer;
begin
  w := UTF8Decode(Utf8);
  for k := 1 to Length(w) do
    if w[k] = #10 then
    begin
      RawKey($0D, True);
      RawKey($0D, False);
    end
    else if w[k] <> #13 then
    begin
      RawUnit(Ord(w[k]), True);
      RawUnit(Ord(w[k]), False);
    end;
end;
{$ENDIF}

{ ==================== Linux X11 (XTest) ==================== }
{$IFDEF UNIX}
{$IFNDEF DARWIN}
type
  TXOpenDisplay = function(name: PChar): Pointer; cdecl;
  TXKeysymToKeycode = function(dpy: Pointer; ks: culong): cuchar; cdecl;
  TXFlush = function(dpy: Pointer): cint; cdecl;
  TXSync = function(dpy: Pointer; discard: cint): cint; cdecl;
  TXDisplayKeycodes = function(dpy: Pointer; minK, maxK: pcint): cint; cdecl;
  TXGetKeyboardMapping = function(dpy: Pointer; first: cuchar; count: cint; per: pcint): pculong; cdecl;
  TXChangeKeyboardMapping = function(dpy: Pointer; first, per: cint; syms: pculong; num: cint): cint; cdecl;
  TXFree = function(p: Pointer): cint; cdecl;
  TXTestFakeMotionEvent = function(dpy: Pointer; scr, x, y: cint; delay: culong): cint; cdecl;
  TXTestFakeButtonEvent = function(dpy: Pointer; button: cuint; press: cint; delay: culong): cint; cdecl;
  TXTestFakeKeyEvent = function(dpy: Pointer; code: cuint; press: cint; delay: culong): cint; cdecl;

var
  XLoaded: Integer = 0;   // 0 chưa thử, 1 được, -1 không có
  XErr: string = '';
  Dpy: Pointer = nil;
  XOpenDisplay: TXOpenDisplay;
  XKeysymToKeycode: TXKeysymToKeycode;
  XFlush: TXFlush;
  XSync: TXSync;
  XDisplayKeycodes: TXDisplayKeycodes;
  XGetKeyboardMapping: TXGetKeyboardMapping;
  XChangeKeyboardMapping: TXChangeKeyboardMapping;
  XFree: TXFree;
  XTestFakeMotionEvent: TXTestFakeMotionEvent;
  XTestFakeButtonEvent: TXTestFakeButtonEvent;
  XTestFakeKeyEvent: TXTestFakeKeyEvent;
  Scratch: array[0..7] of Integer;   // các mã phím trống để gõ ký tự không có trên bàn phím (xoay vòng)
  ScratchN: Integer = 0;
  ScratchI: Integer = 0;

function LoadX: Boolean;
var
  h1, h2: TLibHandle;
  mn, mx, per, k, j: cint;
  map: pculong;
  empty: Boolean;
  w2: array[0..1] of culong;
begin
  if XLoaded <> 0 then
    Exit(XLoaded > 0);
  XLoaded := -1;
  h1 := LoadLibrary('libX11.so.6');
  h2 := LoadLibrary('libXtst.so.6');
  if (h1 = NilHandle) or (h2 = NilHandle) then
  begin
    XErr := _('Thiếu thư viện X11 / XTest (Ubuntu / Debian: sudo apt install libxtst6).');
    Exit(False);
  end;
  Pointer(XOpenDisplay) := GetProcAddress(h1, 'XOpenDisplay');
  Pointer(XKeysymToKeycode) := GetProcAddress(h1, 'XKeysymToKeycode');
  Pointer(XFlush) := GetProcAddress(h1, 'XFlush');
  Pointer(XSync) := GetProcAddress(h1, 'XSync');
  Pointer(XDisplayKeycodes) := GetProcAddress(h1, 'XDisplayKeycodes');
  Pointer(XGetKeyboardMapping) := GetProcAddress(h1, 'XGetKeyboardMapping');
  Pointer(XChangeKeyboardMapping) := GetProcAddress(h1, 'XChangeKeyboardMapping');
  Pointer(XFree) := GetProcAddress(h1, 'XFree');
  Pointer(XTestFakeMotionEvent) := GetProcAddress(h2, 'XTestFakeMotionEvent');
  Pointer(XTestFakeButtonEvent) := GetProcAddress(h2, 'XTestFakeButtonEvent');
  Pointer(XTestFakeKeyEvent) := GetProcAddress(h2, 'XTestFakeKeyEvent');
  if not (Assigned(XOpenDisplay) and Assigned(XTestFakeKeyEvent) and Assigned(XChangeKeyboardMapping)) then
  begin
    XErr := _('Thư viện X11 / XTest không đúng.');
    Exit(False);
  end;
  Dpy := XOpenDisplay(nil);
  if Dpy = nil then
  begin
    XErr := _('Không mở được màn hình X11 (biến DISPLAY).');
    Exit(False);
  end;
  // tìm một mã phím không gán ký hiệu nào (từ cuối) để gõ ký tự lạ
  mn := 8;
  mx := 255;
  XDisplayKeycodes(Dpy, @mn, @mx);
  per := 0;
  map := XGetKeyboardMapping(Dpy, mn, mx - mn + 1, @per);
  if map <> nil then
  begin
    for k := mx downto mn do
    begin
      empty := True;
      for j := 0 to per - 1 do
        if map[(k - mn) * per + j] <> 0 then
          empty := False;
      if empty and (ScratchN <= High(Scratch)) then
      begin
        Scratch[ScratchN] := k;
        Inc(ScratchN);
      end;
    end;
    XFree(map);
  end;
  if ScratchN = 0 then
  begin
    Scratch[0] := mx;
    ScratchN := 1;
  end;
  // làm nóng: lần gán bảng phím đầu tiên của tiến trình bị ứng dụng nhận bỏ qua (thử trên Xvfb / Xorg) – gán thử một lần trước
  for k := 0 to ScratchN - 1 do
  begin
    w2[0] := $01000000 or $20AB;
    w2[1] := w2[0];
    XChangeKeyboardMapping(Dpy, Scratch[k], 2, @w2[0], 1);
  end;
  XSync(Dpy, 0);
  XLoaded := 1;
  Result := True;
end;

function InputSupported(out Why: string): Boolean;
begin
  Why := '';
  Lock.Enter;
  try
    Result := LoadX;
    if not Result then
      Why := XErr;
  finally
    Lock.Leave;
  end;
end;

procedure InjectMove(X, Y: Integer);
begin
  Lock.Enter;
  try
    if not LoadX then
      Exit;
    XTestFakeMotionEvent(Dpy, -1, X, Y, 0);
    XFlush(Dpy);
  finally
    Lock.Leave;
  end;
end;

procedure RawButton(Btn: Integer; Down: Boolean);
var
  b: Integer;
begin
  if not LoadX then
    Exit;
  case Btn of
    1: b := 1;
    2: b := 3;
    3: b := 2;
  else
    Exit;
  end;
  XTestFakeButtonEvent(Dpy, b, Ord(Down), 0);
  XFlush(Dpy);
end;

procedure RawWheel(DY, DX: Integer);
var
  n, b, k: Integer;
begin
  if not LoadX then
    Exit;
  n := Abs(DY) div 120;
  if (n = 0) and (DY <> 0) then
    n := 1;
  if DY > 0 then b := 4 else b := 5;
  for k := 1 to n do
  begin
    XTestFakeButtonEvent(Dpy, b, 1, 0);
    XTestFakeButtonEvent(Dpy, b, 0, 0);
  end;
  n := Abs(DX) div 120;
  if (n = 0) and (DX <> 0) then
    n := 1;
  if DX > 0 then b := 7 else b := 6;
  for k := 1 to n do
  begin
    XTestFakeButtonEvent(Dpy, b, 1, 0);
    XTestFakeButtonEvent(Dpy, b, 0, 0);
  end;
  XFlush(Dpy);
end;

function VkToKeysym(Vk: Integer): culong;
begin
  case Vk of
    $08: Result := $FF08;
    $09: Result := $FF09;
    $0D: Result := $FF0D;
    $10, $A0: Result := $FFE1;
    $A1: Result := $FFE2;
    $11, $A2: Result := $FFE3;
    $A3: Result := $FFE4;
    $12, $A4: Result := $FFE9;
    $A5: Result := $FFEA;
    $13: Result := $FF13;
    $14: Result := $FFE5;
    $1B: Result := $FF1B;
    $20: Result := $20;
    $21: Result := $FF55;
    $22: Result := $FF56;
    $23: Result := $FF57;
    $24: Result := $FF50;
    $25: Result := $FF51;
    $26: Result := $FF52;
    $27: Result := $FF53;
    $28: Result := $FF54;
    $2C: Result := $FF61;
    $2D: Result := $FF63;
    $2E: Result := $FFFF;
    $30..$39: Result := Vk;
    $41..$5A: Result := Vk + $20;
    $5B: Result := $FFEB;
    $5C: Result := $FFEC;
    $5D: Result := $FF67;
    $60..$69: Result := $FFB0 + (Vk - $60);
    $6A: Result := $FFAA;
    $6B: Result := $FFAB;
    $6D: Result := $FFAD;
    $6E: Result := $FFAE;
    $6F: Result := $FFAF;
    $70..$87: Result := $FFBE + (Vk - $70);
    $90: Result := $FF7F;
    $91: Result := $FF14;
    $BA: Result := $3B;
    $BB: Result := $3D;
    $BC: Result := $2C;
    $BD: Result := $2D;
    $BE: Result := $2E;
    $BF: Result := $2F;
    $C0: Result := $60;
    $DB: Result := $5B;
    $DC: Result := $5C;
    $DD: Result := $5D;
    $DE: Result := $27;
  else
    Result := 0;
  end;
end;

procedure RawKey(Vk: Integer; Down: Boolean);
var
  ks: culong;
  kc: Integer;
begin
  if not LoadX then
    Exit;
  ks := VkToKeysym(Vk);
  if ks = 0 then
    Exit;
  kc := XKeysymToKeycode(Dpy, ks);
  if kc = 0 then
    Exit;
  XTestFakeKeyEvent(Dpy, kc, Ord(Down), 0);
  XFlush(Dpy);
end;

{ ký hiệu ở mức 0 / 1 của mã phím }
function LevelOf(Kc: Integer; Ks: culong): Integer;
var
  per: cint;
  map: pculong;
begin
  Result := -1;
  per := 0;
  map := XGetKeyboardMapping(Dpy, Kc, 1, @per);
  if map = nil then
    Exit;
  if (per > 0) and (map[0] = Ks) then
    Result := 0
  else if (per > 1) and (map[1] = Ks) then
    Result := 1;
  XFree(map);
end;

procedure TypeKeysym(Ks: culong);
var
  kc, lv, sh: Integer;
  syms: array[0..1] of culong;
begin
  kc := XKeysymToKeycode(Dpy, Ks);
  lv := -1;
  if kc <> 0 then
    lv := LevelOf(kc, Ks);
  if lv < 0 then
  begin
    // ký tự không có trên bàn phím (VD chữ Việt có dấu): gán tạm vào mã phím trống
    // xoay vòng nhiều mã phím trống: ký tự trước còn đang được ứng dụng đọc thì không bị gán đè
    kc := Scratch[ScratchI mod ScratchN];
    Inc(ScratchI);
    syms[0] := Ks;
    syms[1] := Ks;
    XChangeKeyboardMapping(Dpy, kc, 2, @syms[0], 1);
    XSync(Dpy, 0);
    Sleep(15);   // để ứng dụng nhận thông báo đổi bảng phím trước phím bấm
    lv := 0;
  end;
  sh := 0;
  if lv = 1 then
  begin
    sh := XKeysymToKeycode(Dpy, $FFE1);
    XTestFakeKeyEvent(Dpy, sh, 1, 0);
  end;
  XTestFakeKeyEvent(Dpy, kc, 1, 0);
  XTestFakeKeyEvent(Dpy, kc, 0, 0);
  if sh <> 0 then
    XTestFakeKeyEvent(Dpy, sh, 0, 0);
  XSync(Dpy, 0);
end;

procedure RawText(const Utf8: string);
var
  w: UnicodeString;
  k: Integer;
  cp: LongWord;
begin
  if not LoadX then
    Exit;
  w := UTF8Decode(Utf8);
  k := 1;
  while k <= Length(w) do
  begin
    cp := Ord(w[k]);
    if (cp >= $D800) and (cp <= $DBFF) and (k < Length(w)) then
    begin
      cp := $10000 + ((cp - $D800) shl 10) + (Ord(w[k + 1]) - $DC00);
      Inc(k);
    end;
    Inc(k);
    case cp of
      10: TypeKeysym($FF0D);
      9: TypeKeysym($FF09);
      13: ;
      $20..$7E, $A0..$FF: TypeKeysym(cp);
    else
      if cp >= $20 then
        TypeKeysym($01000000 or cp);
    end;
  end;
  XFlush(Dpy);
end;
{$ELSE}
{ macOS – chưa có }
function InputSupported(out Why: string): Boolean;
begin
  Why := _('macOS: điều khiển từ xa máy Mac đang được phát triển (cần quyền Trợ năng).');
  Result := False;
end;

procedure InjectMove(X, Y: Integer);
begin
end;

procedure RawButton(Btn: Integer; Down: Boolean);
begin
end;

procedure RawWheel(DY, DX: Integer);
begin
end;

procedure RawKey(Vk: Integer; Down: Boolean);
begin
end;

procedure RawText(const Utf8: string);
begin
end;
{$ENDIF}
{$ENDIF}

{ ==================== chung ==================== }

procedure InjectButton(Btn: Integer; Down: Boolean);
begin
  if (Btn < 1) or (Btn > 3) then
    Exit;
  Lock.Enter;
  try
    BtnDown[Btn] := Down;
    RawButton(Btn, Down);
  finally
    Lock.Leave;
  end;
end;

procedure InjectWheel(DY, DX: Integer);
begin
  Lock.Enter;
  try
    RawWheel(DY, DX);
  finally
    Lock.Leave;
  end;
end;

procedure InjectKey(Vk: Integer; Down: Boolean);
begin
  if (Vk <= 0) or (Vk > 255) then
    Exit;
  Lock.Enter;
  try
    KeysDown[Vk] := Down;
    RawKey(Vk, Down);
  finally
    Lock.Leave;
  end;
end;

procedure InjectText(const Utf8: string);
begin
  if Utf8 = '' then
    Exit;
  Lock.Enter;
  try
    RawText(Utf8);
  finally
    Lock.Leave;
  end;
end;

procedure InjectReleaseAll;
var
  k: Integer;
begin
  Lock.Enter;
  try
    for k := 1 to 255 do
      if KeysDown[k] then
      begin
        KeysDown[k] := False;
        RawKey(k, False);
      end;
    for k := 1 to 3 do
      if BtnDown[k] then
      begin
        BtnDown[k] := False;
        RawButton(k, False);
      end;
  finally
    Lock.Leave;
  end;
end;

function InjectSAS: Boolean;
{$IFDEF WINDOWS}
type
  TSendSAS = procedure(AsUser: BOOL); stdcall;
var
  h: THandle;
  f: TSendSAS;
{$ENDIF}
begin
  Result := False;
  {$IFDEF WINDOWS}
  if not ServiceAgentMode then
    Exit;
  h := LoadLibrary('sas.dll');
  if h = 0 then
    Exit;
  Pointer(f) := GetProcAddress(h, 'SendSAS');
  if Assigned(f) then
  begin
    f(False);
    Result := True;
  end;
  FreeLibrary(h);
  {$ENDIF}
end;

initialization
  Lock := TCriticalSection.Create;

finalization
  Lock.Free;

end.

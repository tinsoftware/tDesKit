{ tDesKit – cửa sổ một phiên điều khiển (máy điều khiển): thanh phiên (tên máy, trạng thái, độ trễ, tốc độ, màn hình, chất lượng,
  vừa cửa sổ / 1:1, toàn màn hình, clipboard, ngắt) + khung hình máy kia.
  - Khung hình: TRemoteClient.Grab (BGRA) → TBitmap theo bộ đếm giờ 15 ms (luồng nền không gọi ngược vào giao diện).
  - Chuột: toạ độ chuẩn hoá 0..65535 trong vùng ảnh đang vẽ. Phím: phím ký tự (không kèm Ctrl / Alt / Win) gửi dạng CHỮ đã qua bộ gõ
    của máy này (gõ tiếng Việt bằng Unikey / EVKey trên máy điều khiển); phím chức năng và tổ hợp gửi mã phím ảo.
  - Rời cửa sổ / mất tiêu điểm → nhả mọi phím ở máy kia. Ctrl+Alt+Enter: bật / tắt toàn màn hình (không gửi sang máy kia).
  Mỗi phiên một cửa sổ – điều khiển nhiều máy cùng lúc được. }
unit tdk_rdform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Dialogs, LCLType, LCLIntf, Clipbrd,
  GraphType, IntfGraphics, tdk_ui, tdk_combo, tdk_client, tdk_filesform, tdk_chat;

type
  TRemoteForm = class;

  { khung hình máy kia }
  TRemoteCanvas = class(TCustomControl)
  private
    FForm: TRemoteForm;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
  end;

  TRemoteForm = class(TForm)
  private
    FClient: TRemoteClient;
    FAddr, FPass: string;
    FViewOnly: Boolean;
    FQuality: Integer;
    Bar: TPanel;
    LblName, LblState: TLabel;
    CScreen, CQuality: TTdkCombo;
    BtnFit, BtnFull, BtnClip, BtnBye, BtnAgain, BtnFiles, BtnSas, BtnRdp, BtnChat, BtnAudio, BtnTalk: TTdkButton;
    FFiles: TFilesForm;
    FChat: TChatForm;
    View: TRemoteCanvas;
    FTimer: TTimer;
    FBmp: TBitmap;
    FBuf: TBytes;
    FSeq, FFrameW, FFrameH: Integer;
    FOneToOne, FFull: Boolean;
    FLastState: TClientState;
    FDrawRect: TRect;
    FSentDown: array[0..255] of Boolean;
    FLastClip: string;
    FScreensSig: string;
    FMsg: string;
    FAsked: Boolean;
    FPrevBounds: TRect;
    FPrevState: TWindowState;
    procedure StartClient;
  private
    FExpectFp: string;
    procedure Tick(Sender: TObject);
    procedure UpdateBar;
    procedure FillScreens;
    procedure ScreenChange(Sender: TObject);
    procedure QualityChange(Sender: TObject);
    procedure FitClick(Sender: TObject);
    procedure FullClick(Sender: TObject);
    procedure ClipClick(Sender: TObject);
    procedure FilesClick(Sender: TObject);
    procedure ChatClick(Sender: TObject);
    procedure AudioClick(Sender: TObject);
    procedure TalkClick(Sender: TObject);
    procedure TalkLook;
    procedure AudioLook;
    function ChatSend(Sender: TObject; const S: string): Boolean;
    procedure EnsureChat;
    procedure SasClick(Sender: TObject);
    procedure RdpClick(Sender: TObject);
    procedure DropFiles(Sender: TObject; const FileNames: array of string);
    procedure ByeClick(Sender: TObject);
    procedure AgainClick(Sender: TObject);
    procedure FormKeyDown_(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormKeyUp_(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormUtf8Key(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure FormDeactivate_(Sender: TObject);
    procedure FormActivate_(Sender: TObject);
    procedure FormClose_(Sender: TObject; var CloseAction: TCloseAction);
    procedure BarResize(Sender: TObject);
    procedure SetFull(On: Boolean);
    function Norm(X, Y: Integer; out NX, NY: Integer): Boolean;
    function HasControl: Boolean;
  public
    RememberPass: Boolean;
    { AExpectFp: mật khẩu đã lưu của máy này → chỉ gửi cho đúng máy đó }
    constructor CreateSession(AOwner: TComponent; const Addr, Pass: string; ViewOnly: Boolean; Quality: Integer;
      Remember: Boolean = True; const AExpectFp: string = '');
    destructor Destroy; override;
  end;

{ phím có ký tự (gửi dạng chữ khi không kèm Ctrl / Alt / Win) }
function IsCharKey(Key: Word): Boolean;

{ số cửa sổ phiên đang kết nối (máy này đang xem / điều khiển máy khác); First = tên máy kia của phiên đầu }
function LiveRemoteForms(out First: string): Integer;

implementation

uses
  tdk_brand, tdk_i18n, tdk_proto, tdk_capture;

function IsCharKey(Key: Word): Boolean;
begin
  case Key of
    VK_SPACE, VK_0..VK_9, VK_A..VK_Z, VK_NUMPAD0..VK_NUMPAD9, VK_MULTIPLY, VK_ADD, VK_SUBTRACT, VK_DECIMAL, VK_DIVIDE,
    VK_OEM_1, VK_OEM_PLUS, VK_OEM_COMMA, VK_OEM_MINUS, VK_OEM_PERIOD, VK_OEM_2, VK_OEM_3, VK_OEM_4, VK_OEM_5, VK_OEM_6,
    VK_OEM_7, VK_OEM_8, VK_OEM_102:
      Result := True;
  else
    Result := False;
  end;
end;

{ ---------------- TRemoteCanvas ---------------- }

procedure TRemoteCanvas.Paint;
var
  f: TRemoteForm;
  r: TRect;
  ts: TTextStyle;
begin
  f := FForm;
  Canvas.Brush.Color := $00201A16;
  Canvas.FillRect(ClientRect);
  if (f.FBmp <> nil) and (f.FFrameW > 0) then
  begin
    r := f.FDrawRect;
    if (r.Right - r.Left = f.FFrameW) and (r.Bottom - r.Top = f.FFrameH) then
      Canvas.Draw(r.Left, r.Top, f.FBmp)
    else
      Canvas.StretchDraw(r, f.FBmp);
  end;
  if f.FMsg <> '' then
  begin
    ts := Canvas.TextStyle;
    ts.Alignment := taCenter;
    ts.Layout := tlCenter;
    ts.Wordbreak := True;
    ts.SingleLine := False;
    Canvas.Font.Name := UIFontBody;
    Canvas.Font.Size := FS(11);
    Canvas.Font.Color := clWhite;
    Canvas.Brush.Style := bsClear;
    r := Rect(S(40), 0, ClientWidth - S(40), ClientHeight);
    Canvas.TextRect(r, r.Left, r.Top, f.FMsg, ts);
    Canvas.Brush.Style := bsSolid;
  end;
end;

procedure TRemoteCanvas.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  nx, ny: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if FForm.FFull and (Y <= 1) and not FForm.Bar.Visible then
    FForm.Bar.Visible := True
  else if FForm.FFull and FForm.Bar.Visible and (Y > S(80)) then
    FForm.Bar.Visible := False;
  if FForm.HasControl and FForm.Norm(X, Y, nx, ny) then
    FForm.FClient.SendMove(nx, ny);
end;

function BtnNo(B: TMouseButton): Integer;
begin
  case B of
    mbLeft: Result := 1;
    mbRight: Result := 2;
    mbMiddle: Result := 3;
  else
    Result := 0;
  end;
end;

procedure TRemoteCanvas.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  nx, ny: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if CanFocus then
    SetFocus;
  if FForm.HasControl and (BtnNo(Button) > 0) and FForm.Norm(X, Y, nx, ny) then
    FForm.FClient.SendButton(BtnNo(Button), True, nx, ny);
end;

procedure TRemoteCanvas.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  nx, ny: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FForm.HasControl and (BtnNo(Button) > 0) then
  begin
    FForm.Norm(X, Y, nx, ny);
    FForm.FClient.SendButton(BtnNo(Button), False, EnsureRange(nx, 0, 65535), EnsureRange(ny, 0, 65535));
  end;
end;

function TRemoteCanvas.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  Result := True;
  if FForm.HasControl then
  begin
    if ssShift in Shift then
      FForm.FClient.SendWheel(0, -WheelDelta)
    else
      FForm.FClient.SendWheel(WheelDelta, 0);
  end;
end;

{ ---------------- TRemoteForm ---------------- }

constructor TRemoteForm.CreateSession(AOwner: TComponent; const Addr, Pass: string; ViewOnly: Boolean; Quality: Integer;
  Remember: Boolean; const AExpectFp: string);
begin
  inherited CreateNew(AOwner);
  FExpectFp := AExpectFp;
  RememberPass := Remember;
  FAddr := Addr;
  FPass := Pass;
  FViewOnly := ViewOnly;
  FQuality := Quality;
  Caption := AppName + ' – ' + Addr;
  Width := Min(S(1280), Screen.WorkAreaWidth - S(40));
  Height := Min(S(800), Screen.WorkAreaHeight - S(40));
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := $00201A16;
  KeyPreview := True;
  OnKeyDown := @FormKeyDown_;
  OnKeyUp := @FormKeyUp_;
  OnUTF8KeyPress := @FormUtf8Key;
  OnDeactivate := @FormDeactivate_;
  OnActivate := @FormActivate_;
  OnClose := @FormClose_;

  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := S(44);
  Bar.BevelOuter := bvNone;
  Bar.Color := ClrNavy;
  Bar.OnResize := @BarResize;
  LblName := TLabel.Create(Self);
  LblName.Parent := Bar;
  LblName.ShowAccelChar := False;
  LblName.Font.Name := UIFontHead;
  LblName.Font.Style := [fsBold];
  LblName.Font.Size := FS(10);
  LblName.Font.Color := clWhite;
  LblName.Caption := Addr;
  LblState := TLabel.Create(Self);
  LblState.Parent := Bar;
  LblState.ShowAccelChar := False;
  LblState.Font.Color := $00C8C8C8;
  LblState.Font.Size := FS(9);
  CScreen := TTdkCombo.Create(Self);
  CScreen.Parent := Bar;
  CScreen.Width := S(170);
  CScreen.Height := S(30);
  CScreen.OnChange := @ScreenChange;
  CScreen.Hint := _('Màn hình của máy kia');
  CScreen.ShowHint := True;
  CQuality := TTdkCombo.Create(Self);
  CQuality.Parent := Bar;
  CQuality.Width := S(130);
  CQuality.Height := S(30);
  CQuality.Items.Add(_('Nhanh'));
  CQuality.Items.Add(_('Cân bằng'));
  CQuality.Items.Add(_('Nét chữ'));
  CQuality.ItemIndex := EnsureRange(Quality, 0, 2);
  CQuality.OnChange := @QualityChange;
  CQuality.Hint := _('Chất lượng hình: Nhanh (mạng yếu) · Cân bằng · Nét chữ (mạng LAN nhanh, đọc code)');
  CQuality.ShowHint := True;
  BtnFit := TTdkButton.Create(Self);
  BtnFit.Parent := Bar;
  BtnFit.Kind := bkDark;
  BtnFit.Icon := 'maximize';
  BtnFit.Caption := _('1:1');
  BtnFit.Hint := _('Vừa cửa sổ / đúng kích thước 1:1');
  BtnFit.ShowHint := True;
  BtnFit.OnClick := @FitClick;
  BtnFit.FitWidth;
  BtnFull := TTdkButton.Create(Self);
  BtnFull.Parent := Bar;
  BtnFull.Kind := bkDark;
  BtnFull.Icon := 'expand';
  BtnFull.Caption := _('Toàn màn hình');
  BtnFull.Hint := _('Toàn màn hình (Ctrl+Alt+Enter)');
  BtnFull.ShowHint := True;
  BtnFull.OnClick := @FullClick;
  BtnFull.FitWidth;
  BtnClip := TTdkButton.Create(Self);
  BtnClip.Parent := Bar;
  BtnClip.Kind := bkDark;
  BtnClip.Icon := 'clipboard-copy';
  BtnClip.Caption := _('Gửi clipboard');
  BtnClip.Hint := _('Gửi chữ trong clipboard máy này sang máy kia');
  BtnClip.ShowHint := True;
  BtnClip.OnClick := @ClipClick;
  BtnClip.FitWidth;
  BtnClip.Visible := False;
  BtnFiles := TTdkButton.Create(Self);
  BtnFiles.Parent := Bar;
  BtnFiles.Kind := bkDark;
  BtnFiles.Icon := 'folder-open';
  BtnFiles.Caption := _('Tệp');
  BtnFiles.Hint := _('Truyền tệp: xem thư mục máy kia, lấy về, gửi đi (hoặc kéo thả tệp vào cửa sổ này)');
  BtnFiles.ShowHint := True;
  BtnFiles.OnClick := @FilesClick;
  BtnFiles.FitWidth;
  BtnFiles.Visible := False;
  BtnChat := TTdkButton.Create(Self);
  BtnChat.Parent := Bar;
  BtnChat.Kind := bkDark;
  BtnChat.Icon := 'message-circle';
  BtnChat.Caption := _('Chat');
  BtnChat.Hint := _('Nhắn tin với người dùng máy kia');
  BtnChat.ShowHint := True;
  BtnChat.OnClick := @ChatClick;
  BtnChat.FitWidth;
  BtnChat.Visible := False;
  BtnAudio := TTdkButton.Create(Self);
  BtnAudio.Parent := Bar;
  BtnAudio.Kind := bkDark;
  BtnAudio.OnClick := @AudioClick;
  BtnAudio.ShowHint := True;
  BtnAudio.Visible := False;
  AudioLook;
  BtnTalk := TTdkButton.Create(Self);
  BtnTalk.Parent := Bar;
  BtnTalk.Kind := bkDark;
  BtnTalk.OnClick := @TalkClick;
  BtnTalk.ShowHint := True;
  BtnTalk.Visible := False;
  TalkLook;
  BtnSas := TTdkButton.Create(Self);
  BtnSas.Parent := Bar;
  BtnSas.Kind := bkDark;
  BtnSas.Icon := 'keyboard';
  BtnSas.Caption := 'Ctrl+Alt+Del';   {noi18n}
  BtnSas.Hint := _('Gửi Ctrl+Alt+Del (máy kia chạy chế độ dịch vụ Windows) – mở khoá màn hình, Trình quản lý tác vụ, đổi mật khẩu');
  BtnSas.ShowHint := True;
  BtnSas.OnClick := @SasClick;
  BtnSas.FitWidth;
  BtnSas.Visible := False;
  // máy kia báo mất hình vì cửa sổ Remote Desktop thu nhỏ → bật khoá giữ hình trên máy này (nếu máy này đang mở RDP)
  BtnRdp := TTdkButton.Create(Self);
  BtnRdp.Parent := Bar;
  BtnRdp.Kind := bkWarn;
  BtnRdp.Icon := 'monitor-up';
  BtnRdp.Caption := _('Giữ hình RDP');
  BtnRdp.Hint := _('Máy này đang mở Remote Desktop tới máy kia? Bật để Windows vẫn vẽ màn hình khi cửa sổ Remote Desktop thu nhỏ (không cần quyền quản trị), rồi mở lại Remote Desktop.');
  BtnRdp.ShowHint := True;
  BtnRdp.OnClick := @RdpClick;
  BtnRdp.FitWidth;
  BtnRdp.Visible := False;
  AllowDropFiles := True;
  OnDropFiles := @DropFiles;
  BtnAgain := TTdkButton.Create(Self);
  BtnAgain.Parent := Bar;
  BtnAgain.Kind := bkPrimary;
  BtnAgain.Icon := 'refresh-cw';
  BtnAgain.Caption := _('Kết nối lại');
  BtnAgain.OnClick := @AgainClick;
  BtnAgain.FitWidth;
  BtnAgain.Visible := False;
  BtnBye := TTdkButton.Create(Self);
  BtnBye.Parent := Bar;
  BtnBye.Kind := bkWarn;
  BtnBye.Icon := 'unplug';
  BtnBye.Caption := _('Ngắt');
  BtnBye.OnClick := @ByeClick;
  BtnBye.FitWidth;

  View := TRemoteCanvas.Create(Self);
  View.FForm := Self;
  View.Parent := Self;
  View.Align := alClient;
  View.TabStop := True;
  View.DoubleBuffered := True;

  FBmp := TBitmap.Create;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 15;
  FTimer.OnTimer := @Tick;
  StartClient;
  FTimer.Enabled := True;
end;

destructor TRemoteForm.Destroy;
begin
  FTimer.Enabled := False;
  if FFiles <> nil then
  begin
    FFiles.Detach;
    FreeAndNil(FFiles);   // cửa sổ Tệp gắn với phiên cũ
  end;
  if FClient <> nil then
  begin
    FreeClientLater(FClient);   // không chờ máy đang nối (TcpConnect / relay) trên giao diện
  end;
  FBmp.Free;
  inherited Destroy;
end;

procedure TRemoteForm.StartClient;
var
  h: string;
  p: Integer;
begin
  if FFiles <> nil then
  begin
    FFiles.Detach;
    FreeAndNil(FFiles);   // cửa sổ Tệp gắn với phiên cũ
  end;
  if FClient <> nil then
  begin
    FreeClientLater(FClient);   // không chờ máy đang nối (TcpConnect / relay) trên giao diện
  end;
  SplitHostPort(FAddr, h, p);
  FClient := TRemoteClient.Create;
  FClient.Host := h;
  FClient.Port := p;
  FClient.Password := FPass;
  FClient.ExpectFp := FExpectFp;
  FClient.ViewOnly := FViewOnly;
  FClient.RememberPass := RememberPass;
  FClient.Quality := CQuality.ItemIndex;
  FClient.MaxW := Max(1280, Screen.Width);   // không gửi hình to hơn màn hình máy này
  FClient.Go;
  FLastState := csClosed;
  FSeq := 0;
  FAsked := False;
  FScreensSig := '';
  FMsg := _('Đang kết nối…');
  BtnAgain.Visible := False;
  BtnBye.Visible := True;
  View.Invalidate;
end;

function TRemoteForm.HasControl: Boolean;
begin
  Result := (FClient <> nil) and (FClient.State = csActive) and FClient.CanControl;
end;

function TRemoteForm.Norm(X, Y: Integer; out NX, NY: Integer): Boolean;
var
  w, h: Integer;
begin
  NX := 0;
  NY := 0;
  w := FDrawRect.Right - FDrawRect.Left;
  h := FDrawRect.Bottom - FDrawRect.Top;
  Result := (w > 1) and (h > 1) and (X >= FDrawRect.Left) and (X < FDrawRect.Right) and (Y >= FDrawRect.Top) and
    (Y < FDrawRect.Bottom);
  NX := Round((X - FDrawRect.Left) * 65535 / (w - 1));
  NY := Round((Y - FDrawRect.Top) * 65535 / (h - 1));
  if not Result then
  begin
    NX := EnsureRange(NX, 0, 65535);
    NY := EnsureRange(NY, 0, 65535);
  end;
end;

procedure TRemoteForm.BarResize(Sender: TObject);
var
  x, y, r: Integer;
begin
  y := (Bar.Height - S(30)) div 2;
  x := S(12);
  LblName.SetBounds(x, (Bar.Height - LblName.Height) div 2, LblName.Width, LblName.Height);
  x := x + LblName.Width + S(14);
  LblState.SetBounds(x, (Bar.Height - LblState.Height) div 2, LblState.Width, LblState.Height);
  r := Bar.ClientWidth - S(10);
  BtnBye.SetBounds(r - BtnBye.Width, (Bar.Height - BtnBye.Height) div 2, BtnBye.Width, BtnBye.Height);
  if BtnBye.Visible then
    r := BtnBye.Left - S(6);
  BtnAgain.SetBounds(r - BtnAgain.Width, (Bar.Height - BtnAgain.Height) div 2, BtnAgain.Width, BtnAgain.Height);
  if BtnAgain.Visible then
    r := BtnAgain.Left - S(6);
  BtnFull.SetBounds(r - BtnFull.Width, (Bar.Height - BtnFull.Height) div 2, BtnFull.Width, BtnFull.Height);
  r := BtnFull.Left - S(6);
  BtnFit.SetBounds(r - BtnFit.Width, (Bar.Height - BtnFit.Height) div 2, BtnFit.Width, BtnFit.Height);
  r := BtnFit.Left - S(6);
  if BtnClip.Visible then
  begin
    BtnClip.SetBounds(r - BtnClip.Width, (Bar.Height - BtnClip.Height) div 2, BtnClip.Width, BtnClip.Height);
    r := BtnClip.Left - S(6);
  end;
  if BtnFiles.Visible then
  begin
    BtnFiles.SetBounds(r - BtnFiles.Width, (Bar.Height - BtnFiles.Height) div 2, BtnFiles.Width, BtnFiles.Height);
    r := BtnFiles.Left - S(6);
  end;
  if BtnTalk.Visible then
  begin
    BtnTalk.SetBounds(r - BtnTalk.Width, (Bar.Height - BtnTalk.Height) div 2, BtnTalk.Width, BtnTalk.Height);
    r := BtnTalk.Left - S(6);
  end;
  if BtnAudio.Visible then
  begin
    BtnAudio.SetBounds(r - BtnAudio.Width, (Bar.Height - BtnAudio.Height) div 2, BtnAudio.Width, BtnAudio.Height);
    r := BtnAudio.Left - S(6);
  end;
  if BtnChat.Visible then
  begin
    BtnChat.SetBounds(r - BtnChat.Width, (Bar.Height - BtnChat.Height) div 2, BtnChat.Width, BtnChat.Height);
    r := BtnChat.Left - S(6);
  end;
  if BtnSas.Visible then
  begin
    BtnSas.SetBounds(r - BtnSas.Width, (Bar.Height - BtnSas.Height) div 2, BtnSas.Width, BtnSas.Height);
    r := BtnSas.Left - S(6);
  end;
  if BtnRdp.Visible then
  begin
    BtnRdp.SetBounds(r - BtnRdp.Width, (Bar.Height - BtnRdp.Height) div 2, BtnRdp.Width, BtnRdp.Height);
    r := BtnRdp.Left - S(6);
  end;
  CQuality.SetBounds(r - CQuality.Width, y, CQuality.Width, S(30));
  r := CQuality.Left - S(6);
  CScreen.SetBounds(r - CScreen.Width, y, CScreen.Width, S(30));
  CScreen.Visible := (CScreen.Items.Count > 1) and (CScreen.Left > LblState.Left + S(60));
end;

procedure TRemoteForm.FillScreens;
var
  m: TMonitorList;
  i: Integer;
  sig: string;
begin
  m := FClient.Screens;
  sig := '';
  for i := 0 to High(m) do
    sig := sig + IntToStr(m[i].W) + 'x' + IntToStr(m[i].H) + ';';
  if sig = FScreensSig then
    Exit;
  FScreensSig := sig;
  CScreen.OnChange := nil;
  CScreen.Items.Clear;
  for i := 0 to High(m) do
    CScreen.Items.Add(MonitorLabel(m[i], i));
  if FClient.CanAllScreens then
    CScreen.Items.Add(_('Tất cả màn hình'));
  CScreen.ItemIndex := FClient.ScreenIdx;
  CScreen.OnChange := @ScreenChange;
  BarResize(nil);
end;

procedure TRemoteForm.UpdateBar;
var
  st: TClientState;
  t: string;
begin
  st := FClient.State;
  case st of
    csConnecting: t := _('Đang kết nối…');
    csVerify: t := _('Chờ xác minh máy kia…');
    csAuth: t := _('Đang kiểm tra mật khẩu…');
    csWaiting: t := _('Chờ người dùng máy kia chấp nhận…');
    csActive:
      begin
        if FClient.ViaP2P then
          t := _('Đã kết nối') + ' · ' + _('trực tiếp qua Internet (P2P)')
        else if FClient.ViaRelay then
          t := _('Đã kết nối') + ' · ' + _('qua máy chủ chuyển tiếp')
        else
          t := _('Đã kết nối') + ' · ' + _('trực tiếp (LAN)');
        if FClient.RttMs >= 0 then
          t := t + ' · ' + IntToStr(FClient.RttMs) + ' ms';
        t := t + ' · ' + Format('%.1f Mbps', [FClient.Kbps / 1000]) + ' · ' + IntToStr(FClient.FpsNow) + ' fps';   {noi18n}
        if not FClient.CanControl then
          t := t + ' · ' + _('chỉ xem');
      end;
  else
    t := _('Đã ngắt');
  end;
  if LblState.Caption <> t then
  begin
    LblState.Caption := t;
    BarResize(nil);
  end;
end;

procedure TRemoteForm.Tick(Sender: TObject);
var
  st: TClientState;
  w, h, vw, vh, dw, dh: Integer;
  raw: TRawImage;
  he, clip: string;
  sc: Double;
begin
  if FClient = nil then
    Exit;
  st := FClient.State;
  if st <> FLastState then
  begin
    FLastState := st;
    case st of
      csVerify:
        if not FAsked then
        begin
          FAsked := True;
          FTimer.Enabled := False;
          try
            FClient.AnswerTrust(MessageDlg(AppName,
              Format(_('Lần đầu kết nối tới máy %s.'), [FClient.HostName]) + LineEnding + LineEnding +
              _('ID máy:') + '  ' + FormatId(FClient.HostId) + LineEnding +
              _('Mã xác minh:') + '  ' + FClient.HostFp + LineEnding + LineEnding +
              _('So với ID / mã xác minh hiện trên máy kia (tDesKit › tRemote). Khớp thì bấm Có – lần sau không hỏi lại.') + ' ' +
              _('Không khớp: bấm Không, có thể có người giả mạo máy kia.') + ' ' +
              _('Lời mời tDesKit có sẵn mã xác minh – bấm Dán lời mời thì app tự kiểm, không phải so tay.'),
              mtConfirmation, [mbYes, mbNo], 0) = mrYes);
          finally
            FTimer.Enabled := True;
          end;
        end;
      csActive:
        begin
          FMsg := '';
          if FClient.HostName <> '' then
          begin
            LblName.Caption := FClient.HostName;
            Caption := AppName + ' – ' + FClient.HostName + ' (' + FAddr + ')';
          end;
          if CanFocus and View.CanFocus then
            View.SetFocus;
        end;
      csWaiting:
        FMsg := _('Chờ người dùng máy kia bấm Chấp nhận…');
      csClosed:
        begin
          FMsg := FClient.ErrText;
          if FMsg = '' then
            FMsg := _('Đã ngắt kết nối.');
          BtnAgain.Visible := not FClient.UserStopped;
          BtnBye.Visible := False;
          if FFull then
            SetFull(False);
          View.Invalidate;
        end;
    end;
    UpdateBar;
    BarResize(nil);
    View.Invalidate;
  end;
  if st = csActive then
  begin
    FillScreens;
    if FClient.PermsChanged then
    begin
      BtnClip.Visible := FClient.CanClip;
      BtnFiles.Visible := FClient.HasCap('file') and FClient.CanControl;
      BtnChat.Visible := FClient.HasCap('chat');   {noi18n}
      BtnAudio.Visible := FClient.CanAudio;
      AudioLook;
      BtnTalk.Visible := FClient.CanTalk;
      TalkLook;
      BtnSas.Visible := FClient.HasCap('sas') and FClient.CanControl;
      BarResize(nil);
    end;
    he := FClient.HostErr;
    if he <> '' then
    begin
      if Copy(he, 1, 6) = '[rdp] ' then   {noi18n}
      begin
        Delete(he, 1, 6);
        {$IFDEF WINDOWS}
        if not BtnRdp.Visible and not RdpKeepRenderOn then
        begin
          BtnRdp.Visible := True;
          BarResize(nil);
        end;
        {$ENDIF}
      end;
      FMsg := he;
      View.Invalidate;
    end;
    if FClient.PopClip(clip) then
    begin
      FLastClip := clip;
      Clipboard.AsText := clip;
    end;
    if FClient.PopTalkMsg(clip) then
    begin
      if clip = 'declined' then   {noi18n}
        FMsg := _('Người dùng máy kia không nhận đàm thoại (hoặc máy kia không có ai để nghe máy).')
      else if clip = 'off' then   {noi18n}
        FMsg := _('Đã kết thúc đàm thoại.')
      else
        FMsg := '';
      TalkLook;
      BarResize(nil);
      View.Invalidate;
    end;
    if (BtnTalk.Tag <> FClient.TalkState) then
    begin
      TalkLook;
      BarResize(nil);
    end;
    while FClient.PopChat(clip) do
    begin
      EnsureChat;
      FChat.AddMsg('', clip, False, Now);
      FChat.ShowQuiet;
    end;
    if FClient.Grab(FBuf, FSeq, w, h) and (w > 0) and (h > 0) and (Length(FBuf) >= w * h * 4) then
    begin
      raw.Init;
      raw.Description.Init_BPP32_B8G8R8_BIO_TTB(w, h);
      raw.Data := @FBuf[0];
      raw.DataSize := w * h * 4;
      FBmp.LoadFromRawImage(raw, False);
      FFrameW := w;
      FFrameH := h;
      if (FMsg <> '') and (FMsg <> FClient.ErrText) then
        FMsg := '';
      // vùng vẽ: vừa cửa sổ (giữ tỉ lệ) hoặc 1:1 giữa khung
      vw := View.ClientWidth;
      vh := View.ClientHeight;
      if FOneToOne then
      begin
        dw := w;
        dh := h;
      end
      else
      begin
        sc := Min(vw / w, vh / h);
        dw := Max(1, Round(w * sc));
        dh := Max(1, Round(h * sc));
      end;
      FDrawRect := Rect((vw - dw) div 2, (vh - dh) div 2, (vw - dw) div 2 + dw, (vh - dh) div 2 + dh);
      View.Invalidate;
    end;
    if GetTickCount64 mod 500 < 20 then
      UpdateBar;
  end;
end;

procedure TRemoteForm.ScreenChange(Sender: TObject);
begin
  if (FClient <> nil) and (CScreen.ItemIndex >= 0) then
  begin
    FClient.SendReleaseAll;
    FClient.SetScreen(CScreen.ItemIndex);
  end;
end;

procedure TRemoteForm.QualityChange(Sender: TObject);
begin
  if FClient <> nil then
    FClient.SetQuality(CQuality.ItemIndex);
end;

procedure TRemoteForm.FitClick(Sender: TObject);
begin
  FOneToOne := not FOneToOne;
  if FOneToOne then
    BtnFit.Caption := _('Vừa cửa sổ')
  else
    BtnFit.Caption := _('1:1');
  BtnFit.FitWidth;
  BarResize(nil);
  FSeq := FSeq - 1;   // vẽ lại với khung hiện có ở lần đếm giờ tới
end;

procedure TRemoteForm.SetFull(On: Boolean);
begin
  if On = FFull then
    Exit;
  FFull := On;
  if On then
  begin
    FPrevBounds := BoundsRect;
    FPrevState := WindowState;
    BorderStyle := bsNone;
    WindowState := wsFullScreen;
    Bar.Visible := False;
  end
  else
  begin
    WindowState := wsNormal;
    BorderStyle := bsSizeable;
    BoundsRect := FPrevBounds;
    if FPrevState = wsMaximized then
      WindowState := wsMaximized;
    Bar.Visible := True;
  end;
end;

procedure TRemoteForm.FullClick(Sender: TObject);
begin
  SetFull(not FFull);
end;

procedure TRemoteForm.FilesClick(Sender: TObject);
begin
  if FClient = nil then
    Exit;
  if FFiles = nil then
    FFiles := TFilesForm.CreateFor(Self, FClient, Caption);
  FFiles.Show;
  FFiles.BringToFront;
end;

{ nút Âm thanh: biểu tượng loa / loa gạch theo trạng thái }
procedure TRemoteForm.AudioLook;
begin
  if (FClient = nil) or FClient.AudioOn then
  begin
    BtnAudio.Icon := 'volume-2';
    BtnAudio.Caption := _('Âm thanh');
    BtnAudio.Hint := _('Đang nghe tiếng máy kia – bấm để tắt (máy kia thôi gửi, đỡ tốn mạng)');
  end
  else
  begin
    BtnAudio.Icon := 'volume-x';
    BtnAudio.Caption := _('Tắt tiếng');
    BtnAudio.Hint := _('Đã tắt tiếng máy kia – bấm để nghe lại');
  end;
  BtnAudio.FitWidth;
end;

{ nút Đàm thoại: 0 Đàm thoại · 1 Đang gọi… (bấm = huỷ) · 2 Kết thúc }
procedure TRemoteForm.TalkLook;
var
  st: Integer;
begin
  if FClient = nil then st := 0 else st := FClient.TalkState;
  BtnTalk.Tag := st;
  case st of
    1: begin BtnTalk.Icon := 'phone-call'; BtnTalk.Caption := _('Đang gọi…'); BtnTalk.Kind := bkWarn;
         BtnTalk.Hint := _('Chờ người dùng máy kia nghe máy – bấm để huỷ'); end;
    2: begin BtnTalk.Icon := 'phone-off'; BtnTalk.Caption := _('Kết thúc'); BtnTalk.Kind := bkErr;
         BtnTalk.Hint := _('Đang đàm thoại – micro máy này đang bật; bấm để kết thúc'); end;
  else
    begin BtnTalk.Icon := 'phone'; BtnTalk.Caption := _('Đàm thoại'); BtnTalk.Kind := bkDark;
      BtnTalk.Hint := _('Nói chuyện với người dùng máy kia (họ phải bấm Nghe máy; nên dùng tai nghe để không vọng tiếng)'); end;
  end;
  BtnTalk.FitWidth;
end;

procedure TRemoteForm.TalkClick(Sender: TObject);
begin
  if FClient = nil then
    Exit;
  FClient.SetTalk(FClient.TalkState = 0);
  TalkLook;
  BarResize(nil);
end;

procedure TRemoteForm.AudioClick(Sender: TObject);
begin
  if FClient = nil then
    Exit;
  FClient.SetAudioOn(not FClient.AudioOn);
  AudioLook;
  BarResize(nil);
end;

procedure TRemoteForm.EnsureChat;
begin
  if FChat = nil then
    FChat := TChatForm.CreateChat(Self, Caption, @ChatSend);
end;

function TRemoteForm.ChatSend(Sender: TObject; const S: string): Boolean;
begin
  Result := (FClient <> nil) and FClient.SendChat(S);
  if Result then
    FChat.AddMsg('', S, True, Now);
end;

procedure TRemoteForm.ChatClick(Sender: TObject);
begin
  EnsureChat;
  FChat.Show;
  FChat.BringToFront;
end;

procedure TRemoteForm.RdpClick(Sender: TObject);
begin
  if SetRdpKeepRender(True) then
  begin
    BtnRdp.Visible := False;
    BarResize(nil);
    MessageDlg(AppName, _('Đã bật giữ hình Remote Desktop trên máy này. Đóng cửa sổ Remote Desktop (mstsc) rồi mở lại để áp dụng – sau đó thu nhỏ cửa sổ đó vẫn có hình.') +
      LineEnding + LineEnding +
      _('Nếu cửa sổ Remote Desktop được mở từ máy khác, bấm nút này trên máy đó (cần tDesKit), hoặc cài Chế độ dịch vụ Windows trên máy được điều khiển.'),
      mtInformation, [mbOK], 0);
  end
  else
    MessageDlg(AppName, _('Không ghi được cài đặt Remote Desktop trên máy này.'), mtError, [mbOK], 0);
end;

procedure TRemoteForm.SasClick(Sender: TObject);
begin
  if FClient <> nil then
    FClient.SendSAS;
end;

procedure TRemoteForm.DropFiles(Sender: TObject; const FileNames: array of string);
var
  L: TStringList;
  i: Integer;
begin
  if (FClient = nil) or not FClient.HasCap('file') or not FClient.CanControl then
    Exit;
  L := TStringList.Create;
  try
    for i := 0 to High(FileNames) do
      if FileExists(FileNames[i]) then
        L.Add(FileNames[i]);
    if L.Count = 0 then
      Exit;
    FClient.SendFiles(L);
    FilesClick(nil);   // hiện tiến độ
  finally
    L.Free;
  end;
end;

procedure TRemoteForm.ClipClick(Sender: TObject);
var
  t: string;
begin
  t := Clipboard.AsText;
  if (FClient <> nil) and (t <> '') then
  begin
    FClient.SendClip(t);
    FLastClip := t;
  end;
end;

procedure TRemoteForm.ByeClick(Sender: TObject);
begin
  Close;
end;

procedure TRemoteForm.AgainClick(Sender: TObject);
begin
  StartClient;
  BarResize(nil);
end;

procedure TRemoteForm.FormKeyDown_(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  // phím của tDesKit (không gửi sang máy kia)
  if (Key = VK_RETURN) and (ssCtrl in Shift) and (ssAlt in Shift) then
  begin
    SetFull(not FFull);
    Key := 0;
    Exit;
  end;
  if not HasControl then
    Exit;
  if ActiveControl <> View then
    if (ActiveControl is TTdkCombo) then
      Exit;
  if IsCharKey(Key) and ([ssCtrl, ssAlt, ssMeta] * Shift = []) then
    Exit;   // chữ đến qua UTF8KeyPress (đã qua bộ gõ máy này)
  if Key <= 255 then
  begin
    FClient.SendKey(Key, True);
    FSentDown[Key] := True;
  end;
  Key := 0;   // không để LCL dùng Tab / mũi tên / Alt cho cửa sổ này
end;

procedure TRemoteForm.FormKeyUp_(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key <= 255) and FSentDown[Key] then
  begin
    FSentDown[Key] := False;
    if FClient <> nil then
      FClient.SendKey(Key, False);
    Key := 0;
  end;
end;

procedure TRemoteForm.FormUtf8Key(Sender: TObject; var UTF8Key: TUTF8Char);
begin
  if not HasControl then
    Exit;
  if (ActiveControl is TTdkCombo) then
    Exit;
  if (UTF8Key <> '') and (Ord(UTF8Key[1]) >= 32) and (Ord(UTF8Key[1]) <> 127) then
    FClient.SendText(UTF8Key);
  UTF8Key := '';
end;

procedure TRemoteForm.FormDeactivate_(Sender: TObject);
begin
  FillChar(FSentDown, SizeOf(FSentDown), 0);
  if FClient <> nil then
    FClient.SendReleaseAll;
end;

procedure TRemoteForm.FormActivate_(Sender: TObject);
var
  t: string;
begin
  // về lại cửa sổ phiên: clipboard máy này đổi → gửi sang (khi máy kia cho phép)
  if (FClient <> nil) and FClient.CanClip then
  begin
    t := Clipboard.AsText;
    if (t <> '') and (t <> FLastClip) then
    begin
      FClient.SendClip(t);
      FLastClip := t;
    end;
  end;
end;

procedure TRemoteForm.FormClose_(Sender: TObject; var CloseAction: TCloseAction);
begin
  FTimer.Enabled := False;
  if FClient <> nil then
    FClient.Disconnect;
  CloseAction := caFree;
end;


function LiveRemoteForms(out First: string): Integer;
var
  i: Integer;
  f: TRemoteForm;
begin
  Result := 0;
  First := '';
  for i := 0 to Screen.FormCount - 1 do
    if Screen.Forms[i] is TRemoteForm then
    begin
      f := TRemoteForm(Screen.Forms[i]);
      if (f.FClient <> nil) and (f.FClient.State = csActive) then
      begin
        Inc(Result);
        if First = '' then
          First := f.FAddr;
      end;
    end;
end;

end.

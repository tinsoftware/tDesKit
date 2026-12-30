{ tDesKit – tRemote (Remote Desktop, spec mục 5 · Phase 1 – LAN trực tiếp).
  Trái – Cho phép điều khiển máy này: bật / tắt nhận kết nối, địa chỉ, mã nhận diện, mật khẩu một lần (đổi / sao chép),
    quyền mặc định (điều khiển, clipboard), truy cập không người trực bằng mật khẩu cố định, các phiên đang kết nối (ngắt / đổi quyền),
    nhật ký. Có người xin vào → hộp thoại Chấp nhận / Từ chối (tự từ chối sau 60 giây). Đang bị điều khiển → dải báo luôn nổi
    trên cùng màn hình (TSessionBadge) có nút Ngắt – người dùng máy này luôn thấy và dừng được.
  Phải – Điều khiển máy khác: địa chỉ, mật khẩu, chỉ xem, chất lượng → cửa sổ phiên (tdk_rdform); máy tDesKit tìm thấy trong mạng
    nội bộ và máy đã tin (bấm đúp để điền).
  Máy chủ (tdk_host) chạy trong luồng nền; giao diện hỏi trạng thái theo bộ đếm giờ. }
unit tdk_remote;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Clipbrd,
  tdk_ui, tdk_field, tdk_combo, tdk_modes, tdk_view, tdk_host, tdk_client, tdk_chat;

type
  { dải báo nổi trên cùng màn hình khi máy này đang bị điều khiển }
  TSessionBadge = class(TForm)
  private
    Lbl: TLabel;
    Btn: TTdkButton;
    FOnStop: TNotifyEvent;
    procedure StopClick(Sender: TObject);
  public
    constructor CreateBadge(AOwner: TComponent);
    procedure SetText(const T: string);
    { chữ nút theo ngôn ngữ hiện tại – dải báo giữ nguyên (luôn nổi) khi dựng lại giao diện }
    procedure Relabel;
    property OnStop: TNotifyEvent read FOnStop write FOnStop;
  end;

{ máy chủ nhận kết nối dùng chung cả app (tRemote điều khiển + tShare trình chiếu – một cổng 47590) }
function AppHost: THostServer;

type
  TRemoteView = class(TModeView)
  private
    PL: TScrollBox;   // cột trái cuộn được – màn hình thấp (1366×768, cỡ chữ lớn) không mất phần dưới
    PR: TPanel;
    FServer: THostServer;
    FOpts: THostOpts;
    FPass: string;
    XListen, XControl, XClip, XUnattended, XRelay, XHwEnc, XAudio: TCheckBox;
    LRelay: TLabel;
    LAddr, LId, LFp, LName, LPass, LState, LNote, LSess, LFixed, LSvc: TLabel;
    BtnName, BtnFw, BtnPaste, BtnWake: TTdkButton;
    FFinder: TThread;
    FFindTick: QWord;
    FFindManual: Boolean;
    FMyId: string;
    FMyFp: string;
    FPasteFp, FPasteTarget: string;   // mã xác minh trong lời mời vừa dán (chỉ dùng khi ô địa chỉ vẫn là địa chỉ đã dán)
    FFwOk: Integer;   // -1 chưa kiểm · 0 thiếu luật tường lửa · 1 có (Windows)
    BtnNewPass, BtnCopy, BtnFixed, BtnKick, BtnPerm, BtnSvc, BtnChat, BtnHist: TTdkButton;
    FSvc: Integer;          // trạng thái dịch vụ Windows (SvcState), -2 = chưa đọc
    FSvcTick: QWord;
    LstSess: TListBox;
    MemoLog: TMemo;
    EAddr, EPass: TEdit;
    XViewOnly, XRemember: TCheckBox;
    CQuality: TTdkCombo;
    BtnConnect, BtnFind: TTdkButton;
    LstHosts: TListBox;
    FHosts: TFoundHosts;
    FHostAddrs: TStringList;
    FHostKeys: TStringList;   // mã xác minh từng dòng danh sách (Wake-on-LAN)
    FTick: TTimer;
    FAsking: Boolean;
    FBadge: TSessionBadge;
    FLastClip: string;
    FSessIds: array of Integer;
    FChatN: Integer;               // số tin chat đã đọc từ máy chủ
    FChats: TList;                 // TChatForm, Tag = mã phiên
    FTalks: TList;                 // TTalkForm đang hiện
    FFound: TFoundHosts;
    FInputWhy: string;
    FPrevAct: Integer;
    function Lbl(P: TWinControl; const T: string; X, Y, W: Integer; Clr: TColor): TLabel;
    function Btn(P: TWinControl; const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
    procedure WorkResize(Sender: TObject);
    procedure ListenChange(Sender: TObject);
    procedure OptsChange(Sender: TObject);
    procedure UnattendedChange(Sender: TObject);
    procedure NewPassClick(Sender: TObject);
    procedure NameClick(Sender: TObject);
    procedure FwClick(Sender: TObject);
    procedure PasteClick(Sender: TObject);
    procedure WakeClick(Sender: TObject);
    procedure WallClick(Sender: TObject);
    procedure BatchClick(Sender: TObject);
    procedure SyncClick(Sender: TObject);
    procedure StartFind(Manual: Boolean);
    procedure FindPoll;
    function InviteText: string;
    procedure CheckMoved;
    procedure CopyClick(Sender: TObject);
    procedure FixedClick(Sender: TObject);
    procedure KickClick(Sender: TObject);
    procedure TalkPoll;
    function ChatFor(SessId: Integer; const Peer: string; DoCreate: Boolean): TChatForm;
    function ChatSend(Sender: TObject; const S: string): Boolean;
    procedure ChatClick(Sender: TObject);
    procedure HistClick(Sender: TObject);
    procedure ChatPoll;
    procedure PermClick(Sender: TObject);
    procedure ConnectClick(Sender: TObject);
    procedure ConnectGo(Sender: TObject);
    procedure FindClick(Sender: TObject);
    procedure HostPick(Sender: TObject);
    procedure WorkFind;
    procedure FindDone(Ok: Boolean; const Err: string);
    procedure AddrKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure AddrChange(Sender: TObject);
    procedure SvcClick(Sender: TObject);
    procedure SvcRefresh;
    procedure SvcSync;
    procedure Poll(Sender: TObject);
    procedure AskAccept(AId: Integer);
    procedure ShowInfo;
    procedure FillHosts;
    procedure BadgeStop(Sender: TObject);
    procedure StartListen;
    procedure StopListen;
  public
    function Activity(out Live: Boolean): string; override;
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    destructor Destroy; override;
    function CanLeave: Boolean; override;
    { "tDesKit --connect <địa chỉ>" (tKit Link / extension trình duyệt): chỉ điền sẵn địa chỉ – KHÔNG tự kết nối, người dùng bấm Kết nối }
    procedure PrefillTarget(const Addr: string);
  end;

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi,{$ENDIF}
  StrUtils, tdk_brand, tdk_i18n, tdk_sys, tdk_tools, tdk_proto, tdk_capture, tdk_input, tdk_rdform, tdk_float, tdk_winsvc, tdk_histform, tdk_wol, tdk_wall, tdk_batchform, tdk_syncform,
  tdk_services;

const
  PARK_REMOTE = 'tremote';  {noi18n}

type
  { phần của tRemote chỉ có trong bộ nhớ – giữ qua lần dựng lại giao diện (đổi ngôn ngữ / cỡ chữ). Máy chủ (AppHost: phiên,
    dịch vụ, relay, âm thanh, đàm thoại, tệp) là toàn cục nên không nằm ở đây. Không được nhận lại → đóng cửa sổ, chờ luồng tìm máy }
  TRemotePark = class
    Pass, LastClip, PasteFp, PasteTarget, Log, MyId: string;
    ChatN, PrevAct, Svc, FwOk: Integer;
    SvcTick, FindTick: QWord;
    FindManual: Boolean;
    Found: TFoundHosts;
    Badge: TSessionBadge;          // dải báo đang bị điều khiển – vẫn nổi, không chớp
    Chats, Talks: TList;           // cửa sổ chat / đàm thoại (micro đang bật) của các phiên
    Finder: TThread;
    destructor Destroy; override;
  end;

destructor TRemotePark.Destroy;
var
  i: Integer;
begin
  if Finder <> nil then
  begin
    Finder.WaitFor;
    FreeAndNil(Finder);
  end;
  if Chats <> nil then
    for i := 0 to Chats.Count - 1 do
      TObject(Chats[i]).Free;
  if Talks <> nil then
    for i := 0 to Talks.Count - 1 do
      TObject(Talks[i]).Free;
  FreeAndNil(Chats);
  FreeAndNil(Talks);
  FreeAndNil(Badge);
  inherited Destroy;
end;

{$IFDEF WINDOWS}
function FirewallRuleOk: Boolean; forward;
function AddFirewallRule(Port: Integer): Boolean; forward;
{$ENDIF}

function Sec(AOwner: TComponent; P: TWinControl; const T: string; Y: Integer): TLabel;
begin
  Result := TLabel.Create(AOwner);
  Result.Parent := P;
  Result.ShowAccelChar := False;
  Result.Caption := T;
  Result.Font.Name := UIFontHead;
  Result.Font.Style := [fsBold];
  Result.Font.Size := FS(12);
  Result.Font.Color := ClrPrimary;
  Result.SetBounds(S(20), Y, S(460), S(26));
end;

{ ---------------- TSessionBadge ---------------- }

constructor TSessionBadge.CreateBadge(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  BorderStyle := bsNone;
  FormStyle := fsStayOnTop;
  ShowInTaskBar := stNever;
  Color := ClrNavy;
  Width := S(560);
  Height := S(40);
  Left := (Screen.Width - Width) div 2;
  Top := 0;
  Lbl := TLabel.Create(Self);
  Lbl.Parent := Self;
  Lbl.ShowAccelChar := False;
  Lbl.Font.Color := clWhite;
  Lbl.Font.Name := UIFontBody;
  Lbl.Font.Size := FS(9);
  Lbl.AutoSize := False;
  Lbl.Layout := tlCenter;
  Btn := TTdkButton.Create(Self);
  Btn.Parent := Self;
  Btn.Kind := bkWarn;
  Btn.Icon := 'unplug';
  Btn.Caption := _('Ngắt');
  Btn.FitWidth;
  Btn.OnClick := @StopClick;
  Btn.SetBounds(Width - Btn.Width - S(6), (Height - Btn.Height) div 2, Btn.Width, Btn.Height);
  Lbl.SetBounds(S(14), 0, Btn.Left - S(20), Height);
end;

procedure TSessionBadge.Relabel;
begin
  Btn.Caption := _('Ngắt');
  Btn.FitWidth;
  Btn.SetBounds(Width - Btn.Width - S(6), (Height - Btn.Height) div 2, Btn.Width, Btn.Height);
  Lbl.SetBounds(S(14), 0, Btn.Left - S(20), Height);
end;

procedure TSessionBadge.SetText(const T: string);
begin
  if Lbl.Caption <> T then
    Lbl.Caption := T;
end;

procedure TSessionBadge.StopClick(Sender: TObject);
begin
  if Assigned(FOnStop) then
    FOnStop(Self);
end;

{ ---------------- hộp thoại chấp nhận ---------------- }

type
  TAcceptForm = class(TForm)
  private
    XCtl, XClp: TCheckBox;
    LblCount: TLabel;
    FLeft: Integer;
    FTimer: TTimer;
    FServer: THostServer;   // hỏi phiên còn chờ không – người xin vào huỷ / mất kết nối thì đóng hộp ngay
    FSessId: Integer;
    procedure TickDown(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure NoClick(Sender: TObject);
  public
    constructor CreateAsk(AOwner: TComponent; const Who, Addr: string; ViewOnly, Ctl, Clp: Boolean);
  end;

constructor TAcceptForm.CreateAsk(AOwner: TComponent; const Who, Addr: string; ViewOnly, Ctl, Clp: Boolean);
var
  l: TLabel;
  b: TTdkButton;
  y: Integer;
begin
  inherited CreateNew(AOwner);
  Caption := AppName + ' – ' + _('Yêu cầu điều khiển máy này');
  BorderStyle := bsDialog;
  FormStyle := fsStayOnTop;
  Position := poScreenCenter;
  Width := S(520);
  Height := S(300);
  Color := clWhite;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.ShowAccelChar := False;
  l.Font.Name := UIFontHead;
  l.Font.Style := [fsBold];
  l.Font.Size := FS(12);
  l.Font.Color := ClrInk;
  l.Caption := Format(_('%s muốn %s máy này'), [IfThen(Who <> '', Who, Addr),
    IfThen(ViewOnly, _('xem màn hình'), _('xem và điều khiển'))]);
  l.SetBounds(S(20), S(18), S(480), S(26));
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.ShowAccelChar := False;
  l.Font.Color := ClrText;
  l.WordWrap := True;
  l.AutoSize := False;
  l.Caption := _('Địa chỉ:') + ' ' + Addr + LineEnding +
    _('Người này đã nhập đúng mật khẩu một lần của máy này. Chỉ chấp nhận khi bạn biết họ là ai.');
  l.SetBounds(S(20), S(52), S(480), S(56));
  y := S(116);
  XCtl := TCheckBox.Create(Self);
  XCtl.Parent := Self;
  XCtl.Caption := _('Cho phép điều khiển chuột và bàn phím');
  XCtl.Checked := Ctl and not ViewOnly;
  XCtl.Enabled := not ViewOnly;
  XCtl.SetBounds(S(20), y, S(460), S(24));
  XClp := TCheckBox.Create(Self);
  XClp.Parent := Self;
  XClp.Caption := _('Cho phép đồng bộ clipboard (chữ)');
  XClp.Checked := Clp;
  XClp.SetBounds(S(20), y + S(30), S(460), S(24));
  LblCount := TLabel.Create(Self);
  LblCount.Parent := Self;
  LblCount.ShowAccelChar := False;
  LblCount.Font.Color := ClrMuted;
  LblCount.SetBounds(S(20), S(236), S(220), S(22));
  b := TTdkButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkLight;
  b.Icon := 'x';
  b.Caption := _('Từ chối');
  b.FitWidth;
  b.OnClick := @NoClick;
  b.SetBounds(Width - b.Width - S(20), S(228), b.Width, b.Height);
  y := b.Left;
  b := TTdkButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkPrimary;
  b.Icon := 'check';
  b.Caption := _('Chấp nhận');
  b.FitWidth;
  b.OnClick := @OkClick;
  b.SetBounds(y - b.Width - S(10), S(228), b.Width, b.Height);
  FLeft := 55;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 1000;
  FTimer.OnTimer := @TickDown;
  TickDown(nil);
end;

procedure TAcceptForm.TickDown(Sender: TObject);
var
  a: TSessionInfos;
  i: Integer;
  alive: Boolean;
begin
  if (Sender <> nil) and (FServer <> nil) then
  begin
    alive := False;
    a := FServer.Sessions;
    for i := 0 to High(a) do
      if (a[i].Id = FSessId) and (a[i].State = ssWaiting) then
        alive := True;
    if not alive then
    begin
      ModalResult := mrCancel;
      Exit;
    end;
  end;
  Dec(FLeft);
  LblCount.Caption := Format(_('Tự từ chối sau %d giây'), [Max(0, FLeft)]);
  if FLeft <= 0 then
    ModalResult := mrNo;
end;

procedure TAcceptForm.OkClick(Sender: TObject);
begin
  ModalResult := mrYes;
end;

procedure TAcceptForm.NoClick(Sender: TObject);
begin
  ModalResult := mrNo;
end;

{ ---------------- TRemoteView ---------------- }

function TRemoteView.Lbl(P: TWinControl; const T: string; X, Y, W: Integer; Clr: TColor): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := P;
  Result.ShowAccelChar := False;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := T;
  Result.Font.Color := Clr;
  Result.SetBounds(X, Y, W, S(20));
end;

function TRemoteView.Btn(P: TWinControl; const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := P;
  Result.Kind := K;
  Result.Icon := AIcon;
  Result.Caption := Cap;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

constructor TRemoteView.Create(AOwner: TComponent; AMode: TMode);
var
  y, x, i: Integer;
  l: TLabel;
  pk: TRemotePark;
begin
  inherited Create(AOwner, AMode);
  FHostAddrs := TStringList.Create;
  FHostKeys := TStringList.Create;
  FServer := AppHost;
  FOpts := LoadHostOpts;
  pk := TRemotePark(SvcTake(PARK_REMOTE));   // dựng lại giao diện (đổi ngôn ngữ / cỡ chữ): nhận lại phần đã cất
  if pk <> nil then
    FPass := pk.Pass   // giữ mật khẩu một lần – lời mời đã gửi vẫn dùng được
  else
  begin
    FPass := NewSessionPassword;
    CheckMoved;
  end;
  InputSupported(FInputWhy);
  AddBtn(_('Kết nối'), 'plug', bkPrimary, @ConnectClick);
  AddBtn(_('Tìm máy trong mạng'), 'scan-search', bkLight, @FindClick);
  AddBtn(_('Đồng bộ thư mục'), 'folder-sync', bkLight, @SyncClick).Hint :=
    _('Đồng bộ một chiều thư mục máy này tới các máy đã tin (chỉ gửi tệp mới / đã đổi, không xoá bên kia)');
  AddBtn(_('Gửi tệp tới nhiều máy'), 'send', bkLight, @BatchClick).Hint :=
    _('Gửi cùng tệp / thư mục tới nhiều máy đã tin có lưu mật khẩu cố định');
  AddBtn(_('Bảng nhiều máy'), 'layout-grid', bkLight, @WallClick).Hint :=
    _('Xem cùng lúc các máy đã tin có lưu mật khẩu cố định (chỉ xem, hình nhỏ) – bấm đúp một máy để điều khiển');

  PL := TScrollBox.Create(Self);
  PL.Parent := Work;
  PL.Align := alLeft;
  PL.BorderStyle := bsNone;
  PL.Color := clWhite;
  PL.HorzScrollBar.Visible := False;
  PL.VertScrollBar.Tracking := True;
  PL.VertScrollBar.Increment := S(24);
  PL.BorderSpacing.Around := S(12);
  PL.Width := S(560);
  PR := TPanel.Create(Self);
  PR.Parent := Work;
  PR.Align := alClient;
  PR.BevelOuter := bvNone;
  PR.Color := clWhite;
  PR.BorderSpacing.Around := S(12);
  Work.OnResize := @WorkResize;

  // ── trái: cho phép điều khiển máy này
  Sec(Self, PL, _('Cho phép điều khiển máy này'), S(16));
  y := S(50);
  XListen := TCheckBox.Create(Self);
  XListen.Parent := PL;
  XListen.Caption := _('Nhận kết nối từ máy khác trong mạng nội bộ');
  XListen.SetBounds(S(20), y, S(520), S(24));
  y := y + S(32);
  l := Lbl(PL, _('Địa chỉ'), S(20), y, S(130), ClrMuted);
  LAddr := Lbl(PL, '', S(150), y, S(380), ClrInk);
  y := y + S(26);
  l := Lbl(PL, _('ID máy'), S(20), y + S(4), S(130), ClrMuted);
  LId := Lbl(PL, '', S(150), y, S(150), ClrInk);
  LId.Font.Name := UIFontHead;
  LId.Font.Size := FS(14);
  LId.Font.Style := [fsBold];
  LId.Height := S(30);
  LFp := Lbl(PL, '', S(300), y + S(6), S(250), ClrMuted);
  LFp.WordWrap := False;
  LFp.Font.Size := FS(8);
  LFp.Hint := _('Mã xác minh đầy đủ (80 bit) – dùng khi cần kiểm kỹ máy này không bị giả mạo');
  LFp.ShowHint := True;
  y := y + S(34);
  l := Lbl(PL, _('Tên · alias'), S(20), y + S(4), S(130), ClrMuted);
  LName := Lbl(PL, '', S(150), y + S(4), S(300), ClrMy);   // tên / alias người dùng tự đặt – dữ liệu cá nhân (xanh lá)
  LName.WordWrap := False;
  BtnName := Btn(PL, _('Đổi tên / alias…'), 'pencil', bkLight, @NameClick);
  BtnName.IconOnly := True;
  BtnName.Hint := _('Đổi tên / alias…');
  BtnName.ShowHint := True;
  BtnName.FitWidth;
  BtnName.SetBounds(S(460), y - S(2), BtnName.Width, BtnName.Height);
  y := y + S(38);
  l := Lbl(PL, _('Mật khẩu một lần'), S(20), y + S(4), S(130), ClrMuted);
  LPass := Lbl(PL, '', S(150), y, S(130), ClrInk);
  LPass.Font.Name := UIFontHead;
  LPass.Font.Size := FS(14);
  LPass.Font.Style := [fsBold];
  LPass.Height := S(30);
  BtnNewPass := Btn(PL, _('Đổi'), 'refresh-cw', bkLight, @NewPassClick);
  BtnNewPass.SetBounds(S(286), y, BtnNewPass.Width, BtnNewPass.Height);
  BtnCopy := Btn(PL, _('Sao chép lời mời'), 'copy', bkLight, @CopyClick);
  BtnCopy.Hint := _('Sao chép tin nhắn mời gồm tên máy, ID, mật khẩu, địa chỉ – dán vào Zalo / email gửi người cần điều khiển');
  BtnCopy.ShowHint := True;
  BtnCopy.SetBounds(BtnNewPass.Left + BtnNewPass.Width + S(6), y, BtnCopy.Width, BtnCopy.Height);
  y := y + S(40);
  LState := Lbl(PL, '', S(20), y, S(360), ClrMuted);
  LState.Height := S(40);
  BtnFw := Btn(PL, _('Mở tường lửa…'), 'shield-check', bkLight, @FwClick);
  BtnFw.SetBounds(S(390), y, BtnFw.Width, BtnFw.Height);
  BtnFw.Visible := False;
  y := y + S(46);
  XControl := TCheckBox.Create(Self);
  XControl.Parent := PL;
  XControl.Caption := _('Mặc định cho điều khiển chuột & bàn phím (bỏ tích: chỉ xem)');
  XControl.SetBounds(S(20), y, S(520), S(24));
  y := y + S(28);
  XClip := TCheckBox.Create(Self);
  XClip.Parent := PL;
  XClip.Caption := _('Mặc định cho đồng bộ clipboard (chữ)');
  XClip.SetBounds(S(20), y, S(520), S(24));
  y := y + S(28);
  XAudio := TCheckBox.Create(Self);
  XAudio.Parent := PL;
  XAudio.Caption := _('Cho máy điều khiển nghe âm thanh máy này');
  XAudio.Hint := _('Tiếng đang phát ra loa (video, cuộc gọi, thông báo) – mã hóa đầu cuối, người điều khiển tắt được ở phía họ.');
  XAudio.ShowHint := True;
  XAudio.SetBounds(S(20), y, S(520), S(24));
  y := y + S(28);
  XHwEnc := TCheckBox.Create(Self);
  XHwEnc.Parent := PL;
  XHwEnc.Caption := _('Mã hóa hình bằng card đồ hoạ khi có (NVIDIA / Intel / AMD)');
  XHwEnc.Hint := _('Nhẹ CPU, mượt hơn ở màn hình 2K / 4K. Không có card hỗ trợ thì tự dùng cách thường.');
  XHwEnc.ShowHint := True;
  XHwEnc.SetBounds(S(20), y, S(520), S(24));
  y := y + S(28);
  XUnattended := TCheckBox.Create(Self);
  XUnattended.Parent := PL;
  XUnattended.Caption := _('Truy cập không người trực (mật khẩu cố định)');
  XUnattended.SetBounds(S(20), y, S(520), S(24));
  y := y + S(30);
  BtnFixed := Btn(PL, _('Đặt mật khẩu cố định…'), 'key-round', bkLight, @FixedClick);
  BtnFixed.SetBounds(S(44), y, BtnFixed.Width, BtnFixed.Height);
  LFixed := Lbl(PL, '', BtnFixed.Left + BtnFixed.Width + S(10), y + S(6), S(300), ClrMuted);
  y := y + S(44);
  // Windows: dịch vụ – nhận kết nối bằng mật khẩu cố định cả khi màn hình khoá / đăng nhập / UAC / RDP ngắt / chưa ai đăng nhập
  BtnSvc := Btn(PL, _('Chạy như dịch vụ Windows…'), 'server', bkLight, @SvcClick);
  BtnSvc.Hint := _('Kết nối được cả khi màn hình khoá, ở màn hình đăng nhập, hộp UAC, sau khi Remote Desktop ngắt hoặc máy vừa khởi động lại – cần quyền quản trị để cài');
  BtnSvc.ShowHint := True;
  BtnSvc.SetBounds(S(44), y, BtnSvc.Width, BtnSvc.Height);
  LSvc := Lbl(PL, '', BtnSvc.Left + BtnSvc.Width + S(10), y + S(6), S(260), ClrMuted);
  {$IFNDEF WINDOWS}
  BtnSvc.Visible := False;
  LSvc.Visible := False;
  {$ELSE}
  y := y + S(44);
  {$ENDIF}
  // kết nối qua Internet bằng ID (máy chủ chuyển tiếp, mã hóa đầu cuối) – mặc định tắt
  XRelay := TCheckBox.Create(Self);
  XRelay.Parent := PL;
  XRelay.Caption := _('Cho phép kết nối qua Internet bằng ID (không cần chung mạng)');
  XRelay.Hint := _('Máy khác ở bất kỳ đâu gõ ID máy này là kết nối được – qua máy chủ chuyển tiếp của tinsoftware, dữ liệu mã hóa đầu cuối (máy chủ không xem được). Vẫn cần mật khẩu và Chấp nhận như trong LAN.');
  XRelay.ShowHint := True;
  XRelay.SetBounds(S(20), y, S(520), S(24));
  y := y + S(26);
  LRelay := Lbl(PL, '', S(44), y, S(480), ClrMuted);
  y := y + S(30);
  LSess := Lbl(PL, _('Đang kết nối tới máy này'), S(20), y, S(300), ClrText);
  LSess.Font.Style := [fsBold];
  y := y + S(24);
  LstSess := TListBox.Create(Self);
  LstSess.Parent := PL;
  LstSess.SetBounds(S(20), y, S(520), S(70));
  y := y + S(76);
  BtnKick := Btn(PL, _('Ngắt phiên'), 'unplug', bkWarn, @KickClick);
  BtnKick.SetBounds(S(20), y, BtnKick.Width, BtnKick.Height);
  BtnPerm := Btn(PL, _('Quyền điều khiển'), 'mouse-pointer-2', bkLight, @PermClick);
  BtnPerm.Hint := _('Bật / tắt quyền điều khiển của phiên đang chọn');
  BtnPerm.ShowHint := True;
  BtnPerm.SetBounds(BtnKick.Left + BtnKick.Width + S(6), y, BtnPerm.Width, BtnPerm.Height);
  BtnChat := Btn(PL, _('Chat'), 'message-circle', bkLight, @ChatClick);
  BtnChat.Hint := _('Nhắn tin với người đang kết nối (chọn trong danh sách)');
  BtnChat.ShowHint := True;
  BtnChat.SetBounds(BtnPerm.Left + BtnPerm.Width + S(6), y, BtnChat.Width, BtnChat.Height);
  BtnHist := Btn(PL, _('Lịch sử'), 'history', bkLight, @HistClick);
  BtnHist.Hint := _('Lịch sử kết nối tới máy này');
  BtnHist.ShowHint := True;
  BtnHist.SetBounds(BtnChat.Left + BtnChat.Width + S(6), y, BtnHist.Width, BtnHist.Height);
  y := y + S(42);
  MemoLog := TMemo.Create(Self);
  MemoLog.Parent := PL;
  MemoLog.ReadOnly := True;
  MemoLog.ScrollBars := ssAutoVertical;
  MemoLog.SetBounds(S(20), y, S(520), S(80));
  MemoLog.Tag := y;
  LNote := Lbl(PL, '', S(20), y, S(520), ClrWarn);
  LNote.Visible := False;

  // ── phải: điều khiển máy khác
  Sec(Self, PR, _('Điều khiển máy khác'), S(16));
  y := S(52);
  x := S(20);
  Lbl(PR, _('Địa chỉ IP, ID 9 số hoặc alias'), x, y, S(300), ClrText);
  EAddr := TEdit.Create(Self);
  EAddr.Parent := PR;
  EAddr.SetBounds(x + S(8), y + S(28), S(260), S(22));
  EAddr.OnKeyDown := @AddrKey;
  EAddr.OnChange := @AddrChange;
  Lbl(PR, _('Mật khẩu'), x + S(300), y, S(160), ClrText);
  EPass := TEdit.Create(Self);
  EPass.Parent := PR;
  EPass.PasswordChar := '*';
  EPass.SetBounds(x + S(308), y + S(28), S(170), S(22));
  EPass.OnKeyDown := @AddrKey;
  y := y + S(70);
  Lbl(PR, _('Chất lượng hình'), x, y, S(200), ClrText);
  CQuality := TTdkCombo.Create(Self);
  CQuality.Parent := PR;
  CQuality.SetBounds(x, y + S(22), S(200), S(34));
  CQuality.Items.Add(_('Nhanh (mạng yếu, Wi-Fi)'));
  CQuality.Items.Add(_('Cân bằng'));
  CQuality.Items.Add(_('Nét chữ (LAN có dây)'));
  CQuality.ItemIndex := 1;
  XViewOnly := TCheckBox.Create(Self);
  XViewOnly.Parent := PR;
  XViewOnly.Caption := _('Chỉ xem (không điều khiển)');
  XViewOnly.SetBounds(x + S(220), y + S(18), S(260), S(24));
  XRemember := TCheckBox.Create(Self);
  XRemember.Parent := PR;
  XRemember.Caption := _('Nhớ mật khẩu cố định (mã hóa trên máy này)');
  XRemember.Hint := _('Vào được bằng mật khẩu cố định của máy kia → lưu mã hóa, lần sau để trống ô mật khẩu là kết nối. Mật khẩu một lần không lưu.');
  XRemember.ShowHint := True;
  XRemember.SetBounds(x + S(220), y + S(42), S(300), S(24));
  y := y + S(74);
  BtnConnect := Btn(PR, _('Kết nối'), 'plug', bkPrimary, @ConnectClick);
  BtnConnect.SetBounds(x, y, BtnConnect.Width, BtnConnect.Height);
  BtnFind := Btn(PR, _('Tìm máy trong mạng'), 'scan-search', bkLight, @FindClick);
  BtnFind.SetBounds(x + BtnConnect.Width + S(8), y, BtnFind.Width, BtnFind.Height);
  BtnPaste := Btn(PR, _('Dán lời mời'), 'clipboard-paste', bkLight, @PasteClick);
  BtnPaste.Hint := _('Dán tin nhắn lời mời (có ID và mật khẩu) vừa nhận được – tự điền ô ID và mật khẩu');
  BtnPaste.ShowHint := True;
  BtnPaste.SetBounds(BtnFind.Left + BtnFind.Width + S(8), y, BtnPaste.Width, BtnPaste.Height);
  y := y + S(48);
  Lbl(PR, _('Máy tDesKit trong mạng và máy đã tin – bấm đúp để chọn'), x, y, S(460), ClrText).Font.Style := [fsBold];
  y := y + S(26);
  LstHosts := TListBox.Create(Self);
  LstHosts.Parent := PR;
  LstHosts.SetBounds(x, y, S(460), S(180));
  LstHosts.OnDblClick := @HostPick;
  LstHosts.OnClick := @HostPick;
  LstHosts.Tag := y;
  BtnWake := Btn(PR, _('Bật máy'), 'power', bkLight, @WakeClick);
  BtnWake.Hint := _('Bật máy đang chọn bằng Wake-on-LAN (cùng mạng nội bộ; máy kia phải bật Wake-on-LAN trong BIOS / card mạng)');
  BtnWake.ShowHint := True;
  BtnWake.Enabled := False;

  XListen.Checked := FOpts.Listen;
  XControl.Checked := FOpts.AllowControl;
  XClip.Checked := FOpts.AllowClipboard;
  XHwEnc.Checked := FOpts.HwEnc;
  XAudio.Checked := FOpts.AllowAudio;
  XUnattended.Checked := FOpts.Unattended;
  XListen.OnChange := @ListenChange;
  XControl.OnChange := @OptsChange;
  XClip.OnChange := @OptsChange;
  XHwEnc.OnChange := @OptsChange;
  XAudio.OnChange := @OptsChange;
  XUnattended.OnChange := @UnattendedChange;
  XRemember.Checked := FOpts.RememberPass;
  XRelay.Checked := FOpts.Relay;
  XRelay.OnChange := @OptsChange;
  XRemember.OnChange := @OptsChange;
  FillHosts;
  ShowInfo;
  if FOpts.Listen then
    StartListen;

  FTick := TTimer.Create(Self);
  FTick.Interval := 300;
  FTick.OnTimer := @Poll;
  FTick.Enabled := True;
  FFwOk := -1;
  FSvc := -2;
  if pk = nil then
  begin
    StartFind(False);   // tự tìm máy trong mạng ngay khi mở
    Exit;
  end;
  try
    MemoLog.Lines.Text := pk.Log;
    MemoLog.SelStart := Length(MemoLog.Text);
    FLastClip := pk.LastClip;
    FPasteFp := pk.PasteFp;
    FPasteTarget := pk.PasteTarget;
    FChatN := pk.ChatN;
    FPrevAct := pk.PrevAct;
    FSvc := pk.Svc;
    FSvcTick := pk.SvcTick;
    FFwOk := pk.FwOk;
    FFindTick := pk.FindTick;
    FFindManual := pk.FindManual;
    FFound := pk.Found;
    FFinder := pk.Finder;
    pk.Finder := nil;
    if pk.Badge <> nil then
    begin
      FBadge := pk.Badge;
      pk.Badge := nil;
      FBadge.OnStop := @BadgeStop;
      FBadge.Relabel;
    end;
    FChats := pk.Chats;
    pk.Chats := nil;
    if FChats <> nil then
      for i := 0 to FChats.Count - 1 do
        TChatForm(FChats[i]).SendFn := @ChatSend;
    FTalks := pk.Talks;
    pk.Talks := nil;
    if Length(FFound) > 0 then
      FillHosts;
    ShowInfo;
    if FFinder = nil then
      StartFind(False);
  finally
    pk.Free;
  end;
end;

destructor TRemoteView.Destroy;
var
  pk: TRemotePark;
  i: Integer;
begin
  if FTick <> nil then
    FTick.Enabled := False;
  if SvcRebuilding then
  begin
    // dựng lại giao diện: cất phần chỉ có trong bộ nhớ, tách cửa sổ phụ khỏi chế độ này (không đóng, không chớp)
    pk := TRemotePark.Create;
    pk.Pass := FPass;
    pk.LastClip := FLastClip;
    pk.PasteFp := FPasteFp;
    pk.PasteTarget := FPasteTarget;
    if MemoLog <> nil then
      pk.Log := MemoLog.Lines.Text;
    pk.MyId := FMyId;
    pk.ChatN := FChatN;
    pk.PrevAct := FPrevAct;
    pk.Svc := FSvc;
    pk.SvcTick := FSvcTick;
    pk.FwOk := FFwOk;
    pk.FindTick := FFindTick;
    pk.FindManual := FFindManual;
    pk.Found := FFound;
    pk.Finder := FFinder;
    FFinder := nil;
    if FBadge <> nil then
    begin
      FBadge.OnStop := nil;
      pk.Badge := FBadge;
      FBadge := nil;
    end;
    if FChats <> nil then
      for i := 0 to FChats.Count - 1 do
        TChatForm(FChats[i]).SendFn := nil;
    pk.Chats := FChats;
    FChats := nil;
    pk.Talks := FTalks;
    FTalks := nil;
    SvcPark(PARK_REMOTE, pk);
  end;
  // dải báo, cửa sổ chat / đàm thoại do Application sở hữu (để dựng lại giao diện chuyển được nguyên – đổi chủ sở hữu của
  // cửa sổ đang hiện thì GTK2 thôi vẽ lại nó) → chế độ tự giải phóng
  if FChats <> nil then
    for i := 0 to FChats.Count - 1 do
      TObject(FChats[i]).Free;
  if FTalks <> nil then
    for i := 0 to FTalks.Count - 1 do
      TObject(FTalks[i]).Free;
  FreeAndNil(FChats);
  FreeAndNil(FTalks);
  FreeAndNil(FBadge);
  if FFinder <> nil then
  begin
    FFinder.WaitFor;
    FreeAndNil(FFinder);
  end;
  FHostAddrs.Free;
  FHostKeys.Free;
  inherited Destroy;
end;

function TRemoteView.CanLeave: Boolean;
begin
  Result := True;
end;

function TRemoteView.Activity(out Live: Boolean): string;
var
  a: TSessionInfos;
  i, n, k: Integer;
  e, who: string;
begin
  Live := False;
  Result := '';
  n := 0;
  a := FServer.Sessions;
  for i := 0 to High(a) do
    if not a[i].Viewer and (a[i].State = ssActive) then
      Inc(n);
  k := LiveRemoteForms(who);
  if n > 0 then
  begin
    Live := True;
    Result := Format(_('Máy khác đang điều khiển máy này (%d phiên)'), [n]);
  end
  else if FSvc = 1 then
    Result := _('Dịch vụ Windows đang nhận kết nối')
  else if FServer.Running and XListen.Checked then
  begin
    Result := _('Đang nhận kết nối');
    if FServer.RelayState(e) = 2 then
      Result := Result + ' · ' + _('online qua Internet');
  end;
  if k > 0 then
  begin
    Live := True;
    if k = 1 then
      who := Format(_('Đang điều khiển %s'), [who])
    else
      who := Format(_('Đang điều khiển %d máy'), [k]);
    if Result = '' then Result := who else Result := who + ' · ' + Result;
  end;
end;

procedure TRemoteView.WorkResize(Sender: TObject);
var
  h: Integer;
begin
  PL.Width := Max(S(560), (Work.ClientWidth - S(36)) div 2);
  // nhật ký lấp phần còn lại khi cửa sổ cao; thấp thì giữ tối thiểu 80 px và cột trái cuộn
  h := PL.ClientHeight - MemoLog.Tag - S(16);
  MemoLog.Height := Max(S(80), h);
  MemoLog.Width := PL.ClientWidth - S(40);
  LstHosts.Height := Max(S(60), PR.ClientHeight - LstHosts.Tag - S(16) - BtnWake.Height - S(8));
  BtnWake.SetBounds(LstHosts.Left, LstHosts.Top + LstHosts.Height + S(8), BtnWake.Width, BtnWake.Height);
  LstHosts.Width := Max(S(300), PR.ClientWidth - S(40));
  LstSess.Width := PL.ClientWidth - S(40);
end;

procedure TRemoteView.ShowInfo;
var
  a: TStringArray;
  t: string;
  i: Integer;
  id: THostIdentity;
  e, why: string;
begin
  if LoadOrCreateIdentity(id, e) then
  begin
    FMyId := DeviceId(id.Pk);
    FMyFp := Fingerprint(id.Pk);
    LId.Caption := FormatId(FMyId);
    LFp.Caption := _('mã xác minh') + ' ' + Fingerprint(id.Pk);
  end
  else
    LId.Caption := e;
  LName.Caption := FOpts.Name + IfThen(FOpts.Alias <> '', ' · ' + FOpts.Alias, '');
  LPass.Caption := FPass;
  if XListen.Checked then
  begin
    a := LocalAddresses;
    t := '';
    for i := 0 to High(a) do
      t := t + IfThen(t <> '', ', ', '') + a[i];
    if t = '' then
      t := FOpts.Name;
    LAddr.Caption := t + '  · ' + _('cổng') + ' ' + IntToStr(FOpts.Port);
  end
  else
    LAddr.Caption := _('(chưa bật nhận kết nối)');
  if HasFixedPassword then
    LFixed.Caption := _('Đã đặt mật khẩu cố định.')
  else
    LFixed.Caption := _('Chưa đặt.');
  t := '';
  if not CaptureSupported(why) then
    t := why
  else if FInputWhy <> '' then
    t := _('Máy này chỉ cho xem, chưa nhận điều khiển được: ') + FInputWhy;
  {$IFDEF WINDOWS}
  if XListen.Checked and (t = '') then
  begin
    if FFwOk < 0 then
      FFwOk := Ord(FirewallRuleOk);
    if FFwOk = 0 then
      t := _('Tường lửa Windows có thể đang chặn máy khác kết nối và tìm thấy máy này – bấm Mở tường lửa…')
    else
      t := _('Tường lửa: đã cho phép tDesKit (mạng Riêng). Mạng đang là Công cộng thì đổi sang Riêng.');
  end;
  BtnFw.Visible := XListen.Checked and (FFwOk = 0);
  if FSvc = 1 then
    t := _('Máy này đang nhận kết nối qua dịch vụ Windows (mật khẩu cố định) – mật khẩu một lần tạm không dùng.');
  {$ENDIF}
  LState.Caption := t;
  LState.Font.Color := IfThen(t <> '', ClrWarn, ClrMuted);
end;

procedure TRemoteView.StartListen;
var
  err: string;
begin
  if FServer.Running then
  begin
    FServer.SetSessionPassword(FPass);   // đang chạy vì tShare trình chiếu → bật thêm nhận điều khiển
    Exit;
  end;
  FOpts.AllowControl := XControl.Checked;
  FOpts.AllowClipboard := XClip.Checked;
  FOpts.HwEnc := XHwEnc.Checked;
  FOpts.AllowAudio := XAudio.Checked;
  FOpts.Unattended := XUnattended.Checked;
  if not FServer.Start(FOpts, err) then
  begin
    XListen.OnChange := nil;
    XListen.Checked := False;
    XListen.OnChange := @ListenChange;
    Fail(err);
    Exit;
  end;
  FServer.SetSessionPassword(FPass);
  SetStatus(_('Đang nhận kết nối – đưa địa chỉ và mật khẩu một lần cho người cần điều khiển máy này.'));
end;

procedure TRemoteView.StopListen;
begin
  if FServer.Presenting then
  begin
    FServer.SetSessionPassword('');   // vẫn đang trình chiếu (tShare): chỉ tắt nhận điều khiển
    SetStatus(_('Đã tắt nhận điều khiển – máy này vẫn đang trình chiếu (tShare).'));
    Exit;
  end;
  if FServer.Running then
    FServer.Stop;
  SetStatus(_('Đã tắt nhận kết nối.'));
end;

procedure TRemoteView.ListenChange(Sender: TObject);
begin
  FOpts.Listen := XListen.Checked;
  SaveHostOpts(FOpts);
  if XListen.Checked then
    StartListen
  else
    StopListen;
  ShowInfo;
end;

procedure TRemoteView.OptsChange(Sender: TObject);
begin
  FOpts.AllowControl := XControl.Checked;
  FOpts.AllowClipboard := XClip.Checked;
  FOpts.Unattended := XUnattended.Checked;
  FOpts.RememberPass := XRemember.Checked;
  FOpts.Relay := XRelay.Checked;
  SaveHostOpts(FOpts);
  FServer.SetOpts(FOpts);
  // dịch vụ Windows giữ bản sao cài đặt → hỏi cập nhật khi đổi kết nối qua Internet
  if (Sender = XRelay) and (FSvc >= 0) and (MessageDlg(AppName,
    _('Dịch vụ Windows đang chạy với cài đặt cũ. Cập nhật dịch vụ để áp dụng kết nối qua Internet? (cần quyền quản trị)'),
    mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    SvcSync;
end;

procedure TRemoteView.UnattendedChange(Sender: TObject);
begin
  if XUnattended.Checked and not HasFixedPassword then
  begin
    FixedClick(nil);
    if not HasFixedPassword then
    begin
      XUnattended.OnChange := nil;
      XUnattended.Checked := False;
      XUnattended.OnChange := @UnattendedChange;
    end;
  end;
  OptsChange(nil);
end;

procedure TRemoteView.NewPassClick(Sender: TObject);
begin
  FPass := NewSessionPassword;
  FServer.SetSessionPassword(FPass);
  ShowInfo;
end;

{ thư mục dữ liệu chép từ máy khác (portable, sao lưu) → hai máy trùng ID: hỏi tạo ID mới }
procedure TRemoteView.CheckMoved;
var
  e: string;
begin
  if not IdentityMoved then
    Exit;
  if MessageDlg(AppName, _('Thư mục dữ liệu của tDesKit được chép từ máy khác nên máy này đang trùng ID với máy đó.') + LineEnding +
    _('Tạo ID mới cho máy này? (Mật khẩu cố định cần đặt lại; máy khác đã tin máy này sẽ được hỏi xác minh lại.)'),
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    if RegenerateIdentity(e) then
      ClearFixedPassword
    else
      Fail(e);
  end
  else
    ClaimIdentity;
end;

procedure TRemoteView.NameClick(Sender: TObject);
var
  v: array of string;
  al: string;
begin
  SetLength(v, 2);
  v[0] := FOpts.Name;
  v[1] := FOpts.Alias;
  if not InputQuery(AppName, [_('Tên hiển thị (máy khác thấy khi tìm máy, khi xin kết nối)'),
    _('Alias để gõ kết nối – a-z, 0-9, dấu gạch ngang, 3–32 ký tự (để trống: không dùng)')], v) then
    Exit;
  al := '';
  if Trim(v[1]) <> '' then
  begin
    al := NormAlias(v[1]);
    if al = '' then
    begin
      Fail(_('Alias chỉ gồm a-z, 0-9, dấu gạch ngang, 3–32 ký tự, có ít nhất một chữ cái.'));
      Exit;
    end;
  end;
  if Trim(v[0]) <> '' then
    FOpts.Name := Copy(Trim(v[0]), 1, 64);
  FOpts.Alias := al;
  SaveHostOpts(FOpts);
  FServer.SetOpts(FOpts);
  ShowInfo;
end;

{ tin nhắn mời – người nhận dán nguyên tin nhắn vào tDesKit (nút Dán lời mời) hoặc gõ ID + mật khẩu }
function TRemoteView.InviteText: string;
var
  a: TStringArray;
  ad: string;
  i: Integer;
begin
  a := LocalAddresses;
  ad := '';
  for i := 0 to High(a) do
    ad := ad + IfThen(ad <> '', ', ', '') + a[i];
  Result := _('Mời điều khiển máy tính qua tDesKit') + LineEnding +
    _('Máy') + ': ' + FOpts.Name + LineEnding +
    'ID: ' + FormatId(FMyId) + LineEnding +   {noi18n}
    _('Mật khẩu') + ': ' + FPass + LineEnding +
    _('Mã xác minh') + ': ' + FMyFp + LineEnding;   // Dán lời mời → kiểm đúng máy này (ID 9 số tự nó chưa đủ chống giả)
  if FOpts.Alias <> '' then
    Result := Result + 'Alias: ' + FOpts.Alias + LineEnding;   {noi18n}
  if ad <> '' then
    Result := Result + _('Địa chỉ (cùng mạng nội bộ)') + ': ' + ad + LineEnding;
  if FOpts.Relay then
    Result := Result + _('Ở nơi khác (khác mạng) vẫn vào được bằng ID – qua Internet, mã hóa đầu cuối.') + LineEnding;
  Result := Result + _('Cách vào: mở tDesKit › tRemote › Dán lời mời (hoặc gõ ID và mật khẩu) › Kết nối.') + LineEnding +
    _('Mật khẩu này đổi mỗi lần máy kia mở lại tDesKit.') + ' ' + _('Tải tDesKit') + ': ' + ReleasesUrl;
end;

procedure TRemoteView.CopyClick(Sender: TObject);
begin
  Clipboard.AsText := InviteText;
  SetStatus(_('Đã sao chép lời mời (tên máy, ID, mật khẩu, địa chỉ) – dán vào tin nhắn gửi người cần điều khiển máy này.'));
end;

{ đọc lời mời trong clipboard: dòng có "ID" → 9 số; dòng "Mật khẩu" / "Password" → mật khẩu }
procedure TRemoteView.SyncClick(Sender: TObject);
begin
  ShowSync;
end;

procedure TRemoteView.BatchClick(Sender: TObject);
begin
  ShowBatchSend;
end;

procedure TRemoteView.WallClick(Sender: TObject);
begin
  ShowWall;
end;

procedure TRemoteView.WakeClick(Sender: TObject);
var
  spec, nm, err: string;
begin
  if (LstHosts.ItemIndex < 0) or (LstHosts.ItemIndex >= FHostKeys.Count) then
    Exit;
  spec := FindWake(FHostKeys[LstHosts.ItemIndex], nm);
  if spec = '' then
    SetStatus(_('Chưa biết địa chỉ MAC của máy này – cần kết nối thành công tới máy đó ít nhất một lần (cùng mạng nội bộ).'))
  else if SendWake(spec, err) then
    SetStatus(Format(_('Đã gửi lệnh bật máy tới %s – máy thường lên sau 20–60 giây, rồi tìm lại trong mạng.'), [nm]))
  else
    SetStatus(_('Không gửi được gói bật máy: ') + err);
end;

procedure TRemoteView.PasteClick(Sender: TObject);
var
  L: TStringList;
  i, p: Integer;
  ln, key, val, id, pass, addr, fp: string;
begin
  L := TStringList.Create;
  try
    L.Text := Clipboard.AsText;
    id := '';
    pass := '';
    addr := '';
    fp := '';
    for i := 0 to L.Count - 1 do
    begin
      ln := Trim(L[i]);
      p := Pos(':', ln);
      if p = 0 then
        Continue;
      key := LowerCase(Trim(Copy(ln, 1, p - 1)));
      val := Trim(Copy(ln, p + 1, MaxInt));
      if (key = 'id') or (key = 'id máy') or (key = 'computer id') then   {noi18n}
        ParseDeviceId(val, id)
      else if (key = 'mật khẩu') or (key = 'password') or (key = 'pass') or (key = 'mk') then   {noi18n}
        pass := Copy(val, 1, 64)
      else if (key = 'alias') and (id = '') then   {noi18n}
        addr := NormAlias(val)
      else if (key = 'mã xác minh') or (key = 'verification code') then   {noi18n}
        fp := UpperCase(Copy(val, 1, 24));
    end;
    if id <> '' then
      EAddr.Text := FormatId(id)
    else if addr <> '' then
      EAddr.Text := addr;
    if pass <> '' then
      EPass.Text := pass;
    FPasteFp := '';
    if (fp <> '') and ((id <> '') or (addr <> '')) then
    begin
      FPasteFp := fp;
      FPasteTarget := Trim(EAddr.Text);
    end;
    if (id = '') and (addr = '') then
      Fail(_('Clipboard không có lời mời tDesKit (cần dòng "ID: …" và "Mật khẩu: …").'))
    else
      SetStatus(_('Đã điền từ lời mời – bấm Kết nối.'));
  finally
    L.Free;
  end;
end;

{$IFDEF WINDOWS}
const
  FW_RULE = 'tDesKit (tRemote)';   {noi18n}

{ luật tường lửa cho đúng exe này (bản portable dời chỗ thì luật cũ không còn hiệu lực) }
function FirewallRuleOk: Boolean;
var
  outp: string;
begin
  Result := (RunCapture('netsh', ['advfirewall', 'firewall', 'show', 'rule', 'name=' + FW_RULE, 'verbose'], outp, 8000) = 0) and
    (Pos(LowerCase(ExpandFileName(ParamStr(0))), LowerCase(outp)) > 0);
end;

{ thêm luật (cần quyền quản trị – Windows hỏi UAC): vào TCP 47590 + UDP 47591, chỉ mạng Riêng / Tên miền }
function AddFirewallRule(Port: Integer): Boolean;
var
  sei: TShellExecuteInfoW;
  cmd, exe: UnicodeString;
  base: string;
begin
  exe := UnicodeString(ExpandFileName(ParamStr(0)));
  base := 'netsh advfirewall firewall add rule name="' + FW_RULE + '" dir=in action=allow profile=private,domain program="' +
    UTF8Encode(exe) + '" ';   {noi18n}
  cmd := UnicodeString('/s /c "netsh advfirewall firewall delete rule name="' + FW_RULE + '" & ' + base + 'protocol=TCP localport=' +
    IntToStr(Port) + ' & ' + base + 'protocol=UDP localport=' + IntToStr(TDK_DISCOVERY_PORT) + '"');   {noi18n}
  FillChar(sei, SizeOf(sei), 0);
  sei.cbSize := SizeOf(sei);
  sei.fMask := SEE_MASK_NOCLOSEPROCESS;
  sei.lpVerb := 'runas';
  sei.lpFile := 'cmd.exe';
  sei.lpParameters := PWideChar(cmd);
  sei.nShow := SW_HIDE;
  Result := ShellExecuteExW(@sei);
  if Result and (sei.hProcess <> 0) then
  begin
    WaitForSingleObject(sei.hProcess, 20000);
    CloseHandle(sei.hProcess);
  end;
end;
{$ENDIF}

procedure TRemoteView.FwClick(Sender: TObject);
begin
  {$IFDEF WINDOWS}
  if not AddFirewallRule(FOpts.Port) then
  begin
    Fail(_('Chưa mở được tường lửa (cần bấm Có trên hộp thoại quyền quản trị).'));
    Exit;
  end;
  FFwOk := Ord(FirewallRuleOk);
  ShowInfo;
  if FFwOk = 1 then
    SetStatus(_('Đã cho phép tDesKit qua tường lửa Windows (mạng Riêng / Tên miền).'));
  {$ENDIF}
end;

procedure TRemoteView.FixedClick(Sender: TObject);
var
  p1, p2: string;
begin
  p1 := PasswordBox(AppName, _('Mật khẩu cố định (ít nhất 10 ký tự) – để trống để xoá:'));
  if p1 = '' then
  begin
    if HasFixedPassword and (MessageDlg(AppName, _('Xoá mật khẩu cố định? Truy cập không người trực sẽ tắt.'),
      mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    begin
      ClearFixedPassword;
      FServer.SetFixedKey('');
      XUnattended.Checked := False;
    end;
    ShowInfo;
    Exit;
  end;
  if Length(p1) < FIXED_PASS_MIN then
  begin
    Fail(_('Mật khẩu cố định cần ít nhất 10 ký tự.'));
    Exit;
  end;
  p2 := PasswordBox(AppName, _('Nhập lại mật khẩu cố định:'));
  if p1 <> p2 then
  begin
    Fail(_('Hai lần nhập không giống nhau.'));
    Exit;
  end;
  SaveFixedPassword(p1);
  FServer.SetFixedKey(LoadFixedKey);
  ShowInfo;
  SetStatus(_('Đã đặt mật khẩu cố định – chỉ lưu dạng đã băm và mã hóa trên máy này.'));
  // dịch vụ giữ bản sao mật khẩu cố định → cập nhật (hỏi quyền quản trị)
  if (FSvc >= 0) and (MessageDlg(AppName, _('Dịch vụ Windows đang dùng mật khẩu cố định cũ. Cập nhật dịch vụ ngay? (cần quyền quản trị)'),
    mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    SvcSync;
end;

{ ---------- dịch vụ Windows ---------- }

procedure TRemoteView.SvcRefresh;
var
  old: Integer;
begin
  FSvcTick := GetTickCount64;
  old := FSvc;
  FSvc := SvcState;
  case FSvc of
    -1: LSvc.Caption := _('Chưa cài.');
    0: LSvc.Caption := _('Đã cài · đang dừng.');
    1: LSvc.Caption := _('Đang chạy – nhận kết nối bằng mật khẩu cố định.');
  else
    LSvc.Caption := _('Đang khởi động…');
  end;
  // máy này đang chạy trong phiên Remote Desktop: cửa sổ RDP thu nhỏ / đóng → máy khác mất hình; dịch vụ chạy ở màn hình chính nên không bị
  if (FSvc <> 1) and InRemoteSession then
    LSvc.Caption := LSvc.Caption + ' ' + _('Máy này đang mở qua Remote Desktop – thu nhỏ / đóng cửa sổ đó thì máy khác mất hình; nên cài dịch vụ.');
  if (FSvc = 1) <> (old = 1) then
    ShowInfo;
  if FSvc >= 0 then
    BtnSvc.Caption := _('Dịch vụ Windows…')
  else
    BtnSvc.Caption := _('Chạy như dịch vụ Windows…');
  // dịch vụ đang chạy giữ cổng nhận kết nối → bản giao diện không tự nhận (tránh tranh cổng)
  if (FSvc = 1) and FServer.Running then
    FServer.Stop
  else if (FSvc <> 1) and XListen.Checked and not FServer.Running then
    StartListen;
end;

procedure UiPump;
begin
  Application.ProcessMessages;
end;

{ chạy tDesKit-cli bằng quyền quản trị mà cửa sổ vẫn vẽ lại được; khoá cửa sổ chính trong lúc chờ (không bấm lại / đóng giữa chừng) }
function RunElevatedUi(const Params: string; out Output: string; out Code: Integer): Boolean;
var
  mf: TForm;
begin
  mf := Application.MainForm;
  if mf <> nil then
    mf.Enabled := False;
  ElevatedWaitTick := @UiPump;
  try
    Result := RunCliElevated(Params, Output, Code);
  finally
    ElevatedWaitTick := nil;
    if mf <> nil then
      mf.Enabled := True;
  end;
end;

procedure TRemoteView.SvcSync;
var
  outp: string;
  code: Integer;
begin
  Screen.Cursor := crHourGlass;
  try
    if not RunElevatedUi('--service-install --from-data "' + ExcludeTrailingPathDelimiter(DataDir) + '"', outp, code) then   {noi18n}
    begin
      Fail(_('Chưa cài được dịch vụ (cần bấm Có trên hộp thoại quyền quản trị).'));
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  if (code = 0) and (outp = 'ok') then
    SetStatus(_('Dịch vụ tDesKit đang chạy – kết nối được bằng mật khẩu cố định cả khi màn hình khoá hoặc chưa ai đăng nhập.'))
  else
    Fail(IfThen(outp <> '', outp, Format(_('Cài dịch vụ lỗi (mã %d).'), [code])));
  SvcRefresh;
end;

procedure TRemoteView.SvcClick(Sender: TObject);
var
  outp: string;
  code, r: Integer;
begin
  SvcRefresh;
  if FSvc < 0 then
  begin
    if not HasFixedPassword then
    begin
      Fail(_('Đặt mật khẩu cố định trước (dịch vụ chỉ nhận kết nối bằng mật khẩu cố định).'));
      Exit;
    end;
    if MessageDlg(_('Chạy như dịch vụ Windows'),
      _('tDesKit sẽ cài một dịch vụ Windows (cần quyền quản trị) để máy này nhận kết nối bằng mật khẩu cố định cả khi:') + LineEnding +
      '  • ' + _('màn hình đang khoá, ở màn hình đăng nhập hoặc đang hiện hộp UAC') + LineEnding +
      '  • ' + _('phiên Remote Desktop đã ngắt, hoặc máy vừa khởi động lại chưa ai đăng nhập') + LineEnding + LineEnding +
      _('Khi có người kết nối, máy này vẫn luôn hiện dải báo có nút Ngắt. Mật khẩu một lần tạm không dùng khi dịch vụ đang chạy.') +
      LineEnding + _('Gỡ bất cứ lúc nào bằng nút này.'), mtConfirmation, [mbOK, mbCancel], 0) <> mrOK then
      Exit;
    SvcSync;
    Exit;
  end;
  r := QuestionDlg(_('Dịch vụ Windows'), LSvc.Caption + LineEnding + LineEnding +
    _('Cập nhật: chép lại mật khẩu cố định, tên, alias hiện tại sang dịch vụ. Gỡ: dừng và xoá dịch vụ.'), mtInformation,
    [mrYes, _('Cập nhật'), mrNo, _('Gỡ dịch vụ'), mrCancel, _('Đóng')], 0);
  if r = mrYes then
    SvcSync
  else if r = mrNo then
  begin
    if not RunElevatedUi('--service-uninstall', outp, code) then   {noi18n}
      Fail(_('Chưa gỡ được dịch vụ (cần bấm Có trên hộp thoại quyền quản trị).'))
    else if outp = 'ok' then
      SetStatus(_('Đã gỡ dịch vụ tDesKit.'))
    else
      Fail(outp);
    SvcRefresh;
  end;
end;

procedure TRemoteView.KickClick(Sender: TObject);
begin
  if (LstSess.ItemIndex >= 0) and (LstSess.ItemIndex <= High(FSessIds)) then
    FServer.Kick(FSessIds[LstSess.ItemIndex])
  else
    FServer.KickAll;
end;

procedure TRemoteView.PermClick(Sender: TObject);
var
  a: TSessionInfos;
  i, k: Integer;
begin
  if (LstSess.ItemIndex < 0) or (LstSess.ItemIndex > High(FSessIds)) then
    Exit;
  k := FSessIds[LstSess.ItemIndex];
  a := FServer.Sessions;
  for i := 0 to High(a) do
    if a[i].Id = k then
      FServer.SetPerms(k, not a[i].Control, a[i].Clipboard);
end;

procedure TRemoteView.PrefillTarget(const Addr: string);
begin
  EAddr.Text := Trim(Addr);
  AddrChange(nil);
  EPass.Text := '';
  SetStatus(Format(_('Đã điền sẵn %s – nhập mật khẩu hiện trên máy kia (nếu cần) rồi bấm Kết nối.'), [Trim(Addr)]));
  if EPass.CanFocus then
    EPass.SetFocus;
end;

procedure TRemoteView.ConnectClick(Sender: TObject);
begin
  if Trim(EAddr.Text) = '' then
  begin
    Fail(_('Nhập địa chỉ IP hoặc tên máy cần điều khiển.'));
    EAddr.SetFocus;
    Exit;
  end;
  if (EPass.Text = '') and (SavedPasswordFor(EAddr.Text) = '') then
  begin
    Fail(_('Nhập mật khẩu hiện trên máy kia.'));
    EPass.SetFocus;
    Exit;
  end;
  NeedFF(@ConnectGo);
end;

procedure TRemoteView.ConnectGo(Sender: TObject);
var
  f: TRemoteForm;
  pw, fp, sfp: string;
begin
  pw := EPass.Text;
  fp := '';
  if (FPasteFp <> '') and (Trim(EAddr.Text) = FPasteTarget) then
    fp := FPasteFp;   // lời mời có mã xác minh → chỉ vào đúng máy đó
  if pw = '' then
  begin
    pw := SavedPasswordFor(EAddr.Text, sfp);   // mật khẩu cố định đã lưu (mã hóa) của máy đã tin – chỉ gửi cho đúng máy đó
    if sfp <> '' then
      fp := sfp;
  end;
  f := TRemoteForm.CreateSession(Application, Trim(EAddr.Text), pw, XViewOnly.Checked, CQuality.ItemIndex, XRemember.Checked, fp);
  f.Show;
  EPass.Text := '';
  AddrChange(nil);
end;

{ máy đã tin có mật khẩu đã lưu → ô mật khẩu ghi "đã lưu", để trống là dùng }
procedure TRemoteView.AddrChange(Sender: TObject);
begin
  if SavedPasswordFor(EAddr.Text) <> '' then
    EPass.TextHint := _('đã lưu – để trống')
  else
    EPass.TextHint := '';
end;

procedure TRemoteView.AddrKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    if Sender = EAddr then
      EPass.SetFocus
    else
      ConnectClick(nil);
  end;
end;

procedure TRemoteView.FillHosts;
var
  L: TStringList;
  i: Integer;
  p: TStringArray;
  seen, selKey: string;
  topIdx: Integer;
begin
  // tự tìm lại mỗi 10 giây: giữ máy đang chọn và chỗ đang cuộn (trước đây xoá hết → mất chọn giữa lúc bấm)
  selKey := '';
  if (LstHosts.ItemIndex >= 0) and (LstHosts.ItemIndex < FHostKeys.Count) then
    selKey := FHostKeys[LstHosts.ItemIndex];
  topIdx := LstHosts.TopIndex;
  LstHosts.Items.BeginUpdate;
  try
    LstHosts.Items.Clear;
    FHostAddrs.Clear;
    FHostKeys.Clear;
    seen := '';
    for i := 0 to High(FFound) do
    begin
      LstHosts.Items.Add(FFound[i].Name + '   ' + FormatId(FFound[i].Id) + IfThen(FFound[i].Alias <> '', ' · ' + FFound[i].Alias, '') +
        '   · ' + FFound[i].Addr + IfThen(FFound[i].Port <> TDK_PORT, ':' + IntToStr(FFound[i].Port), '') +
        IfThen(IsKnownHost(FFound[i].Fp), '  ✓', ''));
      FHostAddrs.Add(FFound[i].Addr + IfThen(FFound[i].Port <> TDK_PORT, ':' + IntToStr(FFound[i].Port), ''));
      FHostKeys.Add(FFound[i].Fp);
      seen := seen + FFound[i].Fp + ';';
    end;
    L := TStringList.Create;
    try
      if FileExists(IncludeTrailingPathDelimiter(DataDir) + 'known_hosts.txt') then
        L.LoadFromFile(IncludeTrailingPathDelimiter(DataDir) + 'known_hosts.txt');
      for i := 0 to L.Count - 1 do
      begin
        p := L[i].Split([#9]);
        if (Length(p) < 3) or (Pos(p[0] + ';', seen) > 0) then
          Continue;
        if Length(p) > 3 then
          LstHosts.Items.Add(p[1] + '   ' + FormatId(p[3]) + '   · ' + p[2] + '  ✓')
        else
          LstHosts.Items.Add(p[1] + '   ' + p[2] + '  ✓');
        FHostAddrs.Add(p[2]);
        FHostKeys.Add(p[0]);
      end;
    finally
      L.Free;
    end;
  finally
    LstHosts.Items.EndUpdate;
  end;
  if selKey <> '' then
    LstHosts.ItemIndex := FHostKeys.IndexOf(selKey);
  if topIdx < LstHosts.Items.Count then
    LstHosts.TopIndex := topIdx;
end;

procedure TRemoteView.HostPick(Sender: TObject);
var
  a, nm: string;
begin
  if (LstHosts.ItemIndex < 0) or (LstHosts.ItemIndex >= FHostAddrs.Count) then
    Exit;
  a := FHostAddrs[LstHosts.ItemIndex];
  BtnWake.Enabled := (LstHosts.ItemIndex < FHostKeys.Count) and (FindWake(FHostKeys[LstHosts.ItemIndex], nm) <> '');
  if EndsStr(':' + IntToStr(TDK_PORT), a) then
    a := Copy(a, 1, Length(a) - Length(IntToStr(TDK_PORT)) - 1);
  EAddr.Text := a;
  if EPass.CanFocus then
    EPass.SetFocus;
end;

procedure TRemoteView.WorkFind;
begin
  FFound := DiscoverHosts(1500);
end;

type
  TFindThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Res: TFoundHosts;
  end;

procedure TFindThread.Execute;
begin
  Res := DiscoverHosts(1500);
end;

procedure TRemoteView.StartFind(Manual: Boolean);
begin
  FFindManual := FFindManual or Manual;
  if FFinder <> nil then
    Exit;   // đang tìm – kết quả lần này sẽ báo trên dòng trạng thái
  FFindTick := GetTickCount64;
  FFinder := TFindThread.Create(False);
  if Manual then
    SetStatus(_('Đang tìm máy tDesKit trong mạng nội bộ…'));
end;

{ gọi trong Poll: lấy kết quả tìm máy; tự tìm lại mỗi 10 giây khi đang mở tRemote }
procedure TRemoteView.FindPoll;
begin
  if (FFinder <> nil) and FFinder.Finished then
  begin
    FFound := TFindThread(FFinder).Res;
    FreeAndNil(FFinder);
    FindDone(True, '');
  end;
  if (FFinder = nil) and IsVisible and (GetTickCount64 - FFindTick > 10000) then
    StartFind(False);
end;

procedure TRemoteView.FindClick(Sender: TObject);
begin
  StartFind(True);
end;

procedure TRemoteView.FindDone(Ok: Boolean; const Err: string);
var
  i: Integer;
begin
  // bỏ chính máy này khỏi danh sách
  for i := High(FFound) downto 0 do
    if (FMyId <> '') and (FFound[i].Id = FMyId) then
      Delete(FFound, i, 1);
  FillHosts;
  if not FFindManual then
    Exit;
  FFindManual := False;
  if Length(FFound) = 0 then
    SetStatus(_('Không thấy máy nào – máy kia cần bật "Nhận kết nối", cùng mạng và cho phép tDesKit qua tường lửa (hoặc nhập thẳng địa chỉ IP).'))
  else
    SetStatus(Format(_('Tìm thấy %d máy.'), [Length(FFound)]));
end;

procedure TRemoteView.AskAccept(AId: Integer);
var
  a: TSessionInfos;
  i: Integer;
  f: TAcceptForm;
  r: Integer;
begin
  a := FServer.Sessions;
  for i := 0 to High(a) do
    if a[i].Id = AId then
    begin
      FAsking := True;
      f := TAcceptForm.CreateAsk(Self, a[i].Name, a[i].Addr, a[i].ViewOnly, XControl.Checked, XClip.Checked);
      f.FServer := FServer;
      f.FSessId := AId;
      try
        r := f.ShowModal;
        FServer.Decide(AId, r = mrYes, f.XCtl.Checked, f.XClp.Checked);
      finally
        f.Free;
        FAsking := False;
      end;
      Exit;
    end;
end;

procedure TRemoteView.BadgeStop(Sender: TObject);
begin
  FServer.KickAll;
end;

procedure TRemoteView.Poll(Sender: TObject);
var
  s, names, clip: string;
  a: TSessionInfos;
  i, pid, act: Integer;
  clipOk: Boolean;
begin
  clipOk := False;
  FindPoll;
  {$IFDEF WINDOWS}
  if (FSvc = -2) or (GetTickCount64 - FSvcTick > 4000) then
    SvcRefresh;
  {$ENDIF}
  while FServer.PopLog(s) do
    MemoLog.Lines.Add(s);
  ChatPoll;
  TalkPoll;
  // trạng thái kết nối qua Internet
  if not XRelay.Checked then
    s := ''
  else if not FServer.Running then
    s := _('Bật "Nhận kết nối" để máy này online qua Internet.')
  else
    case FServer.RelayState(clip) of
      1: s := _('Đang nối máy chủ chuyển tiếp…');
      2: s := Format(_('Online qua Internet – máy khác gõ ID %s là kết nối được.'), [FormatId(FMyId)]);
      3: s := _('Chưa nối được máy chủ chuyển tiếp (đang thử lại): ') + clip;
    else
      s := '';
    end;
  if (FSvc = 1) and XRelay.Checked then
    s := _('Dịch vụ Windows giữ kết nối qua Internet (đổi lựa chọn này thì bấm Dịch vụ Windows… › Cập nhật).');
  if LRelay.Caption <> s then
    LRelay.Caption := s;
  if not FServer.Running then
  begin
    if LstSess.Items.Count > 0 then
      LstSess.Items.Clear;
    if FBadge <> nil then
      FloatHide(FBadge);
    Exit;
  end;
  if not FAsking then
  begin
    pid := FServer.PendingId;
    if pid >= 0 then
    begin
      AskAccept(pid);
      Exit;
    end;
  end;
  a := FServer.Sessions;
  SetLength(FSessIds, Length(a));
  names := '';
  act := 0;
  LstSess.Items.BeginUpdate;
  try
    while LstSess.Items.Count > Length(a) do
      LstSess.Items.Delete(LstSess.Items.Count - 1);
    for i := 0 to High(a) do
    begin
      FSessIds[i] := a[i].Id;
      s := a[i].Name + '  (' + a[i].Addr + ')  · ';
      if a[i].Viewer then
        s := s + _('xem trình chiếu')   // dải báo riêng ở tShare
      else if a[i].State = ssWaiting then
        s := s + _('chờ chấp nhận')
      else
      begin
        Inc(act);
        clipOk := clipOk or a[i].Clipboard;
        names := names + IfThen(names <> '', ', ', '') + a[i].Name;
        s := s + IfThen(a[i].Control and not a[i].ViewOnly, _('đang điều khiển'), _('đang xem')) +
          IfThen(a[i].Clipboard, ' · clipboard', '') + ' · ' + FormatDateTime('hh:nn', a[i].Started) +
          ' · ' + Format('%.1f Mbps', [a[i].Kbps / 1000]);   {noi18n}
      end;
      if i < LstSess.Items.Count then
      begin
        if LstSess.Items[i] <> s then
          LstSess.Items[i] := s;
      end
      else
        LstSess.Items.Add(s);
    end;
  finally
    LstSess.Items.EndUpdate;
  end;
  // dải báo luôn nổi – người dùng máy này biết đang bị điều khiển và ngắt được
  if act > 0 then
  begin
    if FBadge = nil then
    begin
      FBadge := TSessionBadge.CreateBadge(Application);   // không thuộc chế độ: dựng lại giao diện thì chuyển nguyên sang chế độ mới
      FBadge.OnStop := @BadgeStop;
    end;
    FBadge.SetText(Format(_('tDesKit · %s đang kết nối tới máy này'), [names]));
    if FPrevAct = 0 then
    try
      FLastClip := Clipboard.AsText;   // không tự gửi nội dung clipboard có từ trước khi phiên bắt đầu
    except
    end;
    FloatShow(FBadge);
    // clipboard máy này → máy kia (khi có phiên được phép)
    clip := '';
    if clipOk then
    try
      clip := Clipboard.AsText;
    except
    end;
    if Length(clip) > 1024 * 1024 then
      clip := '';   // máy kia cũng chỉ nhận tới 1 MB
    if (clip <> '') and (clip <> FLastClip) then
    begin
      FLastClip := clip;
      FServer.BroadcastClip(clip);
    end;
  end
  else if FBadge <> nil then
    FloatHide(FBadge);
  FPrevAct := act;
  if FServer.PopClip(clip) then
  begin
    FLastClip := clip;
    Clipboard.AsText := clip;
  end;
end;

function TRemoteView.ChatFor(SessId: Integer; const Peer: string; DoCreate: Boolean): TChatForm;
var
  i: Integer;
begin
  if FChats = nil then
    FChats := TList.Create;
  for i := 0 to FChats.Count - 1 do
    if TChatForm(FChats[i]).Tag = SessId then
      Exit(TChatForm(FChats[i]));
  Result := nil;
  if not DoCreate then
    Exit;
  Result := TChatForm.CreateChat(Application, Peer, @ChatSend);   // như dải báo – chế độ tự giải phóng
  Result.Tag := SessId;
  FChats.Add(Result);
end;

function TRemoteView.ChatSend(Sender: TObject; const S: string): Boolean;
begin
  Result := FServer.SendChat(TChatForm(Sender).Tag, S);   // tin của mình hiện qua ChatPoll (máy chủ ghi lại)
end;

procedure TRemoteView.ChatPoll;
var
  m: TChatMsg;
  f: TChatForm;
  i, j: Integer;
  live: Boolean;
  a: TSessionInfos;
begin
  while FChatN < FServer.ChatCount do
  begin
    m := FServer.ChatGet(FChatN);   // số thứ tự tuyệt đối – tin đã bị máy chủ bỏ bớt trả SessId = 0
    Inc(FChatN);
    if m.SessId = 0 then
      Continue;
    f := ChatFor(m.SessId, m.Who, not m.Mine);
    if f = nil then
      Continue;
    f.AddMsg(m.Who, m.Text, m.Mine, m.At);
    if not m.Mine then
      f.ShowQuiet;
  end;
  // phiên đã đóng → cửa sổ chat không gửi được nữa
  if (FChats <> nil) and (FChats.Count > 0) then
  begin
    a := FServer.Sessions;
    for i := 0 to FChats.Count - 1 do
    begin
      live := False;
      for j := 0 to High(a) do
        if (a[j].Id = TChatForm(FChats[i]).Tag) and (a[j].State = ssActive) then
          live := True;
      if not live then
        TChatForm(FChats[i]).Detach;
    end;
  end;
end;

{ đàm thoại: hiện hộp Nghe máy / Từ chối, đổi sang "micro đang bật" khi đang nói, đóng khi phiên thôi đàm thoại }
procedure TRemoteView.TalkPoll;
var
  t: TTalkInfos;
  i, j: Integer;
  f: TTalkForm;
  live: Boolean;
begin
  t := FServer.Talks;
  if (Length(t) = 0) and ((FTalks = nil) or (FTalks.Count = 0)) then
    Exit;
  if FTalks = nil then
    FTalks := TList.Create;
  for i := 0 to High(t) do
  begin
    f := nil;
    for j := 0 to FTalks.Count - 1 do
      if TTalkForm(FTalks[j]).SessId = t[i].SessId then
        f := TTalkForm(FTalks[j]);
    if f = nil then
    begin
      f := TTalkForm.CreateTalk(Application, t[i].SessId, t[i].Peer, @FServer.AnswerTalk);
      FTalks.Add(f);
      f.Show;
    end;
    if f.State <> t[i].State then
      f.SetState(t[i].State);
  end;
  for j := FTalks.Count - 1 downto 0 do
  begin
    live := False;
    for i := 0 to High(t) do
      if t[i].SessId = TTalkForm(FTalks[j]).SessId then
        live := True;
    if not live then
    begin
      TTalkForm(FTalks[j]).Free;
      FTalks.Delete(j);
    end;
  end;
end;

procedure TRemoteView.ChatClick(Sender: TObject);
var
  a: TSessionInfos;
  i, id: Integer;
  f: TChatForm;
begin
  id := -1;
  if (LstSess.ItemIndex >= 0) and (LstSess.ItemIndex <= High(FSessIds)) then
    id := FSessIds[LstSess.ItemIndex]
  else if Length(FSessIds) = 1 then
    id := FSessIds[0];
  a := FServer.Sessions;
  for i := 0 to High(a) do
    if (a[i].Id = id) and (a[i].State = ssActive) and not a[i].Viewer then
    begin
      f := ChatFor(id, a[i].Name, True);
      f.Show;
      f.BringToFront;
      Exit;
    end;
  ShowMessage(_('Chọn một phiên đang điều khiển máy này trong danh sách để chat.'));
end;

procedure TRemoteView.HistClick(Sender: TObject);
begin
  ShowHistory(Self);
end;

var
  GHost: THostServer = nil;

function AppHost: THostServer;
begin
  if GHost = nil then
    GHost := THostServer.Create;
  GHost.HasUi := True;   // có người bấm Nghe máy (CLI / dịch vụ không có → từ chối đàm thoại)
  Result := GHost;
end;

finalization
  FreeAndNil(GHost);

end.

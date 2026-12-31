{ tDesKit – chế độ **tShare** (SHARE): trình chiếu màn hình cho nhiều người xem trong mạng nội bộ / VPN, và xem trình chiếu của máy khác.
  - Trình chiếu (trái): chọn màn hình + chất lượng, mã tham gia 6 số (đổi được), BẮT ĐẦU / DỪNG, Sao chép lời mời, danh sách người xem
    (ngắt từng người). Một bộ mã hoá dùng chung (TSharePump) – thêm người xem không tốn thêm CPU; người xem chỉ xem, không điều khiển,
    không clipboard / tệp; vào thẳng bằng mã (người trình chiếu đã chủ động bật). Dải báo luôn nổi "Đang trình chiếu – N người xem" + Dừng.
  - Xem trình chiếu (phải): máy đang trình chiếu trong mạng (tìm tự động, gói tìm máy có "present"), ID / địa chỉ + mã → cửa sổ xem.
  - Chiếu lên TV: TV đang mở app tDesKit (Android TV) tự vào xem – máy này gửi địa chỉ + mã tham gia qua TTvLink.CastShare.
  Dùng chung máy chủ nhận kết nối với tRemote (AppHost – một cổng 47590). }
unit tdk_share;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Clipbrd,
  tdk_ui, tdk_combo, tdk_field, tdk_modes, tdk_view, tdk_host, tdk_client, tdk_remote, tdk_tvcore;

type
  TShareView = class(TModeView)
  private
    PL, PR: TScrollBox;
    CScreen, CQuality: TTdkCombo;
    LCode, LState, LId, LViewers: TLabel;
    BtnStart, BtnStop, BtnNewCode, BtnInvite, BtnKickV, BtnWatch, BtnFind, BtnCast, BtnTvBack: TTdkButton;
    LstViewers, LstShows: TListBox;
    EAddr, ECode, ETv, ETvPin: TEdit;
    Link: TTvLink;
    FCastErr: string;
    FCastStarted: Boolean;     // trình chiếu vừa bật chỉ để chiếu lên TV – TV không nhận thì tắt lại
    FCode: string;
    FTick: TTimer;
    FBadge: TSessionBadge;
    FVIds: array of Integer;
    FFound: TFoundHosts;
    FFinder: TThread;
    FFindTick: QWord;
    FStartedServer: Boolean;   // máy chủ do tShare bật (tRemote chưa bật nhận kết nối) → dừng trình chiếu thì tắt
    function Btn(P: TWinControl; const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
    function Sec(P: TWinControl; const Cap: string; Y: Integer): Integer;
    function Lbl(P: TWinControl; const Cap: string; X, Y, W: Integer; C: TColor): TLabel;
    procedure StartClick(Sender: TObject);
    function StartPresenting(ForTv: Boolean): Boolean;
    procedure CastClick(Sender: TObject);
    procedure WorkCast;
    procedure CastDone(Ok: Boolean; const Err: string);
    function TvTarget: Boolean;
    procedure TvBackClick(Sender: TObject);
    procedure WorkTvBack;
    procedure TvBackDone(Ok: Boolean; const Err: string);
    procedure StopClick(Sender: TObject);
    procedure NewCodeClick(Sender: TObject);
    procedure InviteClick(Sender: TObject);
    procedure KickViewerClick(Sender: TObject);
    procedure WatchClick(Sender: TObject);
    procedure FindClick(Sender: TObject);
    procedure ShowPick(Sender: TObject);
    procedure BadgeStop(Sender: TObject);
    procedure Poll(Sender: TObject);
    procedure WorkResize(Sender: TObject);
    procedure FillScreens;
    procedure UpdateUi;
  public
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    destructor Destroy; override;
    function Activity(out Live: Boolean): string; override;
    { gọi từ thẻ tTVKit: chiếu màn hình này lên TV Addr (PIN trống = TV đã ghép) }
    procedure CastTo(const Addr, Pin: string);
  end;

implementation

uses
  StrUtils, tdk_brand, tdk_i18n, tdk_sys, tdk_proto, tdk_capture, tdk_rdform, tdk_float, tdk_crypto, tdk_winsvc, tdk_services;

const
  PARK_SHARE = 'tshare';  {noi18n}

type
  { phần của tShare chỉ có trong bộ nhớ – giữ qua lần dựng lại giao diện (đổi ngôn ngữ / cỡ chữ). Trình chiếu + người xem nằm
    ở AppHost (toàn cục) nên chạy tiếp; ở đây giữ mã tham gia (người xem đang / sắp vào bằng mã này), cờ "máy chủ do tShare
    bật", dải báo mép dưới (vẫn nổi) và lần tìm máy đang chạy }
  TSharePark = class
    Code: string;
    StartedServer, CastStarted: Boolean;
    Badge: TSessionBadge;
    Finder: TThread;
    Found: TFoundHosts;
    FindTick: QWord;
    destructor Destroy; override;
  end;

destructor TSharePark.Destroy;
begin
  if Finder <> nil then
  begin
    Finder.WaitFor;
    FreeAndNil(Finder);
  end;
  FreeAndNil(Badge);
  inherited Destroy;
end;

type
  TShowFinder = class(TThread)
  protected
    procedure Execute; override;
  public
    Res: TFoundHosts;
  end;

procedure TShowFinder.Execute;
begin
  Res := DiscoverHosts(1500);
end;

function NewJoinCode: string;
var
  r: string;
  i: Integer;
begin
  r := RandomBytes(6);
  Result := '';
  for i := 1 to 6 do
    Result := Result + Chr(Ord('0') + Ord(r[i]) mod 10);
end;

function TShareView.Btn(P: TWinControl; const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := P;
  Result.Kind := K;
  Result.Icon := AIcon;
  Result.Caption := Cap;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

function TShareView.Lbl(P: TWinControl; const Cap: string; X, Y, W: Integer; C: TColor): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := P;
  Result.ShowAccelChar := False;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := Cap;
  Result.Font.Color := C;
  Result.SetBounds(X, Y, W, S(22));
end;

function TShareView.Sec(P: TWinControl; const Cap: string; Y: Integer): Integer;
var
  l: TLabel;
begin
  l := Lbl(P, Cap, S(20), Y, S(500), ClrInk);
  l.Font.Style := [fsBold];
  l.Font.Size := FS(12);
  l.Height := S(28);
  Result := Y + S(36);
end;

constructor TShareView.Create(AOwner: TComponent; AMode: TMode);
var
  y: Integer;
  l: TLabel;
  pk: TSharePark;
begin
  inherited Create(AOwner, AMode);
  pk := TSharePark(SvcTake(PARK_SHARE));   // dựng lại giao diện: nhận lại mã tham gia, dải báo…
  if pk <> nil then
    FCode := pk.Code
  else
    FCode := NewJoinCode;
  Link := TTvLink.Create;
  AddBtn(_('Bắt đầu trình chiếu'), 'monitor-up', bkPrimary, @StartClick);
  AddBtn(_('Tìm trình chiếu trong mạng'), 'scan-search', bkLight, @FindClick);

  PL := TScrollBox.Create(Self);
  PL.Parent := Work;
  PL.Align := alLeft;
  PL.BorderStyle := bsNone;
  PL.Color := clWhite;
  PL.HorzScrollBar.Visible := False;
  PL.VertScrollBar.Tracking := True;
  PR := TScrollBox.Create(Self);
  PR.Parent := Work;
  PR.Align := alClient;
  PR.BorderStyle := bsNone;
  PR.Color := ClrBg;
  PR.HorzScrollBar.Visible := False;
  Work.OnResize := @WorkResize;

  // ── trái: trình chiếu màn hình này
  y := Sec(PL, _('Trình chiếu màn hình này'), S(16));
  Lbl(PL, _('Nhiều người cùng xem màn hình này trong mạng nội bộ / VPN – họp nhóm, đào tạo, thuyết trình. Người xem chỉ xem, không điều khiển được.'),
    S(20), y, S(520), ClrMuted).Height := S(40);
  y := y + S(46);
  Lbl(PL, _('Màn hình'), S(20), y, S(240), ClrText);
  Lbl(PL, _('Chất lượng hình'), S(280), y, S(240), ClrText);
  CScreen := TTdkCombo.Create(Self);
  CScreen.Parent := PL;
  CScreen.SetBounds(S(20), y + S(22), S(240), S(34));
  CQuality := TTdkCombo.Create(Self);
  CQuality.Parent := PL;
  CQuality.SetBounds(S(280), y + S(22), S(240), S(34));
  CQuality.Items.Add(_('Nhanh (mạng yếu, Wi-Fi)'));
  CQuality.Items.Add(_('Cân bằng'));
  CQuality.Items.Add(_('Nét chữ (LAN có dây)'));
  CQuality.ItemIndex := 2;
  y := y + S(66);
  Lbl(PL, _('ID máy này · mã tham gia'), S(20), y, S(300), ClrText);
  y := y + S(24);
  LId := Lbl(PL, '', S(20), y, S(240), ClrInk);
  LId.Font.Name := UIFontHead;
  LId.Font.Size := FS(16);
  LId.Font.Style := [fsBold];
  LId.Height := S(34);
  LCode := Lbl(PL, '', S(270), y, S(140), ClrPrimary);
  LCode.Font.Name := UIFontHead;
  LCode.Font.Size := FS(16);
  LCode.Font.Style := [fsBold];
  LCode.Height := S(34);
  BtnNewCode := Btn(PL, _('Đổi mã'), 'refresh-cw', bkLight, @NewCodeClick);
  BtnNewCode.SetBounds(S(410), y, BtnNewCode.Width, BtnNewCode.Height);
  y := y + S(44);
  BtnStart := Btn(PL, _('BẮT ĐẦU TRÌNH CHIẾU'), 'monitor-up', bkPrimary, @StartClick);
  BtnStart.SetBounds(S(20), y, BtnStart.Width, BtnStart.Height);
  BtnStop := Btn(PL, _('Dừng trình chiếu'), 'square', bkWarn, @StopClick);
  BtnStop.SetBounds(S(20), y, BtnStop.Width, BtnStop.Height);
  BtnInvite := Btn(PL, _('Sao chép lời mời'), 'copy', bkLight, @InviteClick);
  BtnInvite.Hint := _('Tin nhắn mời gồm ID máy này, mã tham gia, cách xem – dán vào Zalo / email gửi người xem');
  BtnInvite.ShowHint := True;
  BtnInvite.SetBounds(Max(BtnStart.Width, BtnStop.Width) + S(30), y, BtnInvite.Width, BtnInvite.Height);
  y := y + S(46);
  LState := Lbl(PL, '', S(20), y, S(520), ClrMuted);
  LState.Height := S(40);
  y := y + S(46);
  // chiếu lên TV
  l := Lbl(PL, _('Chiếu lên TV'), S(20), y, S(400), ClrText);
  l.Font.Style := [fsBold];
  y := y + S(24);
  Lbl(PL, _('Mở app tDesKit trên TV, nhập địa chỉ và mã PIN đang hiện (TV đang chiếu tTVKit thì bấm OK trên remote). PIN chỉ cần nhập lần đầu.'),
    S(20), y, S(520), ClrMuted).Height := S(40);
  y := y + S(44);
  Lbl(PL, _('Địa chỉ TV'), S(20), y, S(160), ClrText);
  Lbl(PL, _('Mã PIN'), S(190), y, S(80), ClrText);
  ETv := TEdit.Create(Self);
  ETv.Parent := PL;
  ETv.TextHint := '192.168.1.20';
  ETv.SetBounds(S(20), y + S(22), S(160), S(34));
  ETv.Text := LoadTvAddr;
  ETvPin := TEdit.Create(Self);
  ETvPin.Parent := PL;
  ETvPin.TextHint := '123456';
  ETvPin.SetBounds(S(190), y + S(22), S(80), S(34));
  BtnCast := Btn(PL, _('Chiếu lên TV'), 'tv', bkPrimary, @CastClick);
  BtnCast.SetBounds(S(280), y + S(22), BtnCast.Width, BtnCast.Height);
  BtnTvBack := Btn(PL, _('Về tTVKit'), 'image', bkLight, @TvBackClick);
  BtnTvBack.Hint := _('Cho TV thôi xem và hiện lại màn hình tTVKit');
  BtnTvBack.ShowHint := True;
  BtnTvBack.SetBounds(BtnCast.Left + BtnCast.Width + S(8), y + S(22), BtnTvBack.Width, BtnTvBack.Height);
  y := y + S(72);
  LViewers := Lbl(PL, _('Người xem'), S(20), y, S(400), ClrText);
  LViewers.Font.Style := [fsBold];
  y := y + S(24);
  LstViewers := TListBox.Create(Self);
  LstViewers.Parent := PL;
  LstViewers.SetBounds(S(20), y, S(520), S(120));
  y := y + S(126);
  BtnKickV := Btn(PL, _('Ngắt người xem'), 'unplug', bkLight, @KickViewerClick);
  BtnKickV.SetBounds(S(20), y, BtnKickV.Width, BtnKickV.Height);
  y := y + S(48);
  Lbl(PL, _('Mẹo: đóng tin nhắn, mật khẩu và cửa sổ riêng tư trước khi trình chiếu; chọn "Nét chữ" khi trình chiếu tài liệu, mã nguồn.'),
    S(20), y, S(520), ClrMuted).Height := S(40);

  // ── phải: xem trình chiếu
  y := Sec(PR, _('Xem trình chiếu'), S(16));
  Lbl(PR, _('Máy đang trình chiếu trong mạng – bấm để chọn, nhập mã tham gia rồi bấm Xem'), S(20), y, S(460), ClrText).Height := S(40);
  y := y + S(44);
  LstShows := TListBox.Create(Self);
  LstShows.Parent := PR;
  LstShows.SetBounds(S(20), y, S(460), S(150));
  LstShows.OnClick := @ShowPick;
  LstShows.OnDblClick := @ShowPick;
  y := y + S(158);
  BtnFind := Btn(PR, _('Tìm lại'), 'scan-search', bkLight, @FindClick);
  BtnFind.SetBounds(S(20), y, BtnFind.Width, BtnFind.Height);
  y := y + S(48);
  Lbl(PR, _('ID 9 số, alias hoặc địa chỉ IP'), S(20), y, S(260), ClrText);
  Lbl(PR, _('Mã tham gia'), S(300), y, S(160), ClrText);
  EAddr := TEdit.Create(Self);
  EAddr.Parent := PR;
  EAddr.SetBounds(S(20), y + S(22), S(266), S(34));
  ECode := TEdit.Create(Self);
  ECode.Parent := PR;
  ECode.SetBounds(S(300), y + S(22), S(176), S(34));
  y := y + S(70);
  BtnWatch := Btn(PR, _('Xem'), 'eye', bkPrimary, @WatchClick);
  BtnWatch.SetBounds(S(20), y, BtnWatch.Width, BtnWatch.Height);
  y := y + S(52);
  Lbl(PR, _('Truyền tệp: trong cửa sổ điều khiển (tRemote) bấm nút Tệp, hoặc kéo thả tệp vào cửa sổ đó.'), S(20), y, S(460),
    ClrMuted).Height := S(40);

  FillScreens;
  UpdateUi;
  FTick := TTimer.Create(Self);
  FTick.Interval := 400;
  FTick.OnTimer := @Poll;
  FTick.Enabled := True;
  if pk = nil then
  begin
    FindClick(nil);
    Exit;
  end;
  try
    FStartedServer := pk.StartedServer;
    FCastStarted := pk.CastStarted;
    FFinder := pk.Finder;
    pk.Finder := nil;
    FFound := pk.Found;
    FFindTick := pk.FindTick;
    if pk.Badge <> nil then
    begin
      FBadge := pk.Badge;
      pk.Badge := nil;
      FBadge.OnStop := @BadgeStop;
      FBadge.Relabel;
    end;
    if FFinder = nil then
      FindClick(nil);
    Poll(nil);
  finally
    pk.Free;
  end;
end;

destructor TShareView.Destroy;
var
  pk: TSharePark;
begin
  if FTick <> nil then
    FTick.Enabled := False;
  if SvcRebuilding then
  begin
    pk := TSharePark.Create;
    pk.Code := FCode;
    pk.StartedServer := FStartedServer;
    pk.CastStarted := FCastStarted;
    pk.Finder := FFinder;
    FFinder := nil;
    pk.Found := FFound;
    pk.FindTick := FFindTick;
    if FBadge <> nil then
    begin
      FBadge.OnStop := nil;
      pk.Badge := FBadge;
      FBadge := nil;
    end;
    SvcPark(PARK_SHARE, pk);
  end;
  if FFinder <> nil then
  begin
    FFinder.WaitFor;
    FreeAndNil(FFinder);
  end;
  if Link <> nil then
    Link.Cancel;
  FreeAndNil(FBadge);   // Application sở hữu – chế độ tự giải phóng
  inherited Destroy;   // chờ việc nền xong rồi mới bỏ Link
  FreeAndNil(Link);
end;

function TShareView.Activity(out Live: Boolean): string;
begin
  Live := AppHost.Presenting;
  if Live then
    Result := Format(_('Đang trình chiếu · %d người xem'), [AppHost.ViewerCount])
  else
    Result := '';
end;

procedure TShareView.WorkResize(Sender: TObject);
begin
  PL.Width := Max(S(560), (Work.ClientWidth - S(36)) div 2);
  LstShows.Width := Max(S(300), Min(S(640), Work.ClientWidth - PL.Width - S(60)));
end;

procedure TShareView.FillScreens;
var
  m: TMonitorList;
  i: Integer;
begin
  m := ListMonitors;
  CScreen.Items.Clear;
  for i := 0 to High(m) do
    CScreen.Items.Add(MonitorLabel(m[i], i));
  if CScreen.Items.Count = 0 then
    CScreen.Items.Add(_('Màn hình chính'));
  CScreen.ItemIndex := 0;
end;

procedure TShareView.UpdateUi;
var
  id: THostIdentity;
  e: string;
  on: Boolean;
begin
  on := AppHost.Presenting;
  BtnStart.Visible := not on;
  BtnStop.Visible := on;
  CScreen.Enabled := not on;
  CQuality.Enabled := not on;
  BtnNewCode.Enabled := not on;
  LCode.Caption := Copy(FCode, 1, 3) + ' ' + Copy(FCode, 4, 3);
  if LoadOrCreateIdentity(id, e) then
    LId.Caption := FormatId(DeviceId(id.Pk));
end;

procedure TShareView.NewCodeClick(Sender: TObject);
begin
  FCode := NewJoinCode;
  UpdateUi;
end;

procedure TShareView.StartClick(Sender: TObject);
begin
  if not AppHost.Presenting and StartPresenting(False) then
    SetStatus(_('Đang trình chiếu – gửi lời mời (ID + mã tham gia) cho người xem.'));
end;

function TShareView.StartPresenting(ForTv: Boolean): Boolean;
var
  h: THostServer;
  o: THostOpts;
  err: string;
begin
  Result := False;
  h := AppHost;
  if not CaptureSupported(err) then
  begin
    Fail(err);
    Exit;
  end;
  FStartedServer := False;
  if not h.Running then
  begin
    // tRemote chưa bật nhận kết nối: bật máy chủ chỉ cho người xem trình chiếu (không mật khẩu điều khiển)
    o := LoadHostOpts;
    if not h.Start(o, err) then
    begin
      Fail(err + IfThen(SvcState = 1, ' ' + _('Dịch vụ Windows của tDesKit đang giữ cổng nhận kết nối – gỡ hoặc dừng dịch vụ để trình chiếu.'), ''));
      Exit;
    end;
    h.SetSessionPassword('');
    FStartedServer := True;
  end;
  if not h.StartPresent(FCode, CScreen.ItemIndex, CQuality.ItemIndex, err, ForTv) then
  begin
    if FStartedServer then
      h.Stop;
    Fail(err);
    Exit;
  end;
  UpdateUi;
  Result := True;
end;

{ ── chiếu lên TV ── }

function TShareView.TvTarget: Boolean;
var
  e: string;
begin
  Result := Link.SetTarget(ETv.Text, ETvPin.Text, e);
  if Result then
    SaveTvAddr(Copy(Link.Base, 8, 200))
  else
    Fail(e);
end;

procedure TShareView.CastTo(const Addr, Pin: string);
begin
  ETv.Text := Addr;
  ETvPin.Text := Pin;
  CastClick(nil);
end;

procedure TShareView.CastClick(Sender: TObject);
begin
  if Busy or not TvTarget then
    Exit;
  FCastStarted := not AppHost.Presenting;
  if FCastStarted and not StartPresenting(True) then
    Exit;
  FCastErr := '';
  RunWork(@WorkCast, _('Đang đưa hình lên TV'), @CastDone);
end;

procedure TShareView.WorkCast;
begin
  if not Link.CastShare('', AppHost.Opts.Port, FCode, Fingerprint(AppHost.Identity.Pk), FCastErr) and (FCastErr = '') then
    FCastErr := _('Chưa chiếu được lên TV.');
end;

procedure TShareView.CastDone(Ok: Boolean; const Err: string);
begin
  if Err + FCastErr = '' then
  begin
    ETvPin.Text := '';   // đã ghép, lần sau không cần
    SetStatus(_('TV đang chiếu màn hình này.'));
    Exit;
  end;
  if FCastStarted and AppHost.Presenting and (AppHost.ViewerCount = 0) then
    StopClick(nil);
  SetStatus(_('Chưa chiếu được lên TV.'));
  Fail(Trim(Err + LineEnding + FCastErr));
end;

procedure TShareView.TvBackClick(Sender: TObject);
begin
  if Busy or not TvTarget then
    Exit;
  FCastErr := '';
  RunWork(@WorkTvBack, _('Đang chuyển TV về tTVKit'), @TvBackDone);
end;

procedure TShareView.WorkTvBack;
begin
  Link.ShowPreview(FCastErr);
end;

procedure TShareView.TvBackDone(Ok: Boolean; const Err: string);
begin
  if Err + FCastErr = '' then
  begin
    ETvPin.Text := '';
    SetStatus(_('TV đang hiện màn hình tTVKit.'));
  end
  else
  begin
    SetStatus(_('Chưa điều khiển được TV.'));
    Fail(Trim(Err + LineEnding + FCastErr));
  end;
end;

procedure TShareView.StopClick(Sender: TObject);
begin
  AppHost.StopPresent;
  // tRemote đã bật Nhận kết nối sau khi trình chiếu (dùng chung máy chủ) → giữ máy chủ, không ngắt phiên điều khiển đang có
  if FStartedServer and LoadHostOpts.Listen then
    FStartedServer := False;
  if FStartedServer then
  begin
    AppHost.Stop;
    FStartedServer := False;
  end;
  UpdateUi;
  SetStatus(_('Đã dừng trình chiếu.'));
end;

procedure TShareView.BadgeStop(Sender: TObject);
begin
  StopClick(nil);
end;

procedure TShareView.InviteClick(Sender: TObject);
var
  t, a: string;
  ad: TStringArray;
  i: Integer;
begin
  ad := LocalAddresses;
  a := '';
  for i := 0 to High(ad) do
    a := a + IfThen(a <> '', ', ', '') + ad[i];
  t := Format(_('Mời xem trình chiếu tDesKit – %s'), [AppHost.Opts.Name]) + LineEnding +
    'ID: ' + LId.Caption + LineEnding +   {noi18n}
    _('Mã tham gia') + ': ' + FCode + LineEnding +
    IfThen(a <> '', _('Địa chỉ trong mạng') + ': ' + a + LineEnding, '') +
    _('Cách xem: mở tDesKit › tShare › Xem trình chiếu, nhập ID và mã tham gia (cùng mạng nội bộ / VPN).') + LineEnding +
    _('Tải tDesKit') + ': ' + AppPageUrl;
  Clipboard.AsText := t;
  SetStatus(_('Đã sao chép lời mời – dán vào tin nhắn gửi người xem.'));
end;

procedure TShareView.KickViewerClick(Sender: TObject);
begin
  if (LstViewers.ItemIndex >= 0) and (LstViewers.ItemIndex <= High(FVIds)) then
    AppHost.Kick(FVIds[LstViewers.ItemIndex]);
end;

procedure TShareView.FindClick(Sender: TObject);
begin
  if FFinder <> nil then
    Exit;
  FFindTick := GetTickCount64;
  FFinder := TShowFinder.Create(False);
end;

procedure TShareView.ShowPick(Sender: TObject);
var
  i, k: Integer;
begin
  k := -1;
  for i := 0 to High(FFound) do
    if FFound[i].Present then
    begin
      Inc(k);
      if k = LstShows.ItemIndex then
      begin
        EAddr.Text := FormatId(FFound[i].Id);
        if ECode.CanFocus then
          ECode.SetFocus;
        Exit;
      end;
    end;
end;

procedure TShareView.WatchClick(Sender: TObject);
var
  f: TRemoteForm;
begin
  if (Trim(EAddr.Text) = '') or (Trim(ECode.Text) = '') then
  begin
    Fail(_('Nhập ID (hoặc địa chỉ) và mã tham gia của máy đang trình chiếu.'));
    Exit;
  end;
  f := TRemoteForm.CreateSession(Application, Trim(EAddr.Text), StringReplace(Trim(ECode.Text), ' ', '', [rfReplaceAll]),
    True, 2, False);
  f.Show;
end;

procedure TShareView.Poll(Sender: TObject);
var
  a: TSessionInfos;
  i, n: Integer;
  s, sel: string;
begin
  // tìm máy đang trình chiếu
  if (FFinder <> nil) and TShowFinder(FFinder).Finished then
  begin
    FFound := TShowFinder(FFinder).Res;
    FreeAndNil(FFinder);
    sel := '';
    if LstShows.ItemIndex >= 0 then
      sel := LstShows.Items[LstShows.ItemIndex];
    LstShows.Items.BeginUpdate;
    try
      LstShows.Items.Clear;
      for i := 0 to High(FFound) do
        if FFound[i].Present then
          LstShows.Items.Add(FFound[i].Name + '   ' + FormatId(FFound[i].Id) + '   · ' + FFound[i].Addr);
      if LstShows.Items.Count = 0 then
        LstShows.Items.Add(_('(chưa thấy máy nào đang trình chiếu – tìm lại sau ít giây)'));
      LstShows.ItemIndex := LstShows.Items.IndexOf(sel);
    finally
      LstShows.Items.EndUpdate;
    end;
  end
  else if (FFinder = nil) and (GetTickCount64 - FFindTick > 8000) and Visible then
    FindClick(nil);
  // người xem + dải báo
  if not AppHost.Presenting then
  begin
    if LstViewers.Items.Count > 0 then
      LstViewers.Items.Clear;
    LState.Caption := _('Chưa trình chiếu.');
    if FBadge <> nil then
      FloatHide(FBadge);
    if BtnStop.Visible then
      UpdateUi;
    Exit;
  end;
  a := AppHost.Sessions;
  n := 0;
  SetLength(FVIds, 0);
  LstViewers.Items.BeginUpdate;
  try
    for i := 0 to High(a) do
      if a[i].Viewer and (a[i].State = ssActive) then
      begin
        SetLength(FVIds, n + 1);
        FVIds[n] := a[i].Id;
        s := a[i].Name + '  (' + a[i].Addr + ')  · ' + FormatDateTime('hh:nn', a[i].Started);
        if n < LstViewers.Items.Count then
        begin
          if LstViewers.Items[n] <> s then
            LstViewers.Items[n] := s;
        end
        else
          LstViewers.Items.Add(s);
        Inc(n);
      end;
    while LstViewers.Items.Count > n do
      LstViewers.Items.Delete(LstViewers.Items.Count - 1);
  finally
    LstViewers.Items.EndUpdate;
  end;
  LViewers.Caption := Format(_('Người xem (%d)'), [n]);
  LState.Caption := Format(_('Đang trình chiếu %s · %d người xem. Người xem chỉ xem, không điều khiển được.'),
    [CScreen.Text, n]);
  if FBadge = nil then
  begin
    FBadge := TSessionBadge.CreateBadge(Application);   // không thuộc chế độ: dựng lại giao diện thì chuyển nguyên sang chế độ mới
    FBadge.OnStop := @BadgeStop;
    FBadge.Top := Screen.WorkAreaRect.Bottom - FBadge.Height;   // mép dưới – không chồng dải báo điều khiển ở mép trên
  end;
  FBadge.SetText(Format(_('tDesKit · Đang trình chiếu màn hình này – %d người xem'), [n]));
  FloatShow(FBadge);
end;

end.

{ tDesKit – cài đặt chung (settings.ini trong thư mục dữ liệu) + hộp thoại Cài đặt và Giới thiệu theo tGKIT
  (docs/tGKIT.md mục 7, giống tVideoAuto / tFolderAudit): thanh đầu · nội dung cuộn được · chân cố định.
  Cài đặt có các trang bên trái: Chung · Công cụ · Ứng dụng liên kết (tKit Link) · Bản quyền & cập nhật. }
unit tdk_settings;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

{ ngôn ngữ: 'auto' | 'vi' | 'en' }
function CfgLang: string;
procedure SetCfgLang(const V: string);
{ cỡ chữ & giao diện (%) }
function CfgZoom: Integer;
procedure SetCfgZoom(V: Integer);
{ ô giới thiệu app ở thanh trạng thái }
function CfgPromoHidden: Boolean;
procedure SetCfgPromoHidden(V: Boolean);
{ đã xem hướng dẫn tường lửa (không hiện lại mỗi lần bật nhận kết nối) }
function CfgFwHintDone: Boolean;
procedure SetCfgFwHintDone(V: Boolean);

const
  SP_GENERAL = 0;
  SP_TOOLS = 1;
  SP_LINK = 2;
  SP_PRO = 3;

{ OnCheckUpdate: kiểm tra bản mới (cửa sổ chính báo kết quả) · OnRelaunch: áp dụng ngay ngôn ngữ / cỡ chữ vừa đổi (cửa sổ chính
  dựng lại giao diện khi hộp Cài đặt đóng rồi mở lại Cài đặt – không mở lại app) }
procedure ShowSettings(AOwner: TComponent; Page: Integer; OnCheckUpdate, OnRelaunch: TNotifyEvent);
procedure ShowAbout(AOwner: TComponent; OnUpdate, OnGuide: TNotifyEvent);

implementation

uses
  IniFiles, Math, StrUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Dialogs, LCLIntf,
  tkit_link, tdk_brand, tdk_ui, tdk_sys, tdk_i18n, tdk_tools, tdk_media, tdk_update, tdk_license, tdk_proform, tdk_move,
  tdk_kitlink, tdk_guideform, tkit_browser, tdk_nativehost;

{ ───────── settings.ini ───────── }

function IniName: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'settings.ini';
end;

function ReadS(const Key, Def: string): string;
var
  ini: TIniFile;
begin
  Result := Def;
  try
    ini := TIniFile.Create(IniName);
    try
      Result := ini.ReadString('app', Key, Def);   {noi18n}
    finally
      ini.Free;
    end;
  except
  end;
end;

procedure WriteS(const Key, V: string);
var
  ini: TIniFile;
begin
  try
    ForceDirectories(DataDir);
    ini := TIniFile.Create(IniName);
    try
      ini.WriteString('app', Key, V);   {noi18n}
    finally
      ini.Free;
    end;
  except
  end;
end;

function CfgLang: string;
begin
  Result := ReadS('lang', 'auto');
  if (Result <> 'vi') and (Result <> 'en') then
    Result := 'auto';
end;

procedure SetCfgLang(const V: string);
begin
  WriteS('lang', V);
end;

function CfgZoom: Integer;
var
  i, z: Integer;
begin
  z := StrToIntDef(ReadS('zoom', IntToStr(UI_ZOOM_DEFAULT)), UI_ZOOM_DEFAULT);
  Result := UI_ZOOM_DEFAULT;
  for i := 0 to High(UI_ZOOMS) do
    if UI_ZOOMS[i] = z then
      Result := z;
end;

procedure SetCfgZoom(V: Integer);
begin
  WriteS('zoom', IntToStr(V));
end;

function CfgPromoHidden: Boolean;
begin
  Result := ReadS('promoHidden', '0') = '1';
end;

procedure SetCfgPromoHidden(V: Boolean);
begin
  WriteS('promoHidden', IfThen(V, '1', '0'));
end;

function CfgFwHintDone: Boolean;
begin
  Result := ReadS('fwHintDone', '0') = '1';
end;

procedure SetCfgFwHintDone(V: Boolean);
begin
  WriteS('fwHintDone', IfThen(V, '1', '0'));
end;

{ ───────── đo chữ (nhãn chưa hiện thì AutoSize chưa tính được – tGKIT mục 7) ───────── }

function TextW(const Txt: string; AFont: TFont): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    Result := b.Canvas.TextWidth(Txt);
  finally
    b.Free;
  end;
end;

function WrapH(const Txt: string; AFont: TFont; W: Integer): Integer;
var
  b: TBitmap;
  i, lines, lh, k: Integer;
  line, t, wd, para: string;
  sl: TStringList;
begin
  b := TBitmap.Create;
  sl := TStringList.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    lh := b.Canvas.TextHeight('ÁgỹQ') + S(1);   {noi18n}
    sl.Text := Txt;
    lines := 0;
    for k := 0 to Max(0, sl.Count - 1) do
    begin
      if sl.Count = 0 then
        para := ''
      else
        para := sl[k];
      Inc(lines);
      line := '';
      for i := 1 to WordCount(para, [' ']) do
      begin
        wd := ExtractWord(i, para, [' ']);
        if line = '' then
          t := wd
        else
          t := line + ' ' + wd;
        if (line <> '') and (b.Canvas.TextWidth(t) > W - S(4)) then
        begin
          Inc(lines);
          line := wd;
        end
        else
          line := t;
      end;
    end;
    Result := lines * lh + S(2);
  finally
    sl.Free;
    b.Free;
  end;
end;

{ ───────── khung hộp thoại chung: thanh đầu · cuộn · chân ───────── }

type
  TShellDlg = class(TForm)
  protected
    FHd: TTdkHeader;
    FFoot: TPanel;
    FClose: TTdkButton;
    procedure CloseClick(Sender: TObject);
    procedure FootResize(Sender: TObject);
    function FootBtn(const Cap, AIcon: string; X: Integer; Ev: TNotifyEvent): TTdkButton;
  public
    constructor CreateShell(AOwner: TComponent; const ACaption, ASub: string; W: Integer);
  end;

constructor TShellDlg.CreateShell(AOwner: TComponent; const ACaption, ASub: string; W: Integer);
var
  ln: TPanel;
begin
  inherited CreateNew(AOwner, 1);
  Caption := ACaption;
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu];
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  ClientWidth := Min(W, Screen.WorkAreaWidth - S(40));
  FHd := TTdkHeader.Create(Self);
  FHd.Parent := Self;
  FHd.Align := alTop;
  FHd.Height := S(60);
  FHd.SubTitle := ASub;
  FFoot := TPanel.Create(Self);
  FFoot.Parent := Self;
  FFoot.Align := alBottom;
  FFoot.SetBounds(0, 0, ClientWidth, S(60));
  FFoot.BevelOuter := bvNone;
  FFoot.Color := ClrSoft;
  FFoot.ParentColor := False;
  ln := TPanel.Create(Self);
  ln.Parent := FFoot;
  ln.Align := alTop;
  ln.Height := 1;
  ln.BevelOuter := bvNone;
  ln.Color := ClrLine;
  ln.ParentColor := False;
  FClose := TTdkButton.Create(Self);
  FClose.Parent := FFoot;
  FClose.Kind := bkPrimary;
  FClose.Upper := True;
  FClose.Caption := _('Đóng');
  FClose.SetBounds(ClientWidth - S(24) - S(110), S(12), S(110), S(36));
  FClose.OnClick := @CloseClick;
  FFoot.OnResize := @FootResize;
  KeyPreview := True;
end;

procedure TShellDlg.CloseClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TShellDlg.FootResize(Sender: TObject);
begin
  FClose.Left := FFoot.ClientWidth - FClose.Width - S(24);
end;

function TShellDlg.FootBtn(const Cap, AIcon: string; X: Integer; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := FFoot;
  Result.Caption := Cap;
  Result.Icon := AIcon;
  Result.Height := S(36);
  Result.FitWidth;
  Result.SetBounds(X, S(12), Result.Width, S(36));
  Result.OnClick := Ev;
end;

{ ───────── Cài đặt ───────── }

type
  TSettingsForm = class(TShellDlg)
  private
    FNav: TPanel;
    FNavBtn: array[0..3] of TTdkButton;
    FPages: array[0..3] of TScrollBox;
    FCur: TScrollBox;
    FY, FW: Integer;
    FOnCheck, FOnRelaunch: TNotifyEvent;
    CLang, CZoom: TComboBox;
    XPromo, XUpd: TCheckBox;
    LblTools, LblPro, LblClean, LblTmp: TLabel;
    LblLink: array of TLabel;
    LnkMove, LnkAbout: array of TTdkButton;
    LblBrowser: TLabel;                       // Ứng dụng liên kết › Trình duyệt (extension tKit tinsoftware – tkit_browser)   // Di chuyển… chỉ hiện khi app đã có; ẩn thì Giới thiệu dời sang trái
    FLoading: Boolean;
    procedure NavClick(Sender: TObject);
    procedure ShowPage(I: Integer);
    procedure NewPage(I: Integer; const Cap, AIcon: string);
    procedure EndPage;
    procedure Sec(const Cap: string);
    function Note(const Txt: string; Clr: TColor = clDefault): TLabel;
    function Btn(const Cap, AIcon: string; K: TBtnKind; X: Integer; Ev: TNotifyEvent): TTdkButton;
    function Combo(const Cap: string; const Items: array of string): TComboBox;
    function Check(const Cap: string): TCheckBox;
    procedure LangChange(Sender: TObject);
    procedure ZoomChange(Sender: TObject);
    procedure PromoChange(Sender: TObject);
    procedure UpdChange(Sender: TObject);
    procedure DataClick(Sender: TObject);
    procedure ToolsDirClick(Sender: TObject);
    procedure TempClick(Sender: TObject);
    procedure LinkClick(Sender: TObject);
    procedure ProClick(Sender: TObject);
    procedure BuyClick(Sender: TObject);
    procedure InstOpenClick(Sender: TObject);
    procedure InstMoveClick(Sender: TObject);
    procedure CheckClick(Sender: TObject);
    procedure CleanClick(Sender: TObject);
    procedure RefreshTools;
    procedure RefreshLinks;
    procedure RefreshBrowser;
    procedure BrowserConnectClick(Sender: TObject);
    procedure BrowserRemoveClick(Sender: TObject);
    procedure RefreshClean;
    procedure AskRelaunch;
  public
    constructor CreateDlg(AOwner: TComponent; OnCheck, OnRelaunch: TNotifyEvent);
  end;

constructor TSettingsForm.CreateDlg(AOwner: TComponent; OnCheck, OnRelaunch: TNotifyEvent);
const
  PAGE_ICONS: array[0..3] of string = ('sliders-horizontal', 'wrench', 'link', 'badge-check');
var
  i: Integer;
  b: TTdkButton;
  ka: TKitAction;
begin
  inherited CreateShell(AOwner, _('Cài đặt') + ' – ' + AppName, _('Cài đặt'), S(960));
  FOnCheck := OnCheck;
  FOnRelaunch := OnRelaunch;
  FLoading := True;
  FNav := TPanel.Create(Self);
  FNav.Parent := Self;
  FNav.Align := alLeft;
  FNav.Width := S(220);
  FNav.BevelOuter := bvNone;
  FNav.Color := ClrSoft;
  FNav.ParentColor := False;
  FW := ClientWidth - FNav.Width - S(48) - S(16);

  // ── Chung
  NewPage(SP_GENERAL, _('Chung'), PAGE_ICONS[0]);
  Sec(_('Ngôn ngữ & giao diện'));
  CLang := Combo(_('Ngôn ngữ'), [_('Theo hệ thống'), 'Tiếng Việt', 'English']);   {noi18n}
  case CfgLang of
    'vi': CLang.ItemIndex := 1;
    'en': CLang.ItemIndex := 2;
  else
    CLang.ItemIndex := 0;
  end;
  CLang.OnChange := @LangChange;
  CZoom := Combo(_('Cỡ chữ & giao diện'), []);
  for i := 0 to High(UI_ZOOMS) do
  begin
    CZoom.Items.Add(IntToStr(UI_ZOOMS[i]) + '%');
    if UI_ZOOMS[i] = CfgZoom then
      CZoom.ItemIndex := i;
  end;
  CZoom.OnChange := @ZoomChange;
  Note(_('Đổi nhanh bằng nút trên thanh đầu. Áp dụng ngay, không cần mở lại app.'), ClrMuted);
  XPromo := Check(_('Hiện ô giới thiệu app tinsoftware ở thanh trạng thái'));
  XPromo.Checked := not CfgPromoHidden;
  XPromo.OnChange := @PromoChange;
  Sec(_('Dữ liệu'));
  Note(_('Dữ liệu lưu tại: ') + DataDir + IfThen(IsPortable, _('  (portable – cạnh file exe)'), ''), ClrMuted);
  b := Btn(_('Mở thư mục dữ liệu'), 'folder-open', bkLight, S(24), @DataClick);
  LblTmp := TLabel.Create(Self);
  LblTmp.Parent := FCur;
  LblTmp.ShowAccelChar := False;
  LblTmp.Font.Color := ClrMuted;
  Btn(_('Dọn file tạm'), 'trash-2', bkLight, b.Left + b.Width + S(10), @TempClick);
  Inc(FY, S(48));
  EndPage;

  // ── Công cụ
  NewPage(SP_TOOLS, _('Công cụ'), PAGE_ICONS[1]);
  Sec(_('Công cụ xử lý (tự tải khi cần)'));
  Note(_('tDesKit dùng các công cụ mã nguồn mở chạy ngay trên máy. App tự tải ffmpeg (quay màn hình, nén và giải mã hình Remote Desktop) lần đầu cần dùng.'),
    ClrText);
  LblTools := Note('', ClrText);
  LblTools.Height := S(110);
  Inc(FY, S(90));
  Btn(_('Mở thư mục công cụ'), 'folder-open', bkLight, S(24), @ToolsDirClick);
  Inc(FY, S(48));
  Note(_('Linux: cài ffmpeg bằng trình quản lý gói (VD: sudo apt install ffmpeg). Windows / macOS: app tự tải lần đầu cần dùng.'),
    ClrMuted);
  RefreshTools;
  EndPage;

  // ── Ứng dụng liên kết (tKit Link – skill tkit-link mục 6a: chữ & biểu tượng lấy từ tkit_link)
  NewPage(SP_LINK, KitLinkTitle, PAGE_ICONS[2]);
  Sec(KitLinkTitle);
  Note(KitLinkIntro, ClrText);
  SetLength(LblLink, Length(KIT_APPS));
  SetLength(LnkMove, Length(KIT_APPS));
  SetLength(LnkAbout, Length(KIT_APPS));
  for i := 0 to High(KIT_APPS) do
  begin
    LblLink[i] := nil;
    LnkMove[i] := nil;
    LnkAbout[i] := nil;
    if KIT_APPS[i].Key = 'tdk' then   // chính app này: di chuyển ở Bản quyền & cập nhật  {noi18n}
      Continue;
    Sec(KIT_APPS[i].Name);
    Note(KitAppDesc(KIT_APPS[i].Key), ClrText);
    LblLink[i] := Note(' ', ClrMuted);
    LblLink[i].Height := S(36);   // đường dẫn dài xuống dòng 2
    Inc(FY, S(16));
    b := nil;
    for ka := Low(TKitAction) to High(TKitAction) do
    begin
      if b = nil then
        b := Btn(KitActionCaption(ka), KIT_ACTION_ICON[ka], bkPrimary, S(24), @LinkClick)
      else
        b := Btn(KitActionCaption(ka), KIT_ACTION_ICON[ka], bkLight, b.Left + b.Width + S(10), @LinkClick);
      b.Tag := i * 10 + Ord(ka);
      if ka = kaMove then
        LnkMove[i] := b
      else if ka = kaAbout then
        LnkAbout[i] := b;
    end;
    Inc(FY, S(48));
  end;
  RefreshLinks;
  { extension trình duyệt tKit tinsoftware (Native Messaging – tkit_browser, giống hệt mọi app tKit; skill tkit-link mục 7d) }
  Sec(_('Trình duyệt – extension tKit tinsoftware'));
  Note(_('Kết nối để extension tKit tinsoftware (Chrome, Edge, Brave, Cốc Cốc, Firefox) gọi được tDesKit trên máy này.') + ' ' +
    _('Chuột phải lên IP / tên máy / ID › Kết nối bằng tDesKit (chỉ điền sẵn địa chỉ – bạn tự bấm Kết nối), mở tRemote / tRecord / tShare, tìm máy tDesKit trong mạng.') + ' ' +
    _('Extension không tự kết nối, không bật nhận điều khiển, không đọc mật khẩu.'),
    ClrText);
  LblBrowser := Note(' ', ClrMuted);
  LblBrowser.Height := S(22);
  b := Btn(_('Kết nối trình duyệt'), 'link', bkPrimary, S(24), @BrowserConnectClick);
  Btn(_('Gỡ kết nối'), 'unplug', bkLight, b.Left + b.Width + S(10), @BrowserRemoveClick);
  Inc(FY, S(48));
  RefreshBrowser;
  EndPage;

  // ── Bản quyền & cập nhật
  NewPage(SP_PRO, _('Bản quyền & cập nhật'), PAGE_ICONS[3]);
  Sec(_('Bản quyền Pro'));
  LblPro := Note(ProSettingsText, ClrText);
  LblPro.Height := S(44);
  Inc(FY, S(20));
  b := Btn(_('Kích hoạt Pro…'), 'key-round', bkPrimary, S(24), @ProClick);
  Btn(_('Mua bản quyền'), 'shopping-cart', bkLight, b.Left + b.Width + S(10), @BuyClick);
  Inc(FY, S(48));
  Note(_('Tính năng PRO:') + ' ' + ProFeatureList + '. ' +
    _('Máy không có Internet: Kích hoạt Pro hiện "Mã máy này" – lấy mã cho máy đó ở tbox.tinsoftware.net/activate bằng điện thoại hoặc máy khác.'),
    ClrMuted);
  Sec(_('Cập nhật tDesKit'));
  XUpd := Check(_('Tự kiểm tra bản mới khi mở app (tối đa 1 lần / ngày)'));
  XUpd.Checked := UpdateAutoCheck;
  XUpd.OnChange := @UpdChange;
  Note(Format(_('Đang dùng bản %s. Bản mới lấy từ trang phát hành chính thức (GitHub Releases), có kiểm tra mã SHA-256 trước khi cài.'),
    [AppVersion]), ClrMuted);
  Btn(_('Kiểm tra bản mới'), 'cloud-download', bkLight, S(24), @CheckClick);
  Inc(FY, S(48));
  // Chuẩn tKit 12/2026: Thư mục cài · Mở thư mục · Di chuyển… (skill tkit-link mục 6c)
  Note(_('Thư mục cài') + ': ' + InstallDirNow, ClrText);
  Inc(FY, S(4));
  b := Btn(_('Mở thư mục'), 'folder-open', bkLight, S(24), @InstOpenClick);
  if CanMoveInstall then
    Btn(_('Di chuyển…'), 'folder-input', bkLight, b.Left + b.Width + S(10), @InstMoveClick);
  Inc(FY, S(48));
  Btn(_('Dọn dẹp bản cũ'), 'trash-2', bkLight, S(24), @CleanClick);
  LblClean := TLabel.Create(Self);
  LblClean.Parent := FCur;
  LblClean.ShowAccelChar := False;
  LblClean.AutoSize := False;
  LblClean.WordWrap := True;
  LblClean.Font.Color := ClrMuted;
  LblClean.SetBounds(S(24) + S(190), FY + S(8), FW - S(190), S(40));
  RefreshClean;
  Inc(FY, S(52));
  EndPage;

  for i := 0 to 3 do
    FNavBtn[i].Tag := i;
  ClientHeight := Min(S(640), Screen.WorkAreaHeight * 85 div 100 - S(40));
  FLoading := False;
end;

procedure TSettingsForm.NewPage(I: Integer; const Cap, AIcon: string);
var
  b: TTdkButton;
begin
  b := TTdkButton.Create(Self);
  b.Parent := FNav;
  b.Kind := bkGhost;
  b.Caption := Cap;
  b.Icon := AIcon;
  b.SetBounds(S(10), S(14) + I * S(44), FNav.Width - S(20), S(38));
  b.OnClick := @NavClick;
  FNavBtn[I] := b;
  FCur := TScrollBox.Create(Self);
  FCur.Parent := Self;
  FCur.Align := alClient;
  FCur.BorderStyle := bsNone;
  FCur.Color := clWhite;
  FCur.HorzScrollBar.Visible := False;
  FCur.VertScrollBar.Tracking := True;
  FCur.VertScrollBar.Increment := S(24);
  FCur.Visible := False;
  FPages[I] := FCur;
  FY := S(8);
end;

procedure TSettingsForm.EndPage;
var
  p: TPanel;
begin
  // chừa đáy trang để cuộn hết
  p := TPanel.Create(Self);
  p.Parent := FCur;
  p.BevelOuter := bvNone;
  p.SetBounds(0, FY, 1, S(16));
end;

procedure TSettingsForm.Sec(const Cap: string);
var
  l: TLabel;
begin
  Inc(FY, S(12));
  l := TLabel.Create(Self);
  l.Parent := FCur;
  l.ShowAccelChar := False;
  l.Caption := Cap;
  l.Font.Name := UIFontHead;
  l.Font.Style := [fsBold];
  l.Font.Size := FS(11);
  l.Font.Color := ClrInk;
  l.SetBounds(S(24), FY, FW, S(24));
  Inc(FY, S(30));
end;

function TSettingsForm.Note(const Txt: string; Clr: TColor): TLabel;
var
  h: Integer;
begin
  Result := TLabel.Create(Self);
  Result.Parent := FCur;
  Result.ShowAccelChar := False;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := Txt;
  if Clr <> clDefault then
    Result.Font.Color := Clr
  else
    Result.Font.Color := ClrText;
  h := Max(S(20), WrapH(Txt, Result.Font, FW));
  Result.SetBounds(S(24), FY, FW, h);
  Inc(FY, h + S(6));
end;

function TSettingsForm.Btn(const Cap, AIcon: string; K: TBtnKind; X: Integer; Ev: TNotifyEvent): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := FCur;
  Result.Kind := K;
  Result.Caption := Cap;
  Result.Icon := AIcon;
  Result.Height := S(36);
  Result.FitWidth;
  Result.SetBounds(X, FY, Result.Width, S(36));
  Result.OnClick := Ev;
end;

function TSettingsForm.Combo(const Cap: string; const Items: array of string): TComboBox;
var
  l: TLabel;
  s_: string;
begin
  l := TLabel.Create(Self);
  l.Parent := FCur;
  l.ShowAccelChar := False;
  l.Caption := Cap;
  l.Font.Color := ClrText;
  l.SetBounds(S(24), FY + S(5), S(190), S(20));
  Result := TComboBox.Create(Self);
  Result.Parent := FCur;
  Result.Style := csDropDownList;
  for s_ in Items do
    Result.Items.Add(s_);
  Result.SetBounds(S(24) + S(200), FY, S(240), S(28));
  Inc(FY, S(38));
end;

function TSettingsForm.Check(const Cap: string): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := FCur;
  Result.Caption := Cap;
  Result.SetBounds(S(24), FY, FW, S(24));
  Inc(FY, S(30));
end;

procedure TSettingsForm.NavClick(Sender: TObject);
begin
  ShowPage(TComponent(Sender).Tag);
end;

procedure TSettingsForm.ShowPage(I: Integer);
var
  k: Integer;
begin
  I := EnsureRange(I, 0, 3);
  for k := 0 to 3 do
  begin
    FPages[k].Visible := k = I;
    if k = I then
      FNavBtn[k].Kind := bkPrimary
    else
      FNavBtn[k].Kind := bkGhost;
  end;
  if I = SP_TOOLS then
    RefreshTools
  else if I = SP_LINK then
    RefreshLinks;
end;

{ áp dụng ngay (không hỏi, không mở lại app): đóng hộp Cài đặt – cửa sổ chính dựng lại giao diện theo ngôn ngữ / cỡ chữ mới
  rồi mở lại Cài đặt }
procedure TSettingsForm.AskRelaunch;
begin
  if Assigned(FOnRelaunch) then
  begin
    ModalResult := mrOk;
    FOnRelaunch(Self);
  end;
end;

procedure TSettingsForm.LangChange(Sender: TObject);
begin
  if FLoading then
    Exit;
  case CLang.ItemIndex of
    1: SetCfgLang('vi');
    2: SetCfgLang('en');
  else
    SetCfgLang('auto');
  end;
  AskRelaunch;
end;

procedure TSettingsForm.ZoomChange(Sender: TObject);
begin
  if FLoading or (CZoom.ItemIndex < 0) then
    Exit;
  SetCfgZoom(UI_ZOOMS[CZoom.ItemIndex]);
  AskRelaunch;
end;

procedure TSettingsForm.PromoChange(Sender: TObject);
begin
  if not FLoading then
    SetCfgPromoHidden(not XPromo.Checked);
end;

procedure TSettingsForm.UpdChange(Sender: TObject);
begin
  if not FLoading then
    SetUpdateAutoCheck(XUpd.Checked);
end;

procedure TSettingsForm.DataClick(Sender: TObject);
begin
  ForceDirectories(DataDir);
  OpenInShell(DataDir);
end;

procedure TSettingsForm.ToolsDirClick(Sender: TObject);
begin
  ForceDirectories(ToolsDir);
  OpenInShell(ToolsDir);
end;

procedure TSettingsForm.TempClick(Sender: TObject);
begin
  CleanTemp;
  MessageDlg(AppName, _('Đã dọn file tạm.'), mtInformation, [mbOK], 0);
end;

procedure TSettingsForm.RefreshTools;

  function St(Ok: Boolean; const Path: string): string;
  begin
    if Ok then
      Result := _('có') + IfThen(Path <> '', ' – ' + Path, '')
    else
      Result := _('chưa có');
  end;

begin
  LblTools.Caption :=
    'ffmpeg: ' + St(FFmpegReady, FFmpegExe) + LineEnding +   {noi18n}
    'ffprobe: ' + St(FileExists(FFprobeExe), FFprobeExe) + LineEnding +   {noi18n}
    'ffplay: ' + St(FileExists(FFplayExe), FFplayExe);   {noi18n}
end;

procedure TSettingsForm.RefreshBrowser;
begin
  if LblBrowser <> nil then
    LblBrowser.Caption := KitBrowserSummary('tdk');   {noi18n}
end;

procedure TSettingsForm.BrowserConnectClick(Sender: TObject);
var
  msg: string;
  n: Integer;
begin
  n := KitBrowserInstallAll('tdk', BrowserCliExe, msg);   {noi18n}
  RefreshBrowser;
  if n > 0 then
    MessageDlg(AppName, Format(_('Đã kết nối %d trình duyệt. Cài extension tKit tinsoftware rồi bấm Làm mới trong extension.'), [n]) +
      LineEnding + LineEnding + Trim(msg), mtInformation, [mbOK], 0)
  else
    MessageDlg(AppName, Trim(msg), mtWarning, [mbOK], 0);
end;

procedure TSettingsForm.BrowserRemoveClick(Sender: TObject);
var
  b: TKitBrowser;
  m, all: string;
begin
  all := '';
  for b := Low(TKitBrowser) to High(TKitBrowser) do
    if KitBrowserState('tdk', b).Registered then   {noi18n}
    begin
      KitBrowserUninstall('tdk', b, m);   {noi18n}
      all := all + m + LineEnding;
    end;
  RefreshBrowser;
  MessageDlg(AppName, IfThen(all <> '', Trim(all), _('Chưa kết nối trình duyệt nào.')), mtInformation, [mbOK], 0);
end;

procedure TSettingsForm.RefreshLinks;
var
  i: Integer;
begin
  for i := 0 to High(LblLink) do
    if LblLink[i] <> nil then
    begin
      LblLink[i].Caption := KitStatusText(KIT_APPS[i].Key);
      LnkMove[i].Visible := KitInstalledDir(KIT_APPS[i].Key) <> '';
      if LnkMove[i].Visible then
        LnkAbout[i].Left := LnkMove[i].Left + LnkMove[i].Width + S(10)
      else
        LnkAbout[i].Left := LnkMove[i].Left;
    end;
end;

procedure TSettingsForm.RefreshClean;
var
  L: TStringList;
  n: Int64;
begin
  L := TStringList.Create;
  try
    n := UpdateLeftovers(L);
    if L.Count = 0 then
      LblClean.Caption := _('Không có bản cũ / file tạm của lần cập nhật trước.')
    else
      LblClean.Caption := Format(_('Bản cũ & file tạm của lần cập nhật trước: %d mục · %s MB (tự dọn khi mở app).'),
        [L.Count, FormatFloat('0.0', n / 1048576)]);
  finally
    L.Free;
  end;
end;

procedure TSettingsForm.LinkClick(Sender: TObject);
var
  k, a: Integer;
  f: TKitFound;
begin
  // Tag = chỉ số app × 10 + thao tác (0 mở · 1 cài / cài lại · 2 chọn đường dẫn · 3 di chuyển · 4 trang giới thiệu)
  k := TComponent(Sender).Tag div 10;
  a := TComponent(Sender).Tag mod 10;
  if (k < 0) or (k > High(KIT_APPS)) then
    Exit;
  case TKitAction(a) of
    kaOpen: KitOpenApp(KIT_APPS[k].Key, [], '');
    kaInstall: KitInstallDialog(KIT_APPS[k].Key, '', f);
    kaChoose: KitChooseExe(KIT_APPS[k].Key, f);
    kaMove: KitMoveDialog(KIT_APPS[k].Key);
    kaAbout: OpenURL(KIT_APPS[k].Page);
  end;
  RefreshLinks;
end;

procedure TSettingsForm.ProClick(Sender: TObject);
begin
  ShowProActivate(Self);
  LblPro.Caption := ProSettingsText;
end;

procedure TSettingsForm.BuyClick(Sender: TObject);
begin
  OpenURL(LICENSE_BUY_URL);
end;

procedure TSettingsForm.InstOpenClick(Sender: TObject);
begin
  OpenInShell(InstallDirNow);
end;

procedure TSettingsForm.InstMoveClick(Sender: TObject);
begin
  if MoveInstallDialog then
  begin
    ModalResult := mrClose;
    Application.MainForm.Close;   // bản ở chỗ mới đang chờ bản này thoát
  end;
end;

procedure TSettingsForm.CheckClick(Sender: TObject);
begin
  if Assigned(FOnCheck) then
    FOnCheck(Self);
end;

procedure TSettingsForm.CleanClick(Sender: TObject);
begin
  CleanUpdateLeftovers;
  RefreshClean;
end;

procedure ShowSettings(AOwner: TComponent; Page: Integer; OnCheckUpdate, OnRelaunch: TNotifyEvent);
var
  f: TSettingsForm;
begin
  f := TSettingsForm.CreateDlg(AOwner, OnCheckUpdate, OnRelaunch);
  try
    f.ShowPage(Page);
    f.ShowModal;
  finally
    f.Free;
  end;
end;

{ ───────── Giới thiệu (tGKIT mục 7 – thứ tự mục cố định) ───────── }

type
  TAboutForm = class(TShellDlg)
  private
    FOnUpdate, FOnGuide: TNotifyEvent;
    LblPro: TLabel;
    procedure UpdClick(Sender: TObject);
    procedure GuideClick(Sender: TObject);
    procedure LinkClick(Sender: TObject);
    procedure MailClick(Sender: TObject);
    procedure ProClick(Sender: TObject);
    procedure DonateClick(Sender: TObject);
    procedure CliGuideClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent);
  end;

constructor TAboutForm.CreateDlg(AOwner: TComponent);
var
  sb: TScrollBox;
  x, y, tw, y0: Integer;
  b: TTdkButton;
  box, bar: TShape;
  lbl: TLabel;

  function L(const Cap: string; Bold: Boolean; Clr: TColor; H: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    H := Max(H, WrapH(Cap, Result.Font, tw));
    Result.SetBounds(S(24), y, tw, H);
    Inc(y, H + S(4));
  end;

  function R(const Cap: string; Bold: Boolean; Clr: TColor; Click: TNotifyEvent): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    if Assigned(Click) then
    begin
      Result.Cursor := crHandPoint;
      Result.Font.Style := Result.Font.Style + [fsUnderline];
      Result.OnClick := Click;
    end;
    Result.AutoSize := False;
    Result.SetBounds(x, y, TextW(Cap, Result.Font) + S(10), S(22));
    Inc(x, Result.Width);
  end;

  procedure Sep;
  begin
    R(' · ', False, ClrMuted, nil);
  end;

  procedure Ico(const Name: string; C: Char);
  var
    im: TImage;
    pg: TPortableNetworkGraphic;
  begin
    im := TImage.Create(Self);
    im.Parent := sb;
    im.SetBounds(x, y + S(3), S(16), S(16));
    im.Stretch := True;
    pg := LoadIcon(Name, C, S(16));
    if pg <> nil then
      im.Picture.Assign(pg);
    Inc(x, S(24));
  end;

  procedure Gap;
  begin
    Inc(y, S(10));
  end;

begin
  inherited CreateShell(AOwner, _('Giới thiệu ') + AppName, '', S(640));   // tGKIT mục 7: bề rộng chuẩn S(640)
  BorderStyle := bsDialog;
  tw := ClientWidth - S(48) - S(16);
  b := FootBtn(_('Kiểm tra bản mới'), 'refresh-cw', S(24), @UpdClick);
  FootBtn(_('Kích hoạt Pro'), 'key-round', b.Left + b.Width + S(8), @ProClick);

  sb := TScrollBox.Create(Self);
  sb.Parent := Self;
  sb.Align := alClient;
  sb.BorderStyle := bsNone;
  sb.Color := clWhite;
  sb.HorzScrollBar.Visible := False;
  sb.VertScrollBar.Tracking := True;
  sb.VertScrollBar.Increment := S(24);

  y := S(14);
  L(_('Phiên bản ') + AppVersion + ' · ' + OSName, True, ClrInk, S(20));
  // tình trạng cập nhật (cùng màu nút phiên bản trên thanh đầu)
  case UpdState of
    usLatest: L(Format(_('Đang dùng bản mới nhất · kiểm tra lúc %s'), [UpdLastChecked]), False, ClrOk, S(20));
    usNew: L(Format(_('Có bản mới %s – bấm Kiểm tra bản mới để cập nhật.'), [UpdLatestKnown]), False, ClrWarn, S(20));
    usOld: L(UpdOldReason, False, ClrDanger, S(20));
  end;
  LblPro := L(ProStatusText, False, ClrPrimary, S(20));
  L(_('Bộ công cụ máy tính: tRemote điều khiển từ xa bằng ID trong mạng nội bộ hoặc qua Internet (mã hóa đầu cuối, không cần tài khoản), truyền tệp.') + ' ' +
    _('tShare trình chiếu, tTVKit màn hình chờ cho TV, tRecord quay màn hình chính xác từng pixel.'),
    False, ClrText, S(20));
  // khối tác giả + Ủng hộ (tGKIT mục 7 – Chuẩn tKit 12/2026): nền nhạt, viền, vạch màu thương hiệu bên trái; TShape tạo trước để nằm dưới chữ
  Inc(y, S(4));
  box := TShape.Create(Self);
  box.Parent := sb;
  box.Shape := stRoundRect;
  box.Brush.Color := ClrSoft;
  box.Pen.Color := ClrLine;
  bar := TShape.Create(Self);
  bar.Parent := sb;
  bar.Brush.Color := ClrPrimary;
  bar.Pen.Style := psClear;
  y0 := y;
  Inc(y, S(8));
  x := S(40);
  Ico('code-xml', 'B');
  R(_('Phát triển bởi ') + Developer, True, ClrInk, nil);
  Sep;
  R(StringReplace(DeveloperUrl, 'https://', '', []), False, ClrPrimary, @LinkClick);
  Sep;
  R(DeveloperEmail, False, ClrPrimary, @MailClick);
  Inc(y, S(26));
  // Ủng hộ: đúng một dòng – không số tài khoản trong app, không nút / hộp nhắc, không mở khoá tính năng
  x := S(40);
  Ico('heart', 'R');
  R(_('Thấy app hữu ích?'), False, ClrText, nil);
  R(_('Ủng hộ tinsoftware'), True, ClrPrimary, @DonateClick);
  lbl := R(_('(cà phê giúp code chạy nhanh hơn)'), False, ClrMuted, nil);
  if lbl.Left + lbl.Width > S(24) + tw - S(8) then
  begin
    Inc(y, S(22));
    lbl.SetBounds(S(40) + S(24), y, lbl.Width, lbl.Height);
  end;
  Inc(y, S(22) + S(8));
  box.SetBounds(S(24), y0, tw, y - y0);
  bar.SetBounds(S(24), y0 + S(6), S(3), y - y0 - S(12));
  Inc(y, S(10));
  // hướng dẫn: tiêu đề riêng, các link chung một dòng (tGKIT mục 7)
  L(_('Hướng dẫn'), True, ClrInk, S(20));
  x := S(24);
  Ico('book-open', 'D');
  R(_('Hướng dẫn sử dụng (F1)'), False, ClrPrimary, @GuideClick);
  Inc(x, S(20));
  Ico('square-terminal', 'D');
  R(_('Hướng dẫn dòng lệnh'), False, ClrPrimary, @CliGuideClick);
  Inc(y, S(24));
  Gap;
  L(_('Quyền riêng tư'), True, ClrInk, S(20));
  L(_(PrivacyNote), False, ClrText, S(20));
  L(_('Dữ liệu lưu tại: ') + DataDir + IfThen(IsPortable, _('  (portable – cạnh file exe)'), ''), False, ClrMuted, S(20));
  Gap;
  L(_('Bản quyền nội dung'), True, ClrInk, S(20));
  L(_(RightsNote), False, ClrWarn, S(20));
  Gap;
  L(_('Phím tắt'), True, ClrInk, S(20));
  L(_('F1 hướng dẫn · Ctrl+, cài đặt · Esc về màn hình chính · Ctrl+1…4 chuyển chế độ · trong phiên điều khiển: Ctrl+Alt+Enter bật / tắt toàn màn hình, F9 bắt đầu / dừng quay'),
    False, ClrText, S(20));
  Gap;
  L(_('Dòng lệnh: tDesKit-cli --help · Công cụ: ffmpeg, ffprobe, ffplay (tự tải khi cần).'), False,
    ClrMuted, S(18));
  L(_('Phông Chakra Petch, Exo 2 (SIL OFL) · biểu tượng Lucide (ISC) · FFmpeg (LGPL / GPL, chạy như chương trình riêng).'), False,
    ClrMuted, S(18));
  Inc(y, S(6));
  ClientHeight := Min(FHd.Height + y + FFoot.Height, Screen.WorkAreaHeight * 85 div 100 - S(40));
end;

procedure TAboutForm.UpdClick(Sender: TObject);
begin
  if Assigned(FOnUpdate) then
    FOnUpdate(Self);
end;

procedure TAboutForm.GuideClick(Sender: TObject);
begin
  if Assigned(FOnGuide) then
    FOnGuide(Self);
end;

procedure TAboutForm.LinkClick(Sender: TObject);
begin
  OpenURL(DeveloperUrl);
end;

procedure TAboutForm.MailClick(Sender: TObject);
begin
  OpenURL('mailto:' + DeveloperEmail + '?subject=' + AppName + '%20' + AppVersion);
end;

{ trang Liên hệ & Ủng hộ chung của tinsoftware – tài khoản soạn ở Quản trị › Giới thiệu, đổi không cần phát hành lại app }
procedure TAboutForm.DonateClick(Sender: TObject);
begin
  OpenURL(IfThen(CurLang = 'en', 'https://tinsoftware.net/en/about#lien-he', 'https://tinsoftware.net/gioi-thieu#lien-he'));  {noi18n}
end;

{ mục Dòng lệnh của Hướng dẫn sử dụng (docs/huong-dan-su-dung.md mục 7) }
procedure TAboutForm.CliGuideClick(Sender: TObject);
begin
  ShowGuide(gkUser, '7');
end;

procedure TAboutForm.ProClick(Sender: TObject);
begin
  ShowProActivate(Self);
  LblPro.Caption := ProStatusText;
end;

procedure ShowAbout(AOwner: TComponent; OnUpdate, OnGuide: TNotifyEvent);
var
  f: TAboutForm;
begin
  f := TAboutForm.CreateDlg(AOwner);
  f.FOnUpdate := OnUpdate;
  f.FOnGuide := OnGuide;
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

end.

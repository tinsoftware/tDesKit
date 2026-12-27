{ tDesKit – cửa sổ "Gia đình": nhắn lên TV (chữ, ảnh, một hay nhiều TV), giờ xem TV (hạn mức, giờ ngủ, khóa, việc nhà), quyền trên TV.
  Luật và số phút đã xem nằm trên TV (Family.kt, FamilyRules.kt kho tTVKit), PC chỉ hỏi và ra lệnh. Luồng nền TTvFam gửi lần lượt từng
  lệnh, 2 giây hỏi lại một lần; cửa sổ đọc bản chép theo bộ đếm giờ. Giờ xem TV có mã 4 số riêng của bố mẹ, khác mã PIN ghép TV. }
unit tdk_tvfamily;

{$mode objfpc}{$H+}

interface

{ Addr, Pin: như ô bên thẻ tTVKit (TV đã ghép thì Pin rỗng) }
procedure TvFamilyDialog(const Addr, Pin: string);

implementation

uses
  Classes, SysUtils, Math, StrUtils, DateUtils, Types, LCLType, LCLIntf, Controls, Forms, Graphics, ExtCtrls, StdCtrls, CheckLst, Dialogs, SyncObjs, fpjson, HTTPDefs,
  tdk_ui, tdk_field, tdk_i18n, tdk_brand, tdk_media, tdk_tvcore, tdk_tvadb, tdk_view, tdk_tv;

type
  TFamCmd = class
    Path, Body, Photo: string;
    More: TStringArray;        // các TV khác nhận cùng tin nhắn
  end;

  { TTvFam – việc nền }

  TTvFam = class(TThread)
  private
    FLock: TCriticalSection;
    FWake: TEvent;
    FCmds: TList;
    FState, FErr, FNote: string;
    FVer: Integer;
    FBusy, FNetErr: Boolean;
    Link: TTvLink;
    procedure Put(const AState, AErr, ANote: string);
    function Why(L: TTvLink; Code: Integer; const E: string): string;
    procedure RunCmd(C: TFamCmd);
  protected
    procedure Execute; override;
  public
    constructor Make(ALink: TTvLink);
    destructor Destroy; override;
    procedure Post(const Path, Body: string; const Photo: string = ''; const More: TStringArray = nil);
    procedure Snap(out Ver: Integer; out State, Err, Note: string);
    { còn lệnh chưa gửi xong: chưa lấy trạng thái đè lên các ô }
    function Busy: Boolean;
    procedure Drain(Ms: Integer);
    procedure Halt;
  end;

  TTvFamForm = class(TForm)
  private
    L: TTvFam;
    Tm: TTimer;
    St: TJSONObject;           // trạng thái mới nhất, nil = chưa nối được
    Ver: Integer;
    Fill, FreeDirty: Boolean;
    RuleAt: QWord;             // lúc sửa giờ xem gần nhất, 0 = đã gửi
    TvIp: string;
    Tabs: TSideTabs;
    Pages: array[0..2] of TScrollBox;
    Bot: TPanel;
    LState: TLabel;
    BtnClose: TTdkButton;
    PgW, PgH: Integer;
    // nhắn lên TV
    CMsg, CImp: TCheckBox;
    EFrom, EPhoto: TEdit;
    MText: TMemo;
    NSec: TTdkSpin;
    RAfter: array[0..2] of TRadioButton;
    LstMsg: TListBox;
    MsgIds: array of Integer;
    LstTv: TCheckListBox;
    TvAddrs: TStringArray;
    BtnSend, BtnPic: TTdkButton;
    // giờ xem
    PLock, PMain, PAsk: TPanel;
    EPin: TEdit;
    CTime, CBed, CGuard: TCheckBox;
    LNow, LApp, LAsk, LNeed: TLabel;
    BtnParent, BtnLock: TTdkButton;
    NWork, NRest, NEvery, NOff, NAsks: TTdkSpin;
    EBedA, EBedB, ELock: TEdit;
    MChores: TMemo;
    // quyền, mã, app không tính giờ
    LstFree: TCheckListBox;
    FreeIds: TStringArray;
    FreeKey: string;
    LPerm, LPinCap: TLabel;
    ENew: TEdit;
    BtnAllow, BtnForget: TTdkButton;
    // việc ADB
    Adb: TTvFamilyAdb;
    W: TWorker;
    Forgetting, Closing: Boolean;
    AdbNote: string;
    AdbBad: Boolean;
    function Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Bold: Boolean = False; Pt: Integer = 10): TLabel;
    function Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent; X, Y: Integer): TTdkButton;
    function Edt(B: TWinControl; const Cap: string; X, Y, AW, Max: Integer; Ev: TNotifyEvent): TEdit;
    function Spn(B: TWinControl; const Cap: string; X, Y, AW, Lo, Hi, Step: Integer; Ev: TNotifyEvent): TTdkSpin;
    function Chk(B: TWinControl; const Cap: string; X, Y, AW: Integer; Ev: TNotifyEvent): TCheckBox;
    procedure Head(I: Integer; const T: string);
    procedure BuildMsg(B: TWinControl);
    procedure BuildTime(B: TWinControl);
    procedure BuildMore(B: TWinControl);
    procedure Op(const AOp: string; const A: array of const);
    procedure FitState;
    procedure Say;
    procedure TabChange(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure Refresh_;
    procedure FillMsgs;
    procedure FillRules;
    procedure FillFree;
    procedure MsgOnClick(Sender: TObject);
    procedure QuickClick(Sender: TObject);
    procedure PicClick(Sender: TObject);
    procedure SendClick(Sender: TObject);
    procedure MsgOpClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure PinKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TimeOnClick(Sender: TObject);
    procedure GrantClick(Sender: TObject);
    procedure ParentClick(Sender: TObject);
    procedure LockClick(Sender: TObject);
    procedure AnswerClick(Sender: TObject);
    procedure RuleEdit(Sender: TObject);
    procedure SendRules;
    procedure SetPinClick(Sender: TObject);
    procedure TestClick(Sender: TObject);
    procedure ResetClick(Sender: TObject);
    procedure OffClick(Sender: TObject);
    procedure AdbClick(Sender: TObject);
    procedure WorkAllow;
    procedure WorkForget;
    procedure AdbTick;
    procedure CloseClick(Sender: TObject);
    procedure KeyDown_(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure QueryClose_(Sender: TObject; var CanClose: Boolean);
  public
    constructor Make(ALink: TTvLink);
    destructor Destroy; override;
  end;

const
  DOT = ' · ';
  HAVE = '✓ ';
  LACK = '✗ ';
  AFTERS: array[0..2] of string = ('', 'home', 'off');

{ ───────── TTvFam ───────── }

constructor TTvFam.Make(ALink: TTvLink);
begin
  Link := ALink;
  FLock := TCriticalSection.Create;
  FWake := TEvent.Create(nil, False, False, '');
  FCmds := TList.Create;
  inherited Create(False);
end;

destructor TTvFam.Destroy;
var
  i: Integer;
begin
  inherited Destroy;
  for i := 0 to FCmds.Count - 1 do
    TFamCmd(FCmds[i]).Free;
  FCmds.Free;
  FWake.Free;
  FLock.Free;
end;

procedure TTvFam.Drain(Ms: Integer);
var
  t: QWord;
begin
  t := GetTickCount64;
  while Busy and (GetTickCount64 - t < QWord(Ms)) do
    Sleep(20);
end;

procedure TTvFam.Halt;
begin
  Terminate;
  Link.Cancel;
  FWake.SetEvent;
end;

function TTvFam.Busy: Boolean;
begin
  FLock.Enter;
  Result := FBusy or (FCmds.Count > 0);
  FLock.Leave;
end;

{ AState = '' giữ trạng thái cũ }
procedure TTvFam.Put(const AState, AErr, ANote: string);
begin
  FLock.Enter;
  try
    if (AState <> '') and (AState <> FState) or (AErr <> FErr) or (ANote <> FNote) then
      Inc(FVer);
    if AState <> '' then
      FState := AState;
    FErr := AErr;
    FNote := ANote;
  finally
    FLock.Leave;
  end;
end;

procedure TTvFam.Post(const Path, Body: string; const Photo: string; const More: TStringArray);
var
  c: TFamCmd;
begin
  c := TFamCmd.Create;
  c.Path := Path;
  c.Body := Body;
  c.Photo := Photo;
  c.More := Copy(More);
  FLock.Enter;
  try
    FCmds.Add(c);
  finally
    FLock.Leave;
  end;
  FWake.SetEvent;
end;

procedure TTvFam.Snap(out Ver: Integer; out State, Err, Note: string);
begin
  FLock.Enter;
  try
    Ver := FVer;
    State := FState;
    Err := FErr;
    Note := FNote;
    UniqueString(State);
    UniqueString(Err);
    UniqueString(Note);
  finally
    FLock.Leave;
  end;
end;

function TTvFam.Why(L: TTvLink; Code: Integer; const E: string): string;
begin
  Result := E;
  case L.ErrName of
    'overlay': Result := _('TV chưa cho tDesKit hiện trên ứng dụng khác. Mở thẻ Quyền và mã, bấm Cấp quyền cho TV.');
    'msgoff': Result := _('TV chưa bật nhận tin nhắn.');
    'nopin': Result := _('Đặt mã của bố mẹ trước, trong thẻ Quyền và mã.');
    'timeoff': Result := _('Bật đếm giờ xem TV trước.');
    'famPin': Result := _('Mã của bố mẹ chưa đúng.');
    'wait': Result := _('Nhập sai mã nhiều lần. Đợi 5 phút rồi thử lại.');
    'family': Result := _('Mã của bố mẹ đã đổi. Nhập lại mã mới.');
  else
    if Code = 404 then
      Result := _('App trên TV là bản cũ, chưa có phần Gia đình. Đóng cửa sổ này rồi bấm Cập nhật app TV.')
    else if Code = 415 then
      Result := _('TV không đọc được ảnh này. Chọn ảnh JPG hoặc PNG khác.');
  end;
end;

procedure TTvFam.RunCmd(C: TFamCmd);
var
  o: TJSONObject;
  f: TStream;
  k: TTvLink;
  code, i, ok: Integer;
  e, all, note, st_: string;

  function One(L: TTvLink): Boolean;
  begin
    if f <> nil then
      f.Position := 0;
    Result := L.AskRaw('POST', C.Path, f, o, code, e);
  end;

begin
  f := nil;
  all := '';
  note := '';
  st_ := '';
  ok := 0;
  try
    if C.Photo <> '' then
      f := TFileStream.Create(C.Photo, fmOpenRead or fmShareDenyNone)
    else if C.Body <> '' then
      f := TStringStream.Create(C.Body);
    if One(Link) then
    try
      Inc(ok);
      if o.Get('key', '') <> '' then
      begin
        Link.SetFam(o.Get('key', ''));
        o.Delete('key');
      end;
      st_ := o.AsJSON;
    finally
      o.Free;
    end
    else
      all := Why(Link, code, e);
    for i := 0 to High(C.More) do
    begin
      if Terminated then
        Break;
      k := TTvLink.Create;
      try
        if k.SetTarget(C.More[i], '', e) and One(k) then
        begin
          Inc(ok);
          o.Free;
        end
        else
          all := all + IfThen(all <> '', LineEnding) + C.More[i] + ': ' + Why(k, code, e);
      finally
        k.Free;
      end;
    end;
    if StartsStr('/api/family/msg', C.Path) and (ok > 0) then
      note := IfThen(ok = 1, _('Đã gửi lên TV.'), Format(_('Đã gửi lên %d TV.'), [ok]));
    Put(st_, all, note);
  finally
    f.Free;
    if C.Photo <> '' then
      DeleteFile(C.Photo);
  end;
end;

procedure TTvFam.Execute;
var
  c: TFamCmd;
  o: TJSONObject;
  code: Integer;
  e: string;
begin
  while not Terminated do
  try
    c := nil;
    FLock.Enter;
    try
      if FCmds.Count > 0 then
      begin
        c := TFamCmd(FCmds[0]);
        FCmds.Delete(0);
      end;
      FBusy := c <> nil;
    finally
      FLock.Leave;
    end;
    if c <> nil then
    begin
      try
        RunCmd(c);
      finally
        c.Free;
      end;
      Continue;
    end;
    if Link.AskJson('GET', '/api/family', '', o, code, e) then
    try
      // lỗi của lệnh vừa bấm thì giữ lại cho người dùng đọc, chỉ xóa lỗi mất kết nối
      Put(o.AsJSON, IfThen(FNetErr, '', FErr), FNote);
      FNetErr := False;
    finally
      o.Free;
    end
    else if not Terminated then
    begin
      FNetErr := True;
      Put('', Why(Link, code, e), '');
    end;
    if not Busy then
      FWake.WaitFor(2000);
  except
    on x: Exception do
    begin
      Put('', x.Message, '');
      FWake.WaitFor(2000);
    end;
  end;
end;

{ ───────── cửa sổ ───────── }

{ 95 phút → "1 giờ 35 phút" }
function Span(Min_: Integer): string;
begin
  if Min_ < 60 then
    Exit(Format(_('%d phút'), [Min_]));
  Result := Format(_('%d giờ'), [Min_ div 60]);
  if Min_ mod 60 > 0 then
    Result := Result + ' ' + Format(_('%d phút'), [Min_ mod 60]);
end;

{ "9:5" → "09:05"; '' = sai }
function ClockOf(const A: string): string;
var
  p, h, m: Integer;
begin
  Result := '';
  p := Pos(':', A);
  if (p > 1) and TryStrToInt(Trim(Copy(A, 1, p - 1)), h) and TryStrToInt(Trim(Copy(A, p + 1, 9)), m) and InRange(h, 0, 23) and InRange(m, 0, 59) then
    Result := Format('%.2d:%.2d', [h, m]);
end;

function TTvFamForm.Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Bold: Boolean; Pt: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := B;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.ShowAccelChar := False;
  Result.Caption := A;
  Result.Font.Color := Col;
  Result.Font.Size := FS(Pt);
  if Bold then
    Result.Font.Style := [fsBold];
  Result.SetBounds(X, Y, AW, H);
end;

function TTvFamForm.Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent; X, Y: Integer): TTdkButton;
begin
  Result := TTdkButton.Create(Self);
  Result.Parent := B;
  Result.Kind := K;
  Result.Icon := AIcon;
  Result.Caption := A;
  Result.OnClick := Ev;
  Result.FitWidth;
  Result.SetBounds(X, Y, Result.Width, Result.Height);
end;

function TTvFamForm.Edt(B: TWinControl; const Cap: string; X, Y, AW, Max: Integer; Ev: TNotifyEvent): TEdit;
begin
  Lab(B, Cap, X, Y, AW, S(20), ClrText);
  Result := TEdit.Create(Self);
  Result.Parent := B;
  Result.MaxLength := Max;
  Result.SetBounds(X, Y + S(20), AW, S(34));
  Result.OnChange := Ev;
end;

function TTvFamForm.Spn(B: TWinControl; const Cap: string; X, Y, AW, Lo, Hi, Step: Integer; Ev: TNotifyEvent): TTdkSpin;
begin
  Lab(B, Cap, X, Y, AW, S(20), ClrText);
  Result := TTdkSpin.Create(Self);
  Result.Parent := B;
  Result.MinValue := Lo;
  Result.MaxValue := Hi;
  Result.Increment := Step;
  Result.SetBounds(X, Y + S(20), AW, S(34));
  Result.OnChange := Ev;
end;

function TTvFamForm.Chk(B: TWinControl; const Cap: string; X, Y, AW: Integer; Ev: TNotifyEvent): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := B;
  Result.Caption := Cap;
  Result.SetBounds(X, Y, AW, S(26));
  Result.OnChange := Ev;
end;

procedure TTvFamForm.Head(I: Integer; const T: string);
begin
  Lab(Pages[I], T, S(16), S(9), PgW - S(32), S(36), ClrInk, True, 13).Font.Name := UIFontHead;
end;

procedure TTvFamForm.BuildMsg(B: TWinControl);
var
  q: TStringArray;
  z: TStringList;
  cap, a: string;
  w2, x2, x, y, h: Integer;
  k: TTdkButton;
begin
  w2 := (PgW - S(48)) div 2;
  x2 := S(32) + w2;
  CMsg := Chk(B, _('TV nhận tin nhắn khi đang mở app khác'), S(16), S(48), PgW - S(32), @MsgOnClick);
  EFrom := Edt(B, _('Người gửi'), S(16), S(84), w2, 40, nil);
  EFrom.Text := _('Bố mẹ');
  q := [_('Ra ăn cơm'), _('Làm bài tập'), _('Đi ngủ'), _('Bố mẹ sắp về'), _('Tắt TV nhé')];
  x := S(16);
  y := S(148);
  for cap in q do
  begin
    k := Btn(B, cap, '', bkLight, @QuickClick, x, y);
    if (x > S(16)) and (x + k.Width > S(16) + w2) then
    begin
      x := S(16);
      y := y + k.Height + S(6);
      k.SetBounds(x, y, k.Width, k.Height);
    end;
    x := x + k.Width + S(6);
    h := k.Height;
  end;
  y := y + h + S(8);
  Lab(B, _('Lời nhắn'), S(16), y, w2, S(20), ClrText);
  MText := TMemo.Create(Self);
  MText.Parent := B;
  MText.MaxLength := 300;
  MText.ScrollBars := ssAutoVertical;
  MText.SetBounds(S(16), y + S(20), w2, S(72));
  y := y + S(100);
  BtnPic := Btn(B, _('Chọn ảnh'), 'image', bkLight, @PicClick, S(16), y);
  EPhoto := TEdit.Create(Self);
  EPhoto.Parent := B;
  EPhoto.SetBounds(S(24) + BtnPic.Width, y, w2 - BtnPic.Width - S(8), BtnPic.Height);
  EPhoto.TextHint := _('Không kèm ảnh');
  y := y + S(42);
  NSec := Spn(B, _('Hiện trong (giây)'), S(16), y, S(130), 5, 600, 15, nil);
  NSec.Value := 30;
  for h := 0 to 2 do
  begin
    RAfter[h] := TRadioButton.Create(Self);
    RAfter[h].Parent := B;
    RAfter[h].Caption := specialize IfThen<string>(h = 0, _('Xem tiếp'), specialize IfThen<string>(h = 1, _('Dừng phim, về màn hình chính'), _('Dừng phim, tắt màn hình')));
    RAfter[h].SetBounds(S(160), y + h * S(24), w2 - S(144), S(24));
  end;
  RAfter[0].Checked := True;
  y := y + S(76);
  CImp := Chk(B, _('Quan trọng: viền vàng, chuông to, tạm dừng phim'), S(16), y, w2, nil);
  y := y + S(32);
  BtnSend := Btn(B, _('Gửi lên TV'), 'send', bkPrimary, @SendClick, S(16), y);
  BtnSend.SetBounds(S(16), y, w2, S(40));

  // cột phải: tin đã gửi; có nhiều TV đã ghép thì thêm danh sách chọn
  z := TStringList.Create;
  try
    LoadTvList(z);
    TvAddrs := nil;
    LstTv := TCheckListBox.Create(Self);
    LstTv.Parent := B;
    LstTv.BorderStyle := bsNone;
    for cap in z do
    begin
      a := Copy(cap, 1, Pos(#9, cap + #9) - 1);
      // chỉ TV đã ghép và không phải TV đang chọn
      if (a = '') or SameText(Copy(a, 1, Pos(':', a + ':') - 1), TvIp) or not L.Link.Paired(a) then
        Continue;
      Insert(a, TvAddrs, Length(TvAddrs));
      LstTv.Items.Add(IfThen(Length(cap) > Length(a) + 1, Copy(cap, Length(a) + 2, 80) + DOT) + a);
    end;
  finally
    z.Free;
  end;
  h := PgH - S(84) - S(58);
  if TvAddrs = nil then
    LstTv.Visible := False
  else
  begin
    Lab(B, _('Gửi cùng lúc tới TV khác'), x2, PgH - S(150), w2, S(20), ClrText);
    LstTv.SetBounds(x2, PgH - S(130), w2, S(116));
    WrapBox(LstTv);
    h := h - S(146);
  end;
  Lab(B, _('Tin đã gửi'), x2, S(84), w2, S(20), ClrText);
  LstMsg := TListBox.Create(Self);
  LstMsg.Parent := B;
  LstMsg.SetBounds(x2, S(104), w2, h - S(20));
  WrapBox(LstMsg);
  y := S(84) + h + S(8);
  x := x2;
  k := Btn(B, _('Đóng trên TV'), 'x', bkLight, @MsgOpClick, x, y);
  k.Tag := 0;
  x := x + k.Width + S(6);
  k := Btn(B, _('Xóa'), 'trash-2', bkLight, @MsgOpClick, x, y);
  k.Tag := 1;
  x := x + k.Width + S(6);
  k := Btn(B, _('Xóa hết'), 'trash-2', bkLight, @MsgOpClick, x, y);
  k.Tag := 2;
end;

procedure TTvFamForm.BuildTime(B: TWinControl);
var
  w2, x2, x, w4: Integer;
  k: TTdkButton;

  function Pan(P: TWinControl; X, Y, AW, H: Integer): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Parent := P;
    Result.BevelOuter := bvNone;
    Result.Caption := '';
    Result.Color := clWhite;
    Result.SetBounds(X, Y, AW, H);
  end;

begin
  w2 := (PgW - S(48)) div 2;
  x2 := S(32) + w2;
  PLock := Pan(B, 0, S(46), PgW, S(200));
  Lab(PLock, _('Phần này có mã riêng của bố mẹ, khác với mã PIN đang hiện trên TV.'), S(16), S(4), PgW - S(32), S(24), ClrMuted);
  EPin := Edt(PLock, _('Mã của bố mẹ (4 số)'), S(16), S(38), S(200), 4, nil);
  EPin.PasswordChar := '*';
  EPin.OnKeyDown := @PinKey;
  Btn(PLock, _('Mở'), 'key-round', bkPrimary, @OpenClick, S(226), S(58));
  PLock.Visible := False;

  PMain := Pan(B, 0, S(46), PgW, PgH - S(46));
  CTime := Chk(PMain, _('Đếm và giới hạn giờ xem TV'), S(16), S(2), w2, @TimeOnClick);
  LNeed := Lab(PMain, '', x2, 0, w2, S(40), ClrDanger);
  LNow := Lab(PMain, '', S(16), S(38), PgW - S(32), S(26), ClrInk, True, 12);
  LApp := Lab(PMain, '', S(16), S(66), PgW - S(32), S(20), ClrMuted);
  x := S(16);
  k := Btn(PMain, _('Thêm 15 phút'), 'plus', bkPrimary, @GrantClick, x, S(92));
  k.Tag := 15;
  x := x + k.Width + S(6);
  k := Btn(PMain, _('Thêm 30 phút'), 'plus', bkLight, @GrantClick, x, S(92));
  k.Tag := 30;
  x := x + k.Width + S(6);
  BtnParent := Btn(PMain, _('Thôi, tính giờ lại'), 'eye', bkLight, @ParentClick, x, S(92));
  x := x + BtnParent.Width + S(6);
  BtnLock := Btn(PMain, _('Khóa TV ngay'), 'power', bkLight, @LockClick, x, S(92));
  PAsk := Pan(PMain, S(16), S(134), PgW - S(32), S(42));
  PAsk.Color := ClrSoft;
  k := Btn(PAsk, _('Chưa được'), 'x', bkLight, @AnswerClick, 0, S(4));
  k.Tag := 0;
  k.Left := PAsk.Width - S(6) - k.Width;
  x := k.Left;
  k := Btn(PAsk, _('Đồng ý'), 'check', bkPrimary, @AnswerClick, 0, S(4));
  k.Tag := 1;
  k.Left := x - S(6) - k.Width;
  LAsk := Lab(PAsk, '', S(10), S(4), k.Left - S(20), S(34), ClrInk, True);
  LAsk.Layout := tlCenter;
  PAsk.Visible := False;

  w4 := (w2 - S(12)) div 2;
  NWork := Spn(PMain, _('Thứ 2 – 6 (phút)'), S(16), S(186), w4, 0, 720, 15, @RuleEdit);
  NRest := Spn(PMain, _('Cuối tuần (phút)'), S(28) + w4, S(186), w4, 0, 720, 15, @RuleEdit);
  Lab(PMain, _('Mỗi ngày. 0 = không giới hạn.'), S(16), S(244), w2, S(20), ClrMuted);
  CBed := Chk(PMain, _('Khóa trong giờ ngủ'), S(16), S(270), w2, @RuleEdit);
  EBedA := Edt(PMain, _('Từ (giờ:phút)'), S(16), S(300), w4, 5, @RuleEdit);
  EBedB := Edt(PMain, _('Đến (giờ:phút)'), S(28) + w4, S(300), w4, 5, @RuleEdit);
  NEvery := Spn(PMain, _('Nhắc nghỉ mắt (phút)'), S(16), S(362), w4, 0, 120, 5, @RuleEdit);
  NOff := Spn(PMain, _('Khóa rồi tắt màn (phút)'), S(28) + w4, S(362), w4, 0, 60, 1, @RuleEdit);
  Lab(PMain, _('0 = không nhắc, không tắt màn hình.'), S(16), S(420), w2, S(20), ClrMuted);
  ELock := Edt(PMain, _('Câu trên màn khóa (trống = câu có sẵn)'), x2, S(186), w2, 160, @RuleEdit);
  Lab(PMain, _('Việc nhà đổi giờ xem, mỗi dòng một việc | số phút'), x2, S(246), w2, S(20), ClrText);
  MChores := TMemo.Create(Self);
  MChores.Parent := PMain;
  MChores.ScrollBars := ssAutoVertical;
  MChores.SetBounds(x2, S(266), w2, S(88));
  MChores.OnChange := @RuleEdit;
  NAsks := Spn(PMain, _('Con được xin thêm (lần / ngày)'), x2, S(362), w2, 0, 20, 1, @RuleEdit);
  CGuard := Chk(PMain, _('Hỏi mã khi vào Cài đặt của TV'), x2, S(420), w2, @RuleEdit);
end;

procedure TTvFamForm.BuildMore(B: TWinControl);
var
  w2, x2, x: Integer;
begin
  w2 := (PgW - S(48)) div 2;
  x2 := S(32) + w2;
  Lab(B, _('App không tính giờ'), S(16), S(50), w2, S(20), ClrText, True);
  Lab(B, _('Màn hình chính và tTVKit không bao giờ tính.'), S(16), S(72), w2, S(20), ClrMuted);
  LstFree := TCheckListBox.Create(Self);
  LstFree.Parent := B;
  LstFree.BorderStyle := bsNone;
  LstFree.SetBounds(S(16), S(96), w2, PgH - S(110));
  LstFree.OnClickCheck := @RuleEdit;
  WrapBox(LstFree);

  Lab(B, _('Quyền trên TV'), x2, S(50), w2, S(20), ClrText, True);
  LPerm := Lab(B, '', x2, S(74), w2, S(66), ClrText);
  BtnAllow := Btn(B, _('Cấp quyền cho TV'), 'shield-check', bkPrimary, @AdbClick, x2, S(144));
  Lab(B, _('TV cần bật Gỡ lỗi như lúc cài app. Lần đầu, TV hỏi thì chọn Cho phép.'), x2, S(184), w2, S(40), ClrMuted);
  LPinCap := Lab(B, _('Mã của bố mẹ (4 số)'), x2, S(236), w2, S(20), ClrText, True);
  ENew := TEdit.Create(Self);
  ENew.Parent := B;
  ENew.MaxLength := 4;
  ENew.PasswordChar := '*';
  ENew.SetBounds(x2, S(260), S(110), S(34));
  ENew.OnKeyDown := @PinKey;
  x := x2 + S(118);
  Btn(B, _('Lưu mã'), 'save', bkPrimary, @SetPinClick, x, S(260));
  BtnForget := Btn(B, _('Quên mã'), 'key-round', bkLight, @AdbClick, x2, S(300));
  Lab(B, _('Chưa đặt mã thì TV chỉ nhắc, không khóa. Quên mã: bấm Quên mã rồi đặt mã mới (TV cần bật Gỡ lỗi).'), x2, S(340), w2, S(54), ClrMuted);
  Btn(B, _('Thử màn khóa'), 'eye', bkLight, @TestClick, x2, S(400));
  Btn(B, _('Tính lại từ 0 hôm nay'), 'rotate-ccw', bkLight, @ResetClick, x2, S(438));
  Btn(B, _('Tắt Gia đình trên TV'), 'power', bkLight, @OffClick, x2, S(476));
end;

constructor TTvFamForm.Make(ALink: TTvLink);
var
  i: Integer;
begin
  inherited CreateNew(nil);
  Caption := AppName + ' – ' + _('Gia đình') + ' – ' + TvLabelOf(Copy(ALink.Base, 8, 200));   // TV nào đang điều khiển
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := Min(S(900), Screen.WorkAreaWidth - S(20));
  ClientHeight := Min(S(620), Screen.WorkAreaHeight - S(50));
  Font.Name := UIFontBody;
  Font.Size := FS(10);
  Color := clWhite;
  KeyPreview := True;
  OnKeyDown := @KeyDown_;
  OnCloseQuery := @QueryClose_;
  Ver := -1;
  TvIp := Copy(ALink.Base, 8, 200);
  TvIp := Copy(TvIp, 1, Pos(':', TvIp + ':') - 1);
  Adb := TTvFamilyAdb.Create;

  Bot := TPanel.Create(Self);
  Bot.Parent := Self;
  Bot.Align := alBottom;
  Bot.Height := S(56);
  Bot.BevelOuter := bvNone;
  Bot.Color := ClrSoft;
  BtnClose := Btn(Bot, _('Đóng'), '', bkLight, @CloseClick, 0, S(11));
  BtnClose.Left := ClientWidth - S(16) - BtnClose.Width;
  LState := Lab(Bot, _('Đang nối với TV…'), S(16), S(8), BtnClose.Left - S(28), S(40), ClrMuted);
  LState.Layout := tlCenter;

  Tabs := TSideTabs.Create(Self);
  Tabs.Parent := Self;
  Tabs.Add(_('Nhắn lên TV'), 'message-circle');
  Tabs.Add(_('Giờ xem TV'), 'clock');
  Tabs.Add(_('Quyền và mã'), 'shield-check');
  Tabs.SetBounds(0, 0, Tabs.NeedWidth(ClientHeight - Bot.Height), ClientHeight - Bot.Height);
  for i := 0 to High(Pages) do
  begin
    Pages[i] := TScrollBox.Create(Self);
    Pages[i].Parent := Self;
    Pages[i].BorderStyle := bsNone;
    Pages[i].VertScrollBar.Tracking := True;
    Pages[i].HorzScrollBar.Tracking := True;
    Pages[i].Color := clWhite;
    Pages[i].Visible := False;
    Pages[i].SetBounds(Tabs.Width, 0, ClientWidth - Tabs.Width, ClientHeight - Bot.Height);
  end;
  PgW := Pages[0].Width;
  PgH := Max(Pages[0].Height, S(530));
  if PgH > Pages[0].Height then
    PgW := PgW - S(18);
  PgW := Max(PgW, S(640));
  L := TTvFam.Make(ALink);
  Fill := True;
  Head(0, _('Nhắn lên TV'));
  Head(1, _('Giờ xem TV'));
  Head(2, _('Quyền và mã'));
  BuildMsg(Pages[0]);
  BuildTime(Pages[1]);
  BuildMore(Pages[2]);
  PMain.Visible := False;
  Fill := False;
  Tabs.OnChange := @TabChange;
  TabChange(nil);
  Tm := TTimer.Create(Self);
  Tm.Interval := 200;
  Tm.OnTimer := @Tick;
end;

destructor TTvFamForm.Destroy;
begin
  Tm.Enabled := False;
  if RuleAt <> 0 then
    SendRules;
  if St <> nil then
    L.Drain(4000);
  L.Halt;
  L.WaitFor;
  L.Free;
  Adb.Close;
  Adb.Free;
  St.Free;
  inherited Destroy;
end;

procedure TTvFamForm.Op(const AOp: string; const A: array of const);
var
  o: TJSONObject;
begin
  if Fill then
    Exit;
  AdbNote := '';
  o := TJSONObject.Create(A);
  try
    o.Add('op', AOp);
    L.Post('/api/family', o.AsJSON);
  finally
    o.Free;
  end;
end;

{ dòng trạng thái dài thì khung đáy cao thêm cho đủ chữ }
procedure TTvFamForm.FitState;
var
  r: TRect;
  i, h: Integer;
begin
  r := Rect(0, 0, LState.Width, 0);
  Canvas.Font := LState.Font;
  DrawText(Canvas.Handle, PChar(LState.Caption), Length(LState.Caption), r, DT_CALCRECT or DT_WORDBREAK or DT_NOPREFIX);
  h := Max(S(56), r.Bottom + S(20));
  LState.Height := h - S(16);
  if h = Bot.Height then
    Exit;
  ClientHeight := Min(ClientHeight + h - Bot.Height, Max(ClientHeight, Screen.WorkAreaHeight - S(40)));
  Bot.Height := h;
  Tabs.Height := ClientHeight - h;
  for i := 0 to High(Pages) do
    Pages[i].Height := ClientHeight - h;
end;

procedure TTvFamForm.TabChange(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to High(Pages) do
    Pages[i].Visible := i = Tabs.Index;
end;

{ ── nhận trạng thái ── }

procedure TTvFamForm.Say;
var
  v: Integer;
  s_, e, n, t: string;
begin
  L.Snap(v, s_, e, n);
  LState.Font.Color := IfThen((e <> '') or AdbBad and (AdbNote <> ''), ClrDanger, ClrMuted);
  if AdbNote <> '' then
    t := AdbNote
  else if e <> '' then
    t := IfThen(n <> '', n + ' ') + e
  else if n <> '' then
    t := n
  else if St = nil then
    t := _('Đang nối với TV…')
  else if not St.Get('msgOn', False) and not St.Get('timeOn', False) then
    t := _('Gia đình đang tắt trên TV này.')
  else
    t := _('Đã nối với TV.');
  if t <> LState.Caption then
    LState.Caption := t;
  FitState;
end;

procedure TTvFamForm.Tick(Sender: TObject);
var
  v: Integer;
  st_, e, n: string;
begin
  AdbTick;
  if Closing then
    Exit;
  if (RuleAt <> 0) and (GetTickCount64 - RuleAt > 900) then
    SendRules;
  L.Snap(v, st_, e, n);
  if v = Ver then
    Exit;
  // đang gõ hoặc còn lệnh chờ gửi: trạng thái này đã cũ so với các ô, đợi lần sau
  if (RuleAt = 0) and not L.Busy then
  begin
    Ver := v;
    if st_ <> '' then
    begin
      FreeAndNil(St);
      St := GetJSON(st_) as TJSONObject;
      Fill := True;
      try
        Refresh_;
      finally
        Fill := False;
      end;
    end;
  end;
  Say;
end;

function SetLines(B: TCustomListBox; N: TStrings): Boolean;
begin
  Result := B.Items.Text <> N.Text;
  if Result then
    B.Items.Assign(N);
end;

procedure TTvFamForm.FillMsgs;
var
  a: TJSONArray;
  z: TStringList;
  i, k: Integer;
  o: TJSONObject;
  t: string;

  function StateText(const A: string): string;
  begin
    case A of
      'wait': Result := _('chờ TV');
      'show': Result := _('đang hiện');
      'seen': Result := _('đã đọc');
      'done': Result := _('đã hiện');
      'closed': Result := _('đã đóng');
      'old': Result := _('TV tắt, chưa hiện');
    else
      Result := A;
    end;
  end;

begin
  a := St.Get('msgs', TJSONArray(nil));
  if a = nil then
    Exit;
  k := 0;
  if (LstMsg.ItemIndex >= 0) and (LstMsg.ItemIndex <= High(MsgIds)) then
    k := MsgIds[LstMsg.ItemIndex];
  z := TStringList.Create;
  try
    SetLength(MsgIds, a.Count);
    for i := 0 to a.Count - 1 do
    begin
      o := a.Objects[i];
      MsgIds[i] := o.Get('id', 0);
      t := StringReplace(o.Get('text', ''), #10, ' ', [rfReplaceAll]);
      if o.Get('photo', False) then
        t := t + IfThen(t <> '', ' ') + '[' + _('ảnh') + ']';
      z.Add(FormatDateTime('hh:nn', UniversalTimeToLocal(UnixToDateTime(o.Get('at', Int64(0)) div 1000))) + DOT + StateText(o.Get('state', '')) + DOT + t);
    end;
    if SetLines(LstMsg, z) then
      for i := 0 to High(MsgIds) do
        if MsgIds[i] = k then
          LstMsg.ItemIndex := i;
  finally
    z.Free;
  end;
end;

{ ô đang gõ dở thì để yên }
procedure SetText(E: TWinControl; const A: string);
begin
  if E.Focused then
    Exit;
  if E is TCustomMemo then
  begin
    if TrimRight(AdjustLineBreaks(TCustomMemo(E).Lines.Text, tlbsLF)) <> TrimRight(A) then
      TCustomMemo(E).Lines.Text := A;
  end
  else if TEdit(E).Text <> A then
    TEdit(E).Text := A;
end;

procedure SetNum(N: TTdkSpin; V: Integer);
begin
  if not N.Edit.Focused and (N.Value <> V) then
    N.Value := V;
end;

procedure TTvFamForm.FillRules;
var
  r: TJSONObject;
begin
  r := St.Get('rules', TJSONObject(nil));
  if r = nil then
    Exit;
  SetNum(NWork, r.Get('workMin', 0));
  SetNum(NRest, r.Get('restMin', 0));
  SetNum(NEvery, r.Get('breakEvery', 0));
  SetNum(NOff, r.Get('offAfter', 0));
  SetNum(NAsks, r.Get('asks', 0));
  CBed.Checked := r.Get('bed', False);
  CGuard.Checked := r.Get('guard', False);
  SetText(EBedA, r.Get('bedFrom', ''));
  SetText(EBedB, r.Get('bedTo', ''));
  SetText(ELock, r.Get('lockText', ''));
  SetText(MChores, r.Get('chores', ''));
  EBedA.Enabled := CBed.Checked;
  EBedB.Enabled := CBed.Checked;
end;

procedure TTvFamForm.FillFree;
var
  a, f: TJSONArray;
  i, k: Integer;
begin
  a := St.Get('apps', TJSONArray(nil));
  if (a = nil) or (St.Get('rules', TJSONObject(nil)) = nil) then
    Exit;
  f := St.Objects['rules'].Get('free', TJSONArray(nil));
  if f = nil then
    Exit;
  if a.AsJSON + f.AsJSON = FreeKey then
    Exit;
  FreeKey := a.AsJSON + f.AsJSON;
  SetLength(FreeIds, a.Count);
  LstFree.Items.BeginUpdate;
  LstFree.Items.Clear;
  for i := 0 to a.Count - 1 do
  begin
    FreeIds[i] := a.Objects[i].Get('pkg', '');
    LstFree.Items.Add(a.Objects[i].Get('label', FreeIds[i]));
    for k := 0 to f.Count - 1 do
      if f.Strings[k] = FreeIds[i] then
        LstFree.Checked[i] := True;
  end;
  LstFree.Items.EndUpdate;
end;

procedure TTvFamForm.Refresh_;
var
  ok, on_: Boolean;
  a: TJSONObject;
  t, u: string;
  n: Integer;

  function Mark(const Key, Cap: string): string;
  begin
    Result := IfThen(St.Get(Key, False), HAVE, LACK) + Cap;
  end;

begin
  ok := St.Get('ok', False);
  on_ := St.Get('timeOn', False);
  CMsg.Checked := St.Get('msgOn', False);
  FillMsgs;
  if PLock.Visible <> not ok then
  begin
    PLock.Visible := not ok;
    PMain.Visible := ok;
  end;
  PMain.Visible := ok;
  LPerm.Caption := Mark('overlay', _('Hiện trên ứng dụng khác (bắt buộc)')) + LineEnding + Mark('usage', _('Biết app nào đang mở')) + LineEnding +
    Mark('admin', _('Tắt màn hình TV, chặn gỡ app'));
  LPinCap.Caption := IfThen(St.Get('pinSet', False), _('Đổi mã của bố mẹ (4 số)'), _('Đặt mã của bố mẹ (4 số)'));
  Tabs.Mark := IfThen((CMsg.Checked or on_) and not St.Get('overlay', False), 2, IfThen(ok and on_ and (St.Get('ask', TJSONObject(nil)) <> nil) and
    (St.Objects['ask'].Get('state', '') = 'wait'), 1, -1));
  if not ok then
    Exit;
  FillRules;
  FillFree;
  CTime.Checked := on_;
  t := '';
  if on_ then
    if not St.Get('overlay', False) then
      t := _('TV chưa cấp quyền nên chưa khóa được. Xem thẻ Quyền và mã.')
    else if not St.Get('pinSet', False) then
      t := _('Chưa đặt mã nên TV chỉ nhắc, chưa khóa. Xem thẻ Quyền và mã.');
  LNeed.Caption := t;
  n := St.Get('used', 0) div 60;
  u := Format(_('Hôm nay đã xem %s'), [Span(n)]);
  LApp.Caption := '';
  if not on_ then
    LNow.Caption := _('Đang tắt: TV không đếm, không khóa.')
  else if St.Get('reason', '') <> '' then
  begin
    case St.Get('reason', '') of
      'bed': LNow.Caption := _('TV đang khóa: giờ ngủ');
      'manual': LNow.Caption := _('TV đang khóa: bố mẹ khóa');
    else
      LNow.Caption := _('TV đang khóa: hết giờ xem');
    end;
    LApp.Caption := u;
  end
  else if St.Get('parent', 0) > 0 then
    LNow.Caption := Format(_('Bố mẹ đang xem, chưa tính giờ: còn %s'), [Span((St.Get('parent', 0) + 59) div 60)])
  else
  begin
    n := St.Get('left', -1);
    LNow.Caption := u + DOT + IfThen(n < 0, _('không giới hạn'), Format(_('còn %s'), [Span((n + 59) div 60)]));
    if St.Get('app', '') <> '' then
      LApp.Caption := Format(_('Đang mở: %s'), [St.Get('app', '')]);
  end;
  BtnParent.Caption := IfThen(St.Get('parent', 0) > 0, _('Thôi, tính giờ lại'), _('Bố mẹ xem 2 giờ'));
  BtnLock.Caption := IfThen(St.Get('reason', '') <> '', _('Mở khóa'), _('Khóa TV ngay'));
  a := St.Get('ask', TJSONObject(nil));
  PAsk.Visible := on_ and (a <> nil) and (a.Get('state', '') = 'wait');
  if PAsk.Visible then
    if a.Get('text', '') <> '' then
      LAsk.Caption := Format(_('Con nhận việc "%s" để xem thêm %s.'), [a.Get('text', ''), Span(a.Get('min', 0))])
    else
      LAsk.Caption := Format(_('Con xin xem thêm %s.'), [Span(a.Get('min', 0))]);
end;

{ ── nhắn lên TV ── }

procedure TTvFamForm.MsgOnClick(Sender: TObject);
begin
  Op('msg', ['on', CMsg.Checked]);
end;

procedure TTvFamForm.QuickClick(Sender: TObject);
begin
  MText.Text := (Sender as TTdkButton).Caption;
end;

procedure TTvFamForm.PicClick(Sender: TObject);
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(nil);
  try
    d.Title := _('Chọn ảnh');
    d.Filter := _('Ảnh') + '|*.jpg;*.jpeg;*.png;*.bmp;*.JPG;*.JPEG;*.PNG';
    if d.Execute then
      EPhoto.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TTvFamForm.SendClick(Sender: TObject);
var
  i, k: Integer;
  f, e, p: string;
  m: TStringArray;
begin
  AdbNote := '';
  if (Trim(MText.Text) = '') and (Trim(EPhoto.Text) = '') then
  begin
    MessageDlg(AppName, _('Nhập lời nhắn hoặc chọn ảnh.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  f := '';
  if Trim(EPhoto.Text) <> '' then
  begin
    f := TempName('.jpg');
    if not TvPhotoJpeg(Trim(EPhoto.Text), f, e) then
    begin
      MessageDlg(AppName, e, mtError, [mbOK], 0);
      Exit;
    end;
  end;
  k := 0;
  for i := 0 to 2 do
    if RAfter[i].Checked then
      k := i;
  m := nil;
  for i := 0 to High(TvAddrs) do
    if LstTv.Checked[i] then
      Insert(TvAddrs[i], m, Length(m));
  p := '/api/family/msg?from=' + HTTPEncode(Trim(EFrom.Text)) + '&text=' + HTTPEncode(AdjustLineBreaks(Trim(MText.Text), tlbsLF)) +   {noi18n}
    '&sec=' + IntToStr(NSec.Value) + '&important=' + IfThen(CImp.Checked, '1', '') + '&after=' + AFTERS[k];   {noi18n}
  L.Post(p, '', f, m);
  LState.Font.Color := ClrMuted;
  LState.Caption := _('Đang gửi…');
  MText.Clear;
  EPhoto.Clear;
end;

procedure TTvFamForm.MsgOpClick(Sender: TObject);
const
  OPS: array[0..2] of string = ('close', 'del', 'clear');
var
  i, t: Integer;
begin
  t := (Sender as TControl).Tag;
  i := LstMsg.ItemIndex;
  // "Đóng trên TV" mà chưa chọn tin nào: tin mới nhất
  if (i < 0) and (t = 0) and (MsgIds <> nil) then
    i := 0;
  if t = 2 then
    Op('clear', [])
  else if (i >= 0) and (i <= High(MsgIds)) then
    Op(OPS[t], ['id', MsgIds[i]]);
end;

{ ── giờ xem ── }

procedure TTvFamForm.OpenClick(Sender: TObject);
begin
  if Length(Trim(EPin.Text)) = 4 then
    Op('login', ['pin', Trim(EPin.Text)]);
  EPin.Clear;
end;

procedure TTvFamForm.PinKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key <> VK_RETURN then
    Exit;
  Key := 0;
  if Sender = EPin then
    OpenClick(nil)
  else
    SetPinClick(nil);
end;

procedure TTvFamForm.TimeOnClick(Sender: TObject);
begin
  Op('time', ['on', CTime.Checked]);
end;

procedure TTvFamForm.GrantClick(Sender: TObject);
begin
  Op('grant', ['min', (Sender as TControl).Tag]);
end;

procedure TTvFamForm.ParentClick(Sender: TObject);
begin
  if St <> nil then
    Op('parent', ['min', IfThen(St.Get('parent', 0) > 0, 0, 120)]);
end;

procedure TTvFamForm.LockClick(Sender: TObject);
begin
  if St <> nil then
    Op(IfThen(St.Get('reason', '') <> '', 'unlock', 'lock'), []);
end;

procedure TTvFamForm.AnswerClick(Sender: TObject);
begin
  Op('answer', ['yes', (Sender as TControl).Tag = 1]);
  PAsk.Visible := False;
end;

procedure TTvFamForm.RuleEdit(Sender: TObject);
begin
  if Fill then
    Exit;
  RuleAt := GetTickCount64;
  if Sender = LstFree then
    FreeDirty := True;
end;

{ chỉ gửi mục đã đổi, để không đè lên chỗ vừa chỉnh từ điện thoại }
procedure TTvFamForm.SendRules;
var
  old, n: TJSONObject;
  f: TJSONArray;
  i: Integer;

  procedure Num(const K: string; V: Integer);
  begin
    if old.Get(K, -1) <> V then
      n.Add(K, V);
  end;

  procedure Txt(const K, V: string);
  begin
    if old.Get(K, '') <> V then
      n.Add(K, V);
  end;

  procedure Flag(const K: string; V: Boolean);
  begin
    if old.Get(K, False) <> V then
      n.Add(K, V);
  end;

begin
  RuleAt := 0;
  if (St = nil) or not St.Get('ok', False) then
    Exit;
  old := St.Get('rules', TJSONObject(nil));
  if old = nil then
    Exit;
  n := TJSONObject.Create;
  try
    Num('workMin', NWork.Value);
    Num('restMin', NRest.Value);
    Num('breakEvery', NEvery.Value);
    Num('offAfter', NOff.Value);
    Num('asks', NAsks.Value);
    Flag('bed', CBed.Checked);
    Flag('guard', CGuard.Checked);
    if ClockOf(EBedA.Text) <> '' then
      Txt('bedFrom', ClockOf(EBedA.Text));
    if ClockOf(EBedB.Text) <> '' then
      Txt('bedTo', ClockOf(EBedB.Text));
    Txt('lockText', Trim(ELock.Text));
    Txt('chores', TrimRight(AdjustLineBreaks(MChores.Lines.Text, tlbsLF)));
    if FreeDirty then
    begin
      FreeDirty := False;
      f := TJSONArray.Create;
      for i := 0 to High(FreeIds) do
        if LstFree.Checked[i] then
          f.Add(FreeIds[i]);
      n.Add('free', f);
    end;
    if n.Count > 0 then
      L.Post('/api/family', '{"op":"rules","rules":' + n.AsJSON + '}');   {noi18n}
  finally
    n.Free;
  end;
end;

{ ── quyền và mã ── }

procedure TTvFamForm.SetPinClick(Sender: TObject);
var
  p: string;
  c: Char;
  ok: Boolean;
begin
  p := Trim(ENew.Text);
  ok := Length(p) = 4;
  for c in p do
    ok := ok and (c in ['0'..'9']);
  if not ok then
  begin
    MessageDlg(AppName, _('Mã phải đủ 4 số.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  Op('pin', ['pin', p]);
  ENew.Clear;
end;

procedure TTvFamForm.TestClick(Sender: TObject);
begin
  Op('test', []);
end;

procedure TTvFamForm.ResetClick(Sender: TObject);
begin
  Op('reset', []);
end;

procedure TTvFamForm.OffClick(Sender: TObject);
begin
  if MessageDlg(AppName, _('Tắt nhận tin nhắn và giờ xem trên TV này? TV cũng trả lại quyền chặn gỡ app. Các mức giờ đã đặt vẫn giữ.'), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    Op('off', []);
end;

procedure TTvFamForm.WorkAllow;
begin
  Adb.Allow;
end;

procedure TTvFamForm.WorkForget;
begin
  Adb.Forget;
end;

procedure TTvFamForm.AdbClick(Sender: TObject);
begin
  if W <> nil then
    Exit;
  Forgetting := Sender = BtnForget;
  Adb.Ip := TvIp;
  Adb.Port := 0;
  AdbBad := False;
  AdbNote := IfThen(AdbReady, _('Đang nối TV…'), _('Đang tải công cụ ADB của Google (khoảng 8 MB, một lần) rồi nối TV…'));
  BtnAllow.Enabled := False;
  BtnForget.Enabled := False;
  if Forgetting then
    W := TWorker.Create(@WorkForget)
  else
    W := TWorker.Create(@WorkAllow);
  Say;
end;

procedure TTvFamForm.AdbTick;
var
  e, t: string;
begin
  if W = nil then
    Exit;
  if not W.Finished then
  begin
    if Adb.Wait = twAllow then
    begin
      t := _('Nhìn lên TV: tích "Luôn cho phép từ máy tính này" rồi chọn Cho phép.');
      if t <> AdbNote then
      begin
        AdbNote := t;
        Say;
      end;
    end;
    Exit;
  end;
  W.WaitFor;
  e := W.Err;
  FreeAndNil(W);
  if Closing then
  begin
    ModalResult := mrCancel;
    Exit;
  end;
  BtnAllow.Enabled := True;
  BtnForget.Enabled := True;
  if e = '' then
    e := Adb.Err;
  AdbBad := e <> '';
  if AdbBad then
    AdbNote := e
  else if Forgetting then
    AdbNote := _('Đã xóa mã cũ. Đặt mã mới cho bố mẹ ở ô bên trên.')
  else if Adb.Skipped <> '' then
    AdbNote := Format(_('Đã cấp quyền. TV không cho: %s.'), [Adb.Skipped])
  else
    AdbNote := _('Đã cấp đủ quyền cho TV.');
  Say;
end;

procedure TTvFamForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TTvFamForm.QueryClose_(Sender: TObject; var CanClose: Boolean);
begin
  // việc ADB đang chạy: bảo dừng, xong mới đóng
  if W = nil then
    Exit;
  CanClose := False;
  Closing := True;
  Adb.Cancel;
  BtnClose.Enabled := False;
end;

procedure TTvFamForm.KeyDown_(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    Key := 0;
    Close;
  end;
end;

procedure TvFamilyDialog(const Addr, Pin: string);
var
  f: TTvFamForm;
  k: TTvLink;
  e: string;
begin
  k := TTvLink.Create;
  try
    if not k.SetTarget(Addr, Pin, e) then
    begin
      MessageDlg(AppName, e, mtError, [mbOK], 0);
      Exit;
    end;
    f := TTvFamForm.Make(k);
    try
      f.ShowModal;
    finally
      f.Free;
    end;
  finally
    k.Free;
  end;
end;

end.

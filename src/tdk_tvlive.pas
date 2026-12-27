{ tDesKit – cửa sổ "Sự kiện trên TV": vòng quay may mắn, lời chúc của khách, gọi số, đếm giờ, tỉ số, báo hết món.
  Một luồng nền (TTvLive) giữ kết nối: gửi lần lượt các lệnh, mỗi 1,5 giây hỏi lại trạng thái TV; cửa sổ chỉ đọc bản chép
  trạng thái theo bộ đếm giờ. Kết quả quay do TV chọn, PC chỉ ra lệnh. }
unit tdk_tvlive;

{$mode objfpc}{$H+}

interface

{ Addr, Pin: như ô bên thẻ tTVKit (TV đã ghép thì Pin rỗng). SoldMenu: thực đơn trên TV nếu vừa báo hết / còn món ở đây, '' = không đổi }
procedure TvLiveDialog(const Addr, Pin: string; out SoldMenu: string; StartTab: Integer = 0);

implementation

uses
  Classes, SysUtils, Math, StrUtils, Types, LCLType, LCLIntf, Controls, Forms, Graphics, ExtCtrls, StdCtrls, Dialogs, Clipbrd, SyncObjs, fpjson,
  tdk_ui, tdk_field, tdk_i18n, tdk_brand, tdk_sys, tdk_media, tdk_tvcore, tdk_tv;

type
  { TTvLive – việc nền }

  TTvLive = class(TThread)
  private
    FLock: TCriticalSection;
    FWake: TEvent;
    FCmds: TStringList;        // "đường dẫn<Tab>nội dung"
    FState, FItems, FMenu, FErr, FDir, FRev: string;
    FVer: Integer;
    FGot, FNetErr, FBusy: Boolean;
    Link: TTvLink;
    procedure Put(var V: string; const New: string);
    procedure Failed(Code: Integer; const E, Cmd: string);
    procedure Photos(O: TJSONObject);
    procedure GetNames;
  protected
    procedure Execute; override;
  public
    constructor Make(ALink: TTvLink);
    destructor Destroy; override;
    procedure Post(const Path, Body: string);
    { bản chép mới nhất; Ver tăng mỗi khi có thay đổi }
    procedure Snap(out Ver: Integer; out State, Items, Menu, Err: string);
    function PhotoFile(Id: Integer): string;
    { còn lệnh chưa gửi xong: trạng thái đang có là cũ }
    function Busy: Boolean;
    { chờ gửi nốt các lệnh còn lại, tối đa Ms }
    procedure Drain(Ms: Integer);
    procedure Halt;
  end;

  TTvLiveForm = class(TForm)
  private
    L: TTvLive;
    Tm: TTimer;
    St: TJSONObject;           // trạng thái mới nhất, nil = chưa nối được
    Ver: Integer;
    Fill, GotTv, MenuLoaded: Boolean;
    NamesDirty: Boolean;       // sửa danh sách tên ở đây, chưa gửi
    ItSeen: string;            // danh sách tên đã đưa vào ô
    WheelAt: QWord;            // lúc sửa danh sách gần nhất, 0 = đã gửi
    Tabs: TSideTabs;
    Pages: array[0..5] of TScrollBox;
    Shows: array[0..5] of TTdkButton;
    Bot: TPanel;
    LState: TLabel;
    BtnHome, BtnClose: TTdkButton;
    // vòng quay
    ETitle, EPrize: TEdit;
    MNames: TMemo;
    LNames, LFrom, LTo, LLeft, LWins: TLabel;
    NFrom, NTo: TTdkSpin;
    CNum, CRemove, CSound, CJoin: TCheckBox;
    LstWin: TListBox;
    BtnSpin, BtnJoined: TTdkButton;
    // khách
    EWall: TEdit;
    COpen, CAuto: TCheckBox;
    LstMsg: TListBox;
    MsgIds: array of Integer;
    LMsg, LUrl: TLabel;
    Img: TImage;
    ImgId: Integer;
    BtnOk, BtnDel: TTdkButton;
    // gọi số
    EPre, ECounter: TEdit;
    NNum, NDig: TTdkSpin;
    CVoice: TCheckBox;
    LNow, LVoice: TLabel;
    // đếm giờ, tỉ số
    NMin: TTdkSpin;
    ETimer, ETeamA, ETeamB: TEdit;
    LTimer, LA, LB: TLabel;
    TimerAt: QWord;            // lúc nhận trạng thái, để đồng hồ chạy đều giữa hai lần hỏi
    LastNum: Integer;          // số đang gọi đã đưa vào ô; không ghi đè số đang gõ
    BtnHold, BtnAdd: TTdkButton;
    // hết món
    LstMenu: TListBox;
    MenuRow: array of Integer;
    MenuText, SoldText: string;
    BtnSold: TTdkButton;
    PgW, PgH: Integer;
    FCaps: array[0..5] of string;
    function Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Bold: Boolean = False; Pt: Integer = 10): TLabel;
    function Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent; X, Y: Integer): TTdkButton;
    function Edt(B: TWinControl; const Cap: string; X, Y, AW, Max: Integer; Ev: TNotifyEvent): TEdit;
    function Spn(B: TWinControl; const Cap: string; X, Y, AW, Lo, Hi: Integer): TTdkSpin;
    function Chk(B: TWinControl; const Cap: string; X, Y, AW: Integer; Ev: TNotifyEvent): TCheckBox;
    procedure Head(I: Integer; const T: string);
    procedure BuildWheel(B: TWinControl);
    procedure BuildWall(B: TWinControl);
    procedure BuildQueue(B: TWinControl);
    procedure BuildTimer(B: TWinControl);
    procedure BuildScore(B: TWinControl);
    procedure BuildMenu(B: TWinControl);
    procedure Op(const AOp: string; const A: array of const);
    procedure FitState;
    procedure TabChange(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure Refresh_;
    procedure ShowTimer;
    procedure FillMsgs;
    procedure ShowMsg;
    procedure FillMenu;
    procedure ShowClick(Sender: TObject);
    procedure HomeClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure WheelEdit(Sender: TObject);
    procedure SendWheel;
    function NamesJson: TJSONArray;
    procedure LoadWheel(const It: string);
    procedure GuestNamesClick(Sender: TObject);
    procedure SpinClick(Sender: TObject);
    procedure UnwinClick(Sender: TObject);
    procedure WinCopyClick(Sender: TObject);
    procedure WinClearClick(Sender: TObject);
    procedure GuestEdit(Sender: TObject);
    procedure MsgPick(Sender: TObject);
    procedure MsgOkClick(Sender: TObject);
    procedure MsgDelClick(Sender: TObject);
    procedure KeyClick(Sender: TObject);
    procedure Call(const K: string; V: Integer);
    procedure NextClick(Sender: TObject);
    procedure AgainClick(Sender: TObject);
    procedure CallClick(Sender: TObject);
    procedure QueueOffClick(Sender: TObject);
    procedure TimerGoClick(Sender: TObject);
    procedure TimerUpClick(Sender: TObject);
    procedure HoldClick(Sender: TObject);
    procedure AddClick(Sender: TObject);
    procedure TimerOffClick(Sender: TObject);
    procedure TeamEdit(Sender: TObject);
    procedure ScoreClick(Sender: TObject);
    procedure ZeroClick(Sender: TObject);
    procedure ScoreOffClick(Sender: TObject);
    procedure SoldClick(Sender: TObject);
    procedure KeyUp_(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor Make(ALink: TTvLink);
    destructor Destroy; override;
  end;

const
  DOT = ' · ';
  DASH = '  –  ';
  MODES: array[0..5] of string = ('wheel', 'wall', 'queue', 'timer', 'score', '');

{ ───────── TTvLive ───────── }

constructor TTvLive.Make(ALink: TTvLink);
begin
  Link := ALink;
  FLock := TCriticalSection.Create;
  FWake := TEvent.Create(nil, False, False, '');
  FCmds := TStringList.Create;
  FDir := TempName('');
  inherited Create(False);
end;

destructor TTvLive.Destroy;
begin
  inherited Destroy;
  FCmds.Free;
  FWake.Free;
  FLock.Free;
  TvRemoveDir(FDir);
end;

function TTvLive.Busy: Boolean;
begin
  FLock.Enter;
  Result := (FCmds.Count > 0) or FBusy;
  FLock.Leave;
end;

procedure TTvLive.Drain(Ms: Integer);
var
  t: QWord;
  left: Boolean;
begin
  t := GetTickCount64;
  repeat
    left := Busy;
    if left then
      Sleep(20);
  until not left or (GetTickCount64 - t > Ms);
end;

procedure TTvLive.Halt;
begin
  Terminate;
  Link.Cancel;
  FWake.SetEvent;
end;

procedure TTvLive.Put(var V: string; const New: string);
begin
  FLock.Enter;
  try
    if V <> New then
    begin
      V := New;
      Inc(FVer);
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TTvLive.Post(const Path, Body: string);
begin
  FLock.Enter;
  try
    FCmds.Add(Path + #9 + Body);
  finally
    FLock.Leave;
  end;
  FWake.SetEvent;
end;

procedure TTvLive.Snap(out Ver: Integer; out State, Items, Menu, Err: string);
begin
  FLock.Enter;
  try
    Ver := FVer;
    State := FState;
    Items := FItems;
    Menu := FMenu;
    Err := FErr;
    // luồng khác giữ chuỗi riêng, không chung bộ đếm với luồng nền
    UniqueString(State);
    UniqueString(Items);
    UniqueString(Menu);
    UniqueString(Err);
  finally
    FLock.Leave;
  end;
end;

function TTvLive.PhotoFile(Id: Integer): string;
begin
  Result := IncludeTrailingPathDelimiter(FDir) + IntToStr(Id) + '.jpg';
end;

procedure TTvLive.Failed(Code: Integer; const E, Cmd: string);
begin
  if Code = 404 then
    Put(FErr, _('App trên TV là bản cũ, chưa có phần sự kiện. Đóng cửa sổ này rồi bấm Cập nhật app TV.'))
  else if (Code = 409) and (Pos('"spin"', Cmd) > 0) then
    Put(FErr, _('Trong vòng quay không còn ai. Thêm tên hoặc bỏ bớt người đã trúng.'))
  else
    Put(FErr, E);
end;

{ ảnh khách gửi: mỗi tấm tải một lần }
procedure TTvLive.Photos(O: TJSONObject);
var
  a: TJSONArray;
  i, id: Integer;
  f: TMemoryStream;
  e: string;
begin
  a := O.Get('msgs', TJSONArray(nil));
  if a = nil then
    Exit;
  for i := 0 to Min(a.Count, 60) - 1 do
  begin
    if Terminated or (FCmds.Count > 0) then
      Exit;
    if not a.Objects[i].Get('photo', False) then
      Continue;
    id := a.Objects[i].Get('id', 0);
    if FileExists(PhotoFile(id)) then
      Continue;
    f := TMemoryStream.Create;
    try
      if Link.Photo(id, f, e) then
      begin
        ForceDirectories(FDir);
        f.SaveToFile(PhotoFile(id));
        FLock.Enter;
        Inc(FVer);
        FLock.Leave;
      end;
    finally
      f.Free;
    end;
  end;
end;

{ danh sách tên trên TV; tải lại khi điện thoại hoặc PC khác vừa sửa (itemsRev đổi) }
procedure TTvLive.GetNames;
var
  o: TJSONObject;
  code: Integer;
  e: string;
begin
  if Link.AskJson('GET', '/api/live/items', '', o, code, e) then
  try
    FRev := o.Get('itemsRev', '');
    Put(FItems, #1 + o.Get('items', TJSONArray(nil)).AsJSON);
    FGot := True;
  finally
    o.Free;
  end
  else
    Failed(code, e, '');
end;

procedure TTvLive.Execute;
var
  cmd, path, e: string;
  o, c: TJSONObject;
  code, p: Integer;
begin
  while not Terminated do
  try
    cmd := '';
    FLock.Enter;
    try
      FBusy := FCmds.Count > 0;
      if FBusy then
      begin
        cmd := FCmds[0];
        FCmds.Delete(0);
      end;
    finally
      FLock.Leave;
    end;
    if not FGot then
    begin
      if Link.AskJson('GET', '/api/state', '', o, code, e) then
      try
        c := o.Get('config', TJSONObject(nil));
        if c <> nil then
          Put(FMenu, #1 + c.Get('menu', ''));
      finally
        o.Free;
      end;
      GetNames;
    end;
    if cmd <> '' then
    begin
      p := Pos(#9, cmd);
      path := Copy(cmd, 1, p - 1);
      if Link.AskJson('POST', path, Copy(cmd, p + 1, MaxInt), o, code, e) then
      try
        Put(FErr, '');
        if o.IndexOfName('mode') >= 0 then
          Put(FState, o.AsJSON);
      finally
        o.Free;
      end
      else
        Failed(code, e, cmd);
    end
    else
    begin
      if FGot then
      begin
        if Link.AskJson('GET', '/api/live', '', o, code, e) then
        try
          Put(FState, o.AsJSON);
          if (FErr <> '') and (code = 200) and FNetErr then
            Put(FErr, '');
          FNetErr := False;
          if o.Get('itemsRev', '') <> FRev then
            GetNames;
          Photos(o);
        finally
          o.Free;
        end
        else
        begin
          FNetErr := True;
          Failed(code, e, '');
        end;
      end;
      if FCmds.Count = 0 then
        FWake.WaitFor(1500);
    end;
  except
    on x: Exception do
    begin
      Put(FErr, x.Message);
      FWake.WaitFor(1500);
    end;
  end;
end;

{ ───────── cửa sổ ───────── }

function TTvLiveForm.Lab(B: TWinControl; const A: string; X, Y, AW, H: Integer; Col: TColor; Bold: Boolean; Pt: Integer): TLabel;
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

function TTvLiveForm.Btn(B: TWinControl; const A, AIcon: string; K: TBtnKind; Ev: TNotifyEvent; X, Y: Integer): TTdkButton;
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

function TTvLiveForm.Edt(B: TWinControl; const Cap: string; X, Y, AW, Max: Integer; Ev: TNotifyEvent): TEdit;
begin
  Lab(B, Cap, X, Y, AW, S(20), ClrText);
  Result := TEdit.Create(Self);
  Result.Parent := B;
  Result.MaxLength := Max;
  Result.SetBounds(X, Y + S(20), AW, S(34));
  Result.OnChange := Ev;
end;

function TTvLiveForm.Spn(B: TWinControl; const Cap: string; X, Y, AW, Lo, Hi: Integer): TTdkSpin;
begin
  Lab(B, Cap, X, Y, AW, S(20), ClrText);
  Result := TTdkSpin.Create(Self);
  Result.Parent := B;
  Result.MinValue := Lo;
  Result.MaxValue := Hi;
  Result.Increment := 1;
  Result.SetBounds(X, Y + S(20), AW, S(34));
end;

function TTvLiveForm.Chk(B: TWinControl; const Cap: string; X, Y, AW: Integer; Ev: TNotifyEvent): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := B;
  Result.Caption := Cap;
  Result.SetBounds(X, Y, AW, S(26));
  Result.OnChange := Ev;
end;

{ đầu mỗi thẻ: tên và nút chiếu kín TV }
procedure TTvLiveForm.Head(I: Integer; const T: string);
begin
  Lab(Pages[I], T, S(16), S(9), PgW - S(240), S(36), ClrInk, True, 13).Font.Name := UIFontHead;
  if MODES[I] = '' then
    Exit;
  Shows[I] := Btn(Pages[I], _('Chiếu kín màn hình TV'), 'monitor-up', bkLight, @ShowClick, 0, S(10));
  Shows[I].Tag := I;
  Shows[I].Left := PgW - S(16) - Shows[I].Width;
end;

procedure TTvLiveForm.BuildWheel(B: TWinControl);
var
  w2, x2, y: Integer;
begin
  w2 := (PgW - S(48)) div 2;
  x2 := S(32) + w2;
  ETitle := Edt(B, _('Tiêu đề'), S(16), S(54), w2, 80, @WheelEdit);
  EPrize := Edt(B, _('Giải đang quay'), x2, S(54), w2, 80, @WheelEdit);
  CNum := Chk(B, _('Quay số thay cho tên'), S(16), S(130), w2, @WheelEdit);
  LNames := Lab(B, _('Danh sách, mỗi dòng một tên (dán từ Excel được)'), S(16), S(178), w2, S(20), ClrText);
  MNames := TMemo.Create(Self);
  MNames.Parent := B;
  MNames.ScrollBars := ssAutoVertical;
  MNames.SetBounds(S(16), S(198), w2, PgH - S(198) - S(108));
  MNames.OnChange := @WheelEdit;
  NFrom := Spn(B, '', S(16), S(178), (w2 - S(12)) div 2, 0, 999999);
  LFrom := Lab(B, _('Từ số'), S(16), S(178), (w2 - S(12)) div 2, S(20), ClrText);
  LTo := Lab(B, _('Đến số'), S(16) + (w2 + S(12)) div 2, S(178), (w2 - S(12)) div 2, S(20), ClrText);
  NTo := Spn(B, '', S(16) + (w2 + S(12)) div 2, S(178), (w2 - S(12)) div 2, 1, 999999);
  NFrom.OnChange := @WheelEdit;
  NTo.OnChange := @WheelEdit;
  y := PgH - S(100);
  CRemove := Chk(B, _('Ai trúng rồi thì bỏ ra khỏi vòng quay'), S(16), y, w2, @WheelEdit);
  CSound := Chk(B, _('Âm thanh'), S(16), y + S(28), w2, @WheelEdit);
  CJoin := Chk(B, _('Khách quét mã trên TV để tự ghi tên'), S(16), y + S(56), w2, @WheelEdit);
  BtnSpin := Btn(B, _('Quay'), 'refresh-cw', bkPrimary, @SpinClick, x2, S(124));
  BtnSpin.SetBounds(x2, S(120), w2, S(50));
  LLeft := Lab(B, '', x2, S(178), w2, S(20), ClrMuted);
  BtnJoined := Btn(B, _('Tên khách tự ghi'), 'users', bkLight, @GuestNamesClick, x2, S(202));
  BtnJoined.Visible := False;
  LWins := Lab(B, '', x2, S(206), w2, S(20), ClrText, True);
  LstWin := TListBox.Create(Self);
  LstWin.Parent := B;
  LstWin.SetBounds(x2, S(228), w2, PgH - S(228) - S(58));
  WrapBox(LstWin);
  y := PgH - S(46);
  with Btn(B, _('Bỏ người này'), 'x', bkLight, @UnwinClick, x2, y) do
    x2 := x2 + Width + S(6);
  with Btn(B, _('Chép'), 'clipboard-copy', bkLight, @WinCopyClick, x2, y) do
    x2 := x2 + Width + S(6);
  Btn(B, _('Xóa hết'), 'trash-2', bkLight, @WinClearClick, x2, y);
end;

procedure TTvLiveForm.BuildWall(B: TWinControl);
var
  w2, x2: Integer;
begin
  w2 := (PgW - S(48)) div 2;
  x2 := S(32) + w2;
  EWall := Edt(B, _('Tiêu đề trên TV'), S(16), S(54), w2, 80, @GuestEdit);
  COpen := Chk(B, _('Nhận lời chúc'), x2, S(56), w2, @GuestEdit);
  CAuto := Chk(B, _('Hiện ngay, không cần duyệt'), x2, S(84), w2, @GuestEdit);
  LUrl := Lab(B, '', S(16), S(116), PgW - S(32), S(40), ClrMuted);
  LstMsg := TListBox.Create(Self);
  LstMsg.Parent := B;
  LstMsg.SetBounds(S(16), S(162), w2, PgH - S(162) - S(58));
  LstMsg.OnClick := @MsgPick;
  WrapBox(LstMsg);
  Img := TImage.Create(Self);
  Img.Parent := B;
  Img.Proportional := True;
  Img.Stretch := True;
  Img.Center := True;
  Img.SetBounds(x2, S(162), w2, (PgH - S(220)) * 6 div 10);
  LMsg := Lab(B, '', x2, S(162), w2, PgH - S(220), ClrText, False, 11);
  BtnOk := Btn(B, _('Cho hiện'), 'check', bkPrimary, @MsgOkClick, x2, PgH - S(46));
  BtnDel := Btn(B, _('Xóa'), 'trash-2', bkLight, @MsgDelClick, x2 + S(150), PgH - S(46));
  Btn(B, _('Đổi mã QR'), 'qr-code', bkLight, @KeyClick, S(16), PgH - S(46));
end;

procedure TTvLiveForm.BuildQueue(B: TWinControl);
var
  x, w4: Integer;
begin
  w4 := Min(S(150), (PgW - S(68)) div 4);
  NNum := Spn(B, _('Số cần gọi'), S(16), S(54), w4, 0, 99999);
  ECounter := Edt(B, _('Quầy'), S(28) + w4, S(54), w4, 12, nil);
  EPre := Edt(B, _('Chữ trước số'), S(40) + w4 * 2, S(54), w4, 3, nil);
  NDig := Spn(B, _('Số chữ số'), S(52) + w4 * 3, S(54), w4, 0, 5);
  CVoice := Chk(B, _('Đọc số bằng giọng nói'), S(16), S(122), PgW - S(32), nil);
  CVoice.Checked := True;
  LVoice := Lab(B, '', S(16), S(150), PgW - S(32), S(42), ClrMuted);
  LNow := Lab(B, '', S(16), S(200), PgW - S(32), S(120), ClrPrimary, True, 44);
  LNow.Font.Name := UIFontHead;
  LNow.WordWrap := False;
  x := S(16);
  with Btn(B, _('Gọi số tiếp'), 'bell', bkPrimary, @NextClick, x, S(330)) do
    x := x + Width + S(8);
  with Btn(B, _('Gọi lại'), 'refresh-cw', bkLight, @AgainClick, x, S(330)) do
    x := x + Width + S(8);
  with Btn(B, _('Gọi số đã nhập'), 'arrow-right', bkLight, @CallClick, x, S(330)) do
    x := x + Width + S(8);
  Btn(B, _('Tắt'), 'x', bkLight, @QueueOffClick, x, S(330));
  Lab(B, _('Không chiếu kín thì số hiện lớn giữa màn hình khoảng 10 giây. Muốn số luôn nằm trên màn hình tTVKit: bật widget Số đang gọi. Phím tắt: F9 gọi số tiếp, F10 gọi lại.'),
    S(16), S(380), PgW - S(32), S(64), ClrMuted);
end;

procedure TTvLiveForm.BuildTimer(B: TWinControl);
var
  x: Integer;
begin
  NMin := Spn(B, _('Số phút'), S(16), S(54), S(130), 1, 1440);
  NMin.Value := 15;
  ETimer := Edt(B, _('Tên (không bắt buộc)'), S(158), S(54), Min(S(320), PgW - S(174)), 60, nil);
  LTimer := Lab(B, '', S(16), S(130), PgW - S(32), S(100), ClrPrimary, True, 44);
  LTimer.Font.Name := UIFontHead;
  x := S(16);
  with Btn(B, _('Đếm ngược'), 'clock', bkPrimary, @TimerGoClick, x, S(244)) do
    x := x + Width + S(8);
  Btn(B, _('Bấm giờ từ 0'), 'arrow-up', bkLight, @TimerUpClick, x, S(244));
  x := S(16);
  BtnHold := Btn(B, _('Tạm dừng'), '', bkLight, @HoldClick, x, S(290));
  x := x + BtnHold.Width + S(8);
  BtnAdd := Btn(B, _('Thêm 1 phút'), 'plus', bkLight, @AddClick, x, S(290));
  x := x + BtnAdd.Width + S(8);
  Btn(B, _('Tắt'), 'x', bkLight, @TimerOffClick, x, S(290));
  Lab(B, _('Còn một phút thì chữ đổi màu, hết giờ thì TV báo chuông và đếm phần quá giờ. Muốn xem cùng màn hình tTVKit: bật widget Đếm giờ.'), S(16), S(344), PgW - S(32),
    S(64), ClrMuted);
end;

procedure TTvLiveForm.BuildScore(B: TWinControl);
var
  w2, i, x: Integer;
  l_: TLabel;
  e: TEdit;
begin
  w2 := Min(S(300), (PgW - S(48)) div 2);
  for i := 0 to 1 do
  begin
    x := S(16) + i * (w2 + S(16));
    e := Edt(B, IfThen(i = 0, _('Đội A'), _('Đội B')), x, S(54), w2, 24, @TeamEdit);
    l_ := Lab(B, '0', x, S(124), w2, S(110), ClrPrimary, True, 48);
    l_.Font.Name := UIFontHead;
    l_.Alignment := taCenter;
    with Btn(B, _('Bớt 1'), 'minus-circle', bkLight, @ScoreClick, x, S(244)) do
      Tag := i * 2;
    with Btn(B, _('Thêm 1'), 'plus', bkPrimary, @ScoreClick, x, S(244)) do
    begin
      Tag := i * 2 + 1;
      Left := x + w2 - Width;
    end;
    if i = 0 then
    begin
      ETeamA := e;
      LA := l_;
    end
    else
    begin
      ETeamB := e;
      LB := l_;
    end;
  end;
  x := S(16);
  with Btn(B, _('Về 0 – 0'), 'rotate-ccw', bkLight, @ZeroClick, x, S(300)) do
    x := x + Width + S(8);
  Btn(B, _('Tắt'), 'x', bkLight, @ScoreOffClick, x, S(300));
end;

procedure TTvLiveForm.BuildMenu(B: TWinControl);
begin
  Lab(B, _('Chọn món rồi bấm nút, hoặc bấm đúp vào món: TV đổi ngay, không phải gửi lại cả màn hình.'), S(16), S(50), PgW - S(32), S(40), ClrMuted);
  LstMenu := TListBox.Create(Self);
  LstMenu.Parent := B;
  LstMenu.SetBounds(S(16), S(94), PgW - S(32), PgH - S(94) - S(58));
  LstMenu.OnDblClick := @SoldClick;
  WrapBox(LstMenu);
  BtnSold := Btn(B, _('Hết món / còn món'), 'x', bkPrimary, @SoldClick, S(16), PgH - S(46));
end;

constructor TTvLiveForm.Make(ALink: TTvLink);
var
  i: Integer;
begin
  inherited CreateNew(nil);
  Caption := AppName + ' – ' + _('Sự kiện trên TV') + ' – ' + TvLabelOf(Copy(ALink.Base, 8, 200));   // TV nào đang điều khiển
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := Min(S(900), Screen.WorkAreaWidth - S(20));
  ClientHeight := Min(S(620), Screen.WorkAreaHeight - S(50));
  Font.Name := UIFontBody;
  Font.Size := FS(10);
  Color := clWhite;
  KeyPreview := True;
  OnKeyDown := @KeyUp_;
  Ver := -1;
  ImgId := -1;

  Bot := TPanel.Create(Self);
  Bot.Parent := Self;
  Bot.Align := alBottom;
  Bot.Height := S(56);
  Bot.BevelOuter := bvNone;
  Bot.Color := ClrSoft;
  BtnClose := Btn(Bot, _('Đóng'), '', bkLight, @CloseClick, 0, S(11));
  BtnClose.Left := ClientWidth - S(16) - BtnClose.Width;
  BtnHome := Btn(Bot, _('Về màn hình tTVKit'), 'tv', bkLight, @HomeClick, 0, S(11));
  BtnHome.Left := BtnClose.Left - S(8) - BtnHome.Width;
  LState := Lab(Bot, _('Đang nối với TV…'), S(16), S(8), BtnHome.Left - S(28), S(40), ClrMuted);
  LState.Layout := tlCenter;

  Tabs := TSideTabs.Create(Self);
  Tabs.Parent := Self;
  Tabs.Add(_('Vòng quay'), 'sparkles');
  Tabs.Add(_('Khách gửi'), 'qr-code');
  Tabs.Add(_('Gọi số'), 'bell');
  Tabs.Add(_('Đếm giờ'), 'clock');
  Tabs.Add(_('Tỉ số'), 'gauge');
  Tabs.Add(_('Hết món'), 'list-checks');
  Tabs.SetBounds(0, 0, Tabs.NeedWidth(ClientHeight - Bot.Height), ClientHeight - Bot.Height);
  FCaps[0] := _('Vòng quay may mắn');
  FCaps[1] := _('Lời chúc của khách');
  FCaps[2] := _('Gọi số thứ tự');
  FCaps[3] := _('Đếm giờ');
  FCaps[4] := _('Bảng tỉ số');
  FCaps[5] := _('Báo hết món');
  for i := 0 to 5 do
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
  PgH := Max(Pages[0].Height, S(500));
  if PgH > Pages[0].Height then
    PgW := PgW - S(18);
  PgW := Max(PgW, S(600));
  Fill := True;
  for i := 0 to 5 do
    Head(i, FCaps[i]);
  BuildWheel(Pages[0]);
  BuildWall(Pages[1]);
  BuildQueue(Pages[2]);
  BuildTimer(Pages[3]);
  BuildScore(Pages[4]);
  BuildMenu(Pages[5]);
  Fill := False;
  Tabs.OnChange := @TabChange;
  TabChange(nil);
  WheelEdit(nil);
  L := TTvLive.Make(ALink);
  Tm := TTimer.Create(Self);
  Tm.Interval := 200;
  Tm.OnTimer := @Tick;
end;

destructor TTvLiveForm.Destroy;
begin
  Tm.Enabled := False;
  if WheelAt <> 0 then
    SendWheel;
  if St <> nil then
    L.Drain(3000);
  L.Halt;
  L.WaitFor;
  L.Free;
  St.Free;
  inherited Destroy;
end;

procedure TTvLiveForm.Op(const AOp: string; const A: array of const);
var
  o: TJSONObject;
begin
  if Fill then
    Exit;
  o := TJSONObject.Create(A);
  try
    o.Add('op', AOp);
    L.Post('/api/live', o.AsJSON);
  finally
    o.Free;
  end;
end;

{ dòng trạng thái dài (báo lỗi nối TV) thì khung đáy cao thêm cho đủ chữ }
procedure TTvLiveForm.FitState;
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
  // còn chỗ thì cửa sổ cao thêm, nội dung phía trên giữ nguyên
  ClientHeight := Min(ClientHeight + h - Bot.Height, Max(ClientHeight, Screen.WorkAreaHeight - S(40)));
  Bot.Height := h;
  Tabs.Height := ClientHeight - h;
  for i := 0 to High(Pages) do
    Pages[i].Height := ClientHeight - h;
end;

procedure TTvLiveForm.TabChange(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to 5 do
    Pages[i].Visible := i = Tabs.Index;
end;

{ ── nhận trạng thái ── }

{ Phần vòng quay luôn theo TV: điện thoại hoặc PC khác sửa thì ở đây đổi theo, không gửi đè bản cũ lên. Ô đang gõ thì để yên. }
procedure TTvLiveForm.LoadWheel(const It: string);

  procedure Txt(E: TEdit; const V: string);
  begin
    if not E.Focused and (E.Text <> V) then
      E.Text := V;
  end;

var
  a: TJSONArray;
  d: TJSONData;
  i: Integer;
begin
  Txt(ETitle, St.Get('title', ''));
  Txt(EPrize, St.Get('prize', ''));
  CNum.Checked := St.Get('numbers', False);
  if NFrom.Value <> St.Get('from', 1) then
    NFrom.Value := St.Get('from', 1);
  if NTo.Value <> St.Get('to', 100) then
    NTo.Value := St.Get('to', 100);
  CRemove.Checked := St.Get('remove', True);
  CSound.Checked := St.Get('sound', True);
  CJoin.Checked := St.Get('join', False);
  if It <> ItSeen then
  begin
    ItSeen := It;
    a := NamesJson;
    d := GetJSON(Copy(It, 2, MaxInt));
    try
      if a.AsJSON <> d.AsJSON then
      begin
        MNames.Lines.BeginUpdate;
        MNames.Lines.Clear;
        for i := 0 to d.Count - 1 do
          MNames.Lines.Add(d.Items[i].AsString);
        MNames.Lines.EndUpdate;
      end;
    finally
      a.Free;
      d.Free;
    end;
  end;
  WheelEdit(nil);
end;

procedure TTvLiveForm.Tick(Sender: TObject);
var
  v, i: Integer;
  st_, it, mn, e: string;
  d: TJSONData;
begin
  if (WheelAt <> 0) and (GetTickCount64 - WheelAt > 900) then
    SendWheel;
  ShowTimer;
  L.Snap(v, st_, it, mn, e);
  if v = Ver then
    Exit;
  Ver := v;
  if (mn <> '') and not MenuLoaded then
  begin
    MenuLoaded := True;
    MenuText := Copy(mn, 2, MaxInt);
    FillMenu;
  end;
  if st_ <> '' then
  begin
    d := GetJSON(st_);
    FreeAndNil(St);
    St := d as TJSONObject;
    Fill := True;
    try
      if not GotTv then
      begin
        GotTv := True;
        EWall.Text := St.Get('wallTitle', '');
        LastNum := St.Get('number', 0);
        NNum.Value := LastNum;
        NDig.Value := St.Get('digits', 0);
        EPre.Text := St.Get('prefix', '');
        ECounter.Text := St.Get('counter', '');
        CVoice.Checked := St.Get('voice', True);
        ETimer.Text := St.Get('timerName', '');
        ETeamA.Text := St.Get('teamA', '');
        ETeamB.Text := St.Get('teamB', '');
        for i := 0 to 4 do
          if MODES[i] = St.Get('mode', '') then
            Tabs.Index := i;
      end;
      if (WheelAt = 0) and not L.Busy then
        LoadWheel(it);
      Refresh_;
    finally
      Fill := False;
    end;
  end;
  LState.Font.Color := IfThen(e = '', ClrMuted, ClrDanger);
  if e <> '' then
    LState.Caption := e
  else if St = nil then
    LState.Caption := _('Đang nối với TV…')
  else if St.Get('mode', '') = '' then
    LState.Caption := _('TV đang ở màn hình tTVKit.')
  else
    LState.Caption := Format(_('TV đang chiếu kín: %s.'), [FCaps[Max(0, AnsiIndexStr(St.Get('mode', ''), MODES))]]);
  FitState;
end;

{ chỉ thay khi khác, để danh sách không giật và giữ chỗ đang cuộn }
function SetLines(B: TListBox; N: TStrings): Boolean;
begin
  Result := B.Items.Text <> N.Text;
  if Result then
    B.Items.Assign(N);
end;

procedure TTvLiveForm.Refresh_;
var
  i, n: Integer;
  a: TJSONArray;
  t, desk: string;
  sl: TStringList;
begin
  t := St.Get('mode', '');
  for i := 0 to 4 do
    Shows[i].Enabled := MODES[i] <> t;
  BtnHome.Enabled := t <> '';
  // vòng quay
  BtnSpin.Enabled := not St.Get('spinning', False);
  LLeft.Caption := Format(_('Còn trong vòng quay: %d'), [St.Get('left', 0)]);
  n := St.Get('joined', TJSONArray(nil)).Count;
  if n > 0 then
    LLeft.Caption := LLeft.Caption + ' · ' + Format(_('khách tự ghi: %d'), [n]);
  if BtnJoined.Visible <> (n > 0) then
  begin
    BtnJoined.Visible := n > 0;
    i := IfThen(n > 0, S(36), -S(36));
    LWins.Top := LWins.Top + i;
    LstWin.Parent.SetBounds(LstWin.Parent.Left, LstWin.Parent.Top + i, LstWin.Parent.Width, LstWin.Parent.Height - i);
  end;
  a := St.Get('winners', TJSONArray(nil));
  LWins.Caption := Format(_('Người trúng (%d)'), [a.Count]);
  n := LstWin.ItemIndex;
  sl := TStringList.Create;
  for i := 0 to a.Count - 1 do
  begin
    t := IntToStr(a.Count - i) + '. ' + a.Objects[i].Get('name', '');
    if a.Objects[i].Get('prize', '') <> '' then
      t := t + DOT + a.Objects[i].Get('prize', '');
    sl.Add(t);
  end;
  if SetLines(LstWin, sl) and (n < a.Count) then
    LstWin.ItemIndex := n;
  sl.Free;
  // khách
  COpen.Checked := St.Get('open', False);
  CAuto.Checked := St.Get('auto', False);
  if not COpen.Checked then
    LUrl.Caption := _('Bật Nhận lời chúc thì TV hiện mã QR. Khách vào cùng Wi-Fi với TV, quét mã rồi gửi chữ và ảnh, không cần cài app.')
  else
    LUrl.Caption := Format(_('Mã QR hiện khi chiếu kín màn hình, hoặc bật widget QR gửi lời chúc. Địa chỉ: %s'), [St.Get('url', '')]);
  FillMsgs;
  // gọi số
  desk := _('Quầy %s');
  if St.Get('queueOn', False) then
  begin
    LNow.Caption := St.Get('label', '');
    if St.Get('counter', '') <> '' then
      LNow.Caption := LNow.Caption + DASH + Format(desk, [St.Get('counter', '')]);
    if LastNum <> St.Get('number', 0) then
    begin
      LastNum := St.Get('number', 0);
      NNum.Value := LastNum;
    end;
  end
  else
    LNow.Caption := '–';
  t := St.Get('voiceState', '');
  if t = 'ok' then
    LVoice.Caption := _('TV có giọng đọc cho ngôn ngữ đang dùng.')
  else if t <> '' then
    LVoice.Caption := _('TV này chưa có giọng đọc cho ngôn ngữ đang dùng nên chỉ có tiếng chuông. Có thể thêm giọng trong phần Chuyển văn bản thành giọng nói của TV.')
  else
    LVoice.Caption := _('Không phải TV nào cũng có giọng đọc. Gọi thử một số để biết.');
  // đếm giờ
  TimerAt := GetTickCount64;
  ShowTimer;
  BtnHold.Enabled := St.Get('timerOn', False);
  BtnAdd.Enabled := BtnHold.Enabled and not St.Get('timerUp', False);
  BtnHold.Caption := IfThen(St.Get('timerRun', False) or not BtnHold.Enabled, _('Tạm dừng'), _('Chạy tiếp'));
  // tỉ số
  LA.Caption := IntToStr(St.Get('a', 0));
  LB.Caption := IntToStr(St.Get('b', 0));
end;

procedure TTvLiveForm.ShowTimer;
var
  n: Integer;
  t: string;
begin
  if (St = nil) or not St.Get('timerOn', False) then
    t := '–'
  else
  begin
    n := St.Get('timerLeft', 0);
    if St.Get('timerRun', False) then
      n := n - Integer((GetTickCount64 - TimerAt) div 1000);   // bấm giờ lên: TV gửi số âm giảm dần
    t := IfThen((n < 0) and not St.Get('timerUp', False), '+', '');
    n := Abs(n);
    if n >= 3600 then
      t := t + IntToStr(n div 3600) + ':';
    t := t + Format('%.2d:%.2d', [n div 60 mod 60, n mod 60]);
  end;
  if LTimer.Caption <> t then
    LTimer.Caption := t;
end;

function OneLine(const T: string): string;
begin
  Result := Trim(StringReplace(StringReplace(T, #10, ' ', [rfReplaceAll]), #13, '', [rfReplaceAll]));
end;

procedure TTvLiveForm.FillMsgs;
var
  a: TJSONArray;
  i, was, k: Integer;
  m: TJSONObject;
  sl: TStringList;
  shown, wait, pic, t: string;
begin
  shown := _('Đang hiện');
  wait := _('Chờ duyệt');
  pic := '[' + _('ảnh') + '] ';
  a := St.Get('msgs', TJSONArray(nil));
  was := 0;
  if LstMsg.ItemIndex >= 0 then
    was := MsgIds[LstMsg.ItemIndex];
  SetLength(MsgIds, a.Count);
  k := -1;
  sl := TStringList.Create;
  for i := 0 to a.Count - 1 do
  begin
    m := a.Objects[i];
    MsgIds[i] := m.Get('id', 0);
    if MsgIds[i] = was then
      k := i;
    t := IfThen(m.Get('ok', False), shown, wait) + DOT;
    if m.Get('photo', False) then
      t := t + pic;
    if m.Get('name', '') <> '' then
      t := t + m.Get('name', '') + ': ';
    sl.Add(t + OneLine(m.Get('text', '')));
  end;
  SetLines(LstMsg, sl);
  sl.Free;
  if (k < 0) and (a.Count > 0) then
    k := 0;
  if LstMsg.ItemIndex <> k then
    LstMsg.ItemIndex := k;
  Tabs.Mark := -1;
  for i := 0 to a.Count - 1 do
    if not a.Objects[i].Get('ok', False) then
      Tabs.Mark := 1;
  ShowMsg;
end;

procedure TTvLiveForm.ShowMsg;
var
  k, id: Integer;
  m: TJSONObject;
  pic: Boolean;
begin
  k := LstMsg.ItemIndex;
  BtnOk.Enabled := k >= 0;
  BtnDel.Enabled := k >= 0;
  if (k < 0) or (St = nil) then
  begin
    Img.Visible := False;
    LMsg.Caption := IfThen(COpen.Checked, _('Chưa có lời chúc nào.'), '');
    LMsg.Top := Img.Top;
    Exit;
  end;
  m := St.Get('msgs', TJSONArray(nil)).Objects[k];
  id := MsgIds[k];
  pic := m.Get('photo', False) and FileExists(L.PhotoFile(id));
  if pic and (ImgId <> id) then
  try
    Img.Picture.LoadFromFile(L.PhotoFile(id));
    ImgId := id;
  except
    pic := False;
  end;
  Img.Visible := pic;
  LMsg.Top := IfThen(pic, Img.Top + Img.Height + S(10), Img.Top);
  LMsg.Height := PgH - S(58) - LMsg.Top;
  LMsg.Caption := m.Get('text', '') + LineEnding + LineEnding + m.Get('name', '');
  BtnOk.Caption := IfThen(m.Get('ok', False), _('Ẩn khỏi TV'), _('Cho hiện'));
  BtnOk.FitWidth;
  BtnDel.Left := BtnOk.Left + BtnOk.Width + S(8);
end;

procedure TTvLiveForm.FillMenu;
var
  a: TStringArray;
  i, was: Integer;
  t: string;
  sold: Boolean;
begin
  was := LstMenu.ItemIndex;
  MenuRow := nil;
  LstMenu.Items.Clear;
  a := MenuText.Split([#10]);
  for i := 0 to High(a) do
  begin
    t := Trim(a[i]);
    if (t = '') or (t[1] = '#') or (t[Length(t)] = ':') then
      Continue;
    sold := AnsiStartsText('x ', t);
    if sold then
      t := Trim(Copy(t, 3, MaxInt));
    LstMenu.Items.Add(IfThen(sold, '[' + _('Hết') + '] ', '') + OneLine(StringReplace(StringReplace(t, #9, '  ', [rfReplaceAll]), '|', ' ', [rfReplaceAll])));
    SetLength(MenuRow, Length(MenuRow) + 1);
    MenuRow[High(MenuRow)] := i;
  end;
  BtnSold.Enabled := MenuRow <> nil;
  if MenuRow = nil then
    LstMenu.Items.Add(_('TV chưa có thực đơn. Soạn ở thẻ Bố cục, cách bày Thực đơn, rồi gửi sang TV.'));
  LstMenu.ItemIndex := Min(was, High(MenuRow));
end;

procedure TTvLiveForm.SoldClick(Sender: TObject);
var
  a: TStringArray;
  k: Integer;
  t: string;
  o: TJSONObject;
begin
  k := LstMenu.ItemIndex;
  if (k < 0) or (k > High(MenuRow)) then
    Exit;
  a := MenuText.Split([#10]);
  t := Trim(a[MenuRow[k]]);
  if AnsiStartsText('x ', t) then
    t := Trim(Copy(t, 3, MaxInt))
  else
    t := 'x ' + t;
  a[MenuRow[k]] := t;
  MenuText := string.Join(#10, a);
  SoldText := MenuText;
  FillMenu;
  o := TJSONObject.Create(['menu', MenuText]);
  try
    L.Post('/api/menu', o.AsJSON);
  finally
    o.Free;
  end;
end;

{ ── nút bấm ── }

procedure TTvLiveForm.ShowClick(Sender: TObject);
begin
  if WheelAt <> 0 then
    SendWheel;
  Op('show', ['mode', MODES[(Sender as TControl).Tag]]);
end;

procedure TTvLiveForm.HomeClick(Sender: TObject);
begin
  Op('show', ['mode', '']);
end;

procedure TTvLiveForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TTvLiveForm.WheelEdit(Sender: TObject);
var
  num: Boolean;
begin
  if BtnSpin = nil then
    Exit;
  num := CNum.Checked;
  MNames.Visible := not num;
  LNames.Visible := not num;
  NFrom.Visible := num;
  NTo.Visible := num;
  LFrom.Visible := num;
  LTo.Visible := num;
  CJoin.Enabled := not num;
  if not Fill and GotTv then
  begin
    WheelAt := GetTickCount64;
    if Sender = MNames then
      NamesDirty := True;
  end;
end;

function TTvLiveForm.NamesJson: TJSONArray;
var
  i: Integer;
begin
  Result := TJSONArray.Create;
  for i := 0 to Min(MNames.Lines.Count, 5000) - 1 do
    if Trim(MNames.Lines[i]) <> '' then
      Result.Add(Trim(StringReplace(MNames.Lines[i], #9, ' ', [rfReplaceAll])));
end;

procedure TTvLiveForm.SendWheel;
var
  o: TJSONObject;
begin
  WheelAt := 0;
  o := TJSONObject.Create(['op', 'wheel', 'title', ETitle.Text, 'prize', EPrize.Text, 'numbers', CNum.Checked, 'from', NFrom.Value, 'to', NTo.Value,
    'remove', CRemove.Checked, 'sound', CSound.Checked, 'join', CJoin.Checked and CJoin.Enabled]);
  // danh sách chỉ gửi khi sửa ở đây, nếu không sẽ đè danh sách vừa sửa trên điện thoại
  if NamesDirty then
    o.Add('items', NamesJson);
  NamesDirty := False;
  try
    L.Post('/api/live', o.AsJSON);
  finally
    o.Free;
  end;
end;

procedure TTvLiveForm.SpinClick(Sender: TObject);
begin
  if not GotTv then
    Exit;
  if WheelAt <> 0 then
    SendWheel;
  BtnSpin.Enabled := False;
  Op('spin', []);
end;

procedure TTvLiveForm.UnwinClick(Sender: TObject);
begin
  if LstWin.ItemIndex >= 0 then
    Op('unwin', ['i', LstWin.ItemIndex]);
end;

procedure TTvLiveForm.WinCopyClick(Sender: TObject);
var
  a: TJSONArray;
  i: Integer;
  t: string;
begin
  if St = nil then
    Exit;
  // hai cột Tên, Giải – dán thẳng vào Excel; theo thứ tự đã quay
  a := St.Get('winners', TJSONArray(nil));
  t := '';
  for i := a.Count - 1 downto 0 do
    t := t + a.Objects[i].Get('name', '') + #9 + a.Objects[i].Get('prize', '') + LineEnding;
  if t <> '' then
    Clipboard.AsText := t;
end;

procedure TTvLiveForm.GuestNamesClick(Sender: TObject);
var
  a: TJSONArray;
  i: Integer;
  names: string;
begin
  a := St.Get('joined', TJSONArray(nil));
  names := '';
  for i := 0 to Min(a.Count, 40) - 1 do
    names := names + IfThen(i > 0, ', ') + a.Items[i].AsString;
  if a.Count > 40 then
    names := names + '…';
  if MessageDlg(AppName, Format(_('Khách tự ghi (%d): %s'), [a.Count, names]) + LineEnding + LineEnding +
    _('Bỏ hết các tên này khỏi vòng quay?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    Op('joinClear', []);
end;

procedure TTvLiveForm.WinClearClick(Sender: TObject);
begin
  if (LstWin.Count > 0) and (MessageDlg(AppName, _('Xóa danh sách người trúng? Mọi người sẽ có mặt lại trong vòng quay.'), mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    Op('winsClear', []);
end;

procedure TTvLiveForm.GuestEdit(Sender: TObject);
begin
  if Sender = EWall then
    Op('guest', ['title', EWall.Text])
  else
    Op('guest', ['open', COpen.Checked, 'auto', CAuto.Checked]);
end;

procedure TTvLiveForm.MsgPick(Sender: TObject);
begin
  ShowMsg;
end;

procedure TTvLiveForm.MsgOkClick(Sender: TObject);
var
  k: Integer;
begin
  k := LstMsg.ItemIndex;
  if (k >= 0) and (St <> nil) then
    Op('guestOk', ['id', MsgIds[k], 'ok', not St.Get('msgs', TJSONArray(nil)).Objects[k].Get('ok', False)]);
end;

procedure TTvLiveForm.MsgDelClick(Sender: TObject);
begin
  if LstMsg.ItemIndex >= 0 then
    Op('guestDel', ['id', MsgIds[LstMsg.ItemIndex]]);
end;

procedure TTvLiveForm.KeyClick(Sender: TObject);
begin
  if MessageDlg(AppName, _('Đổi mã QR? Ai còn giữ mã cũ sẽ không gửi được nữa, phải quét lại mã mới trên TV.'), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    Op('guestKey', []);
end;

procedure TTvLiveForm.Call(const K: string; V: Integer);
var
  o: TJSONObject;
begin
  if not GotTv then
    Exit;
  o := TJSONObject.Create(['op', 'call', 'prefix', EPre.Text, 'counter', ECounter.Text, 'digits', NDig.Value, 'voice', CVoice.Checked]);
  try
    if K <> '' then
      o.Add(K, V);
    L.Post('/api/live', o.AsJSON);
  finally
    o.Free;
  end;
end;

procedure TTvLiveForm.NextClick(Sender: TObject);
begin
  Call('step', 1);
end;

procedure TTvLiveForm.AgainClick(Sender: TObject);
begin
  Call('', 0);
end;

procedure TTvLiveForm.CallClick(Sender: TObject);
begin
  Call('number', NNum.Value);
end;

procedure TTvLiveForm.QueueOffClick(Sender: TObject);
begin
  Op('queueOff', []);
end;

procedure TTvLiveForm.TimerGoClick(Sender: TObject);
begin
  Op('timer', ['sec', NMin.Value * 60, 'name', ETimer.Text]);
end;

procedure TTvLiveForm.TimerUpClick(Sender: TObject);
begin
  Op('timer', ['up', True, 'name', ETimer.Text]);
end;

procedure TTvLiveForm.HoldClick(Sender: TObject);
begin
  if St <> nil then
    Op('timer', ['run', not St.Get('timerRun', False)]);
end;

procedure TTvLiveForm.AddClick(Sender: TObject);
begin
  Op('timer', ['add', 60]);
end;

procedure TTvLiveForm.TimerOffClick(Sender: TObject);
begin
  Op('timer', ['off', True]);
end;

procedure TTvLiveForm.TeamEdit(Sender: TObject);
begin
  Op('score', ['teamA', ETeamA.Text, 'teamB', ETeamB.Text]);
end;

procedure TTvLiveForm.ScoreClick(Sender: TObject);
const
  KEYS: array[0..1] of string = ('addA', 'addB');
var
  t: Integer;
begin
  t := (Sender as TControl).Tag;
  Op('score', [KEYS[t div 2], (t and 1) * 2 - 1]);
end;

procedure TTvLiveForm.ZeroClick(Sender: TObject);
begin
  Op('score', ['a', 0, 'b', 0]);
end;

procedure TTvLiveForm.ScoreOffClick(Sender: TObject);
begin
  Op('score', ['on', False]);
end;

procedure TTvLiveForm.KeyUp_(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  case Key of
    27: Close;
    120: NextClick(nil);       // F9
    121: AgainClick(nil);      // F10
  else
    Exit;
  end;
  Key := 0;
end;

procedure TvLiveDialog(const Addr, Pin: string; out SoldMenu: string; StartTab: Integer);
var
  f: TTvLiveForm;
  k: TTvLink;
  e: string;
begin
  SoldMenu := '';
  k := TTvLink.Create;
  try
    if not k.SetTarget(Addr, Pin, e) then
    begin
      MessageDlg(AppName, e, mtError, [mbOK], 0);
      Exit;
    end;
    f := TTvLiveForm.Make(k);
    try
      f.Tabs.Index := StartTab;
      f.TabChange(nil);
      f.ShowModal;
      SoldMenu := f.SoldText;
    finally
      f.Free;
    end;
  finally
    k.Free;
  end;
end;

end.

unit tdk_chat;

{ Cửa sổ chat trong một phiên – dùng chung cho máy điều khiển (tdk_rdform) và máy được điều khiển (tdk_remote).
  Không lưu nội dung chat ra đĩa, không ghi vào nhật ký. Enter = gửi, Shift+Enter = xuống dòng. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, StdCtrls, ExtCtrls, LCLType, tdk_ui;

type
  TChatSendFn = function(Sender: TObject; const S: string): Boolean of object;

  TChatForm = class(TForm)
  private
    FLog: TMemo;
    FEdit: TMemo;
    FBtn: TTdkButton;
    FSend: TChatSendFn;
    FPeer: string;
    procedure SendClick(Sender: TObject);
    procedure EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DoResize(Sender: TObject);
  public
    constructor CreateChat(AOwner: TComponent; const APeer: string; ASend: TChatSendFn);
    procedure AddMsg(const Who, Msg: string; Mine: Boolean; At: TDateTime);
    procedure AddNote(const Msg: string);
    { phiên đã đóng: không gửi được nữa (vẫn đọc được tin cũ) }
    procedure Detach;
    { hiện lên khi có tin mới nhưng không giành tiêu điểm khỏi cửa sổ đang dùng }
    procedure ShowQuiet;
    { đổi hàm gửi – tRemote dựng lại khi đổi ngôn ngữ / cỡ chữ: cửa sổ chat giữ nguyên, gắn sang chế độ mới }
    property SendFn: TChatSendFn read FSend write FSend;
  end;

type
  TTalkAnswerFn = procedure(SessId: Integer; Ok: Boolean) of object;

  { máy được điều khiển: máy kia xin đàm thoại → Nghe máy / Từ chối; đang nói → "micro máy này đang bật" + Kết thúc.
    Luôn nổi trên cùng – người dùng máy này luôn thấy khi micro đang mở }
  TTalkForm = class(TForm)
  private
    FMsg: TLabel;
    FYes, FNo: TTdkButton;
    FAnswer: TTalkAnswerFn;
    FState: Integer;
    FPeer: string;
    procedure YesClick(Sender: TObject);
    procedure NoClick(Sender: TObject);
    procedure DoClose(Sender: TObject; var CloseAction: TCloseAction);
  public
    SessId: Integer;
    constructor CreateTalk(AOwner: TComponent; ASess: Integer; const APeer: string; AAnswer: TTalkAnswerFn);
    procedure SetState(St: Integer);
    property State: Integer read FState;
  end;

implementation

uses
  tdk_i18n, tdk_float;

constructor TChatForm.CreateChat(AOwner: TComponent; const APeer: string; ASend: TChatSendFn);
begin
  inherited CreateNew(AOwner);
  FSend := ASend;
  FPeer := APeer;
  Caption := Format(_('Chat – %s'), [APeer]);
  Width := S(420);
  Height := S(460);
  Position := poScreenCenter;
  FormStyle := fsStayOnTop;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  FLog := TMemo.Create(Self);
  FLog.Parent := Self;
  FLog.ReadOnly := True;
  FLog.ScrollBars := ssAutoVertical;
  FLog.WordWrap := True;
  FLog.Color := ClrSoft;
  FEdit := TMemo.Create(Self);
  FEdit.Parent := Self;
  FEdit.WordWrap := True;
  FEdit.ScrollBars := ssNone;
  FEdit.WantReturns := False;
  FEdit.MaxLength := 4096;
  FEdit.OnKeyDown := @EditKeyDown;
  FBtn := TTdkButton.Create(Self);
  FBtn.Parent := Self;
  FBtn.Kind := bkPrimary;
  FBtn.Icon := 'send';
  FBtn.Caption := _('Gửi');
  FBtn.OnClick := @SendClick;
  FBtn.FitWidth;
  OnResize := @DoResize;
  DoResize(nil);
  ActiveControl := FEdit;
end;

procedure TChatForm.DoResize(Sender: TObject);
var
  m, eh: Integer;
begin
  m := S(10);
  eh := S(56);
  FLog.SetBounds(m, m, ClientWidth - 2 * m, ClientHeight - eh - 3 * m);
  FBtn.SetBounds(ClientWidth - m - FBtn.Width, ClientHeight - m - eh + (eh - FBtn.Height) div 2, FBtn.Width, FBtn.Height);
  FEdit.SetBounds(m, ClientHeight - m - eh, FBtn.Left - 2 * m, eh);
end;

procedure TChatForm.AddMsg(const Who, Msg: string; Mine: Boolean; At: TDateTime);
var
  w: string;
begin
  if Mine then
    w := _('Bạn')
  else if Who <> '' then
    w := Who
  else
    w := FPeer;
  FLog.Lines.Add(FormatDateTime('hh:nn', At) + '  ' + w + ':');   {noi18n}
  FLog.Lines.Add('    ' + StringReplace(Msg, LineEnding, LineEnding + '    ', [rfReplaceAll]));
  FLog.SelStart := Length(FLog.Text);
end;

procedure TChatForm.AddNote(const Msg: string);
begin
  FLog.Lines.Add('— ' + Msg);   {noi18n}
  FLog.SelStart := Length(FLog.Text);
end;

procedure TChatForm.SendClick(Sender: TObject);
var
  t: string;
begin
  t := Trim(FEdit.Text);
  if t = '' then
    Exit;
  if Length(t) > 4096 then   // byte UTF-8 (tiếng Việt ~2–3 byte / chữ)
  begin
    AddNote(_('Tin quá dài – chia thành nhiều tin ngắn hơn.'));
    Exit;
  end;
  if (not Assigned(FSend)) or not FSend(Self, t) then
  begin
    AddNote(_('Chưa gửi được: phiên đã đóng hoặc máy kia chưa hỗ trợ chat.'));
    Exit;
  end;
  FEdit.Clear;
  FEdit.SetFocus;
end;

procedure TChatForm.EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and not (ssShift in Shift) then
  begin
    Key := 0;
    SendClick(nil);
  end
  else if (Key = VK_RETURN) and (ssShift in Shift) then
  begin
    Key := 0;
    FEdit.SelText := LineEnding;
  end;
end;

procedure TChatForm.Detach;
begin
  if Assigned(FSend) then
    AddNote(_('Phiên đã kết thúc.'));
  FSend := nil;
  FBtn.Enabled := False;
  FEdit.Enabled := False;
end;

constructor TTalkForm.CreateTalk(AOwner: TComponent; ASess: Integer; const APeer: string; AAnswer: TTalkAnswerFn);
begin
  inherited CreateNew(AOwner);
  SessId := ASess;
  FPeer := APeer;
  FAnswer := AAnswer;
  Caption := _('Đàm thoại');
  BorderStyle := bsDialog;
  FormStyle := fsStayOnTop;
  Position := poScreenCenter;
  Width := S(440);
  Height := S(150);
  Font.Name := UIFontBody;
  Font.Size := FS(10);
  Color := clWhite;
  OnClose := @DoClose;
  FMsg := TLabel.Create(Self);
  FMsg.Parent := Self;
  FMsg.WordWrap := True;
  FMsg.AutoSize := False;
  FMsg.SetBounds(S(16), S(14), Width - S(32), S(60));
  FYes := TTdkButton.Create(Self);
  FYes.Parent := Self;
  FYes.Kind := bkOk;
  FYes.Icon := 'phone';
  FYes.Caption := _('Nghe máy');
  FYes.OnClick := @YesClick;
  FYes.FitWidth;
  FNo := TTdkButton.Create(Self);
  FNo.Parent := Self;
  FNo.Kind := bkWarn;
  FNo.Icon := 'phone-off';
  FNo.Caption := _('Từ chối');
  FNo.OnClick := @NoClick;
  FNo.FitWidth;
  SetState(1);
end;

procedure TTalkForm.SetState(St: Integer);
begin
  FState := St;
  // cuộc gọi mới có thể dùng lại cửa sổ cũ (nút đã khoá sau lần trước) → mở lại nút
  FYes.Enabled := True;
  FNo.Enabled := True;
  if St = 1 then
  begin
    FMsg.Font.Color := ClrText;
    FMsg.Caption := Format(_('%s muốn đàm thoại với bạn. Nghe máy thì micro máy này sẽ bật cho người kia nghe.'), [FPeer]);
    FYes.Visible := True;
    FNo.Caption := _('Từ chối');
  end
  else
  begin
    FMsg.Caption := Format(_('Đang đàm thoại với %s – micro máy này đang bật.'), [FPeer]);
    FMsg.Font.Color := ClrDanger;
    FYes.Visible := False;
    FNo.Caption := _('Kết thúc');
  end;
  FNo.FitWidth;
  FNo.SetBounds(ClientWidth - S(16) - FNo.Width, ClientHeight - S(14) - FNo.Height, FNo.Width, FNo.Height);
  FYes.SetBounds(FNo.Left - S(8) - FYes.Width, FNo.Top, FYes.Width, FYes.Height);
end;

procedure TTalkForm.YesClick(Sender: TObject);
begin
  if Assigned(FAnswer) then
    FAnswer(SessId, True);
  FYes.Enabled := False;
end;

procedure TTalkForm.NoClick(Sender: TObject);
begin
  if Assigned(FAnswer) then
    FAnswer(SessId, False);
  FNo.Enabled := False;
end;

procedure TTalkForm.DoClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  // đóng cửa sổ = từ chối / kết thúc (không để micro mở mà không có cửa sổ báo)
  if Assigned(FAnswer) and FNo.Enabled then
    FAnswer(SessId, False);
  CloseAction := caHide;
end;

procedure TChatForm.ShowQuiet;
begin
  // hiện mà KHÔNG lấy tiêu điểm: đang gõ trong cửa sổ phiên thì phím không nhảy sang ô chat (và không nhả phím giữa chừng)
  if not Visible then
    FloatShow(Self);
end;

end.

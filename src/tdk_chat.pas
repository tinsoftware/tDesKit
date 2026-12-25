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
  end;

implementation

uses
  tdk_i18n;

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

procedure TChatForm.ShowQuiet;
begin
  if not Visible then
    Show
  else
    BringToFront;
end;

end.

{ tDesKit – hộp thoại "Có bản mới" (theo tva_dialogs.UpdateDialog của tVideoAuto / tGKIT mục 7):
  đầu hộp thoại tối, "Có gì mới" cuộn được (ghi chú phát hành bỏ ký hiệu markdown), chân cố định:
  CẬP NHẬT NGAY (hoặc MỞ TRANG TẢI khi bản này không tự thay được) · Để sau · Bỏ qua bản này. }
unit tdk_upddlg;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Graphics, ExtCtrls, StdCtrls,
  tdk_ui, tdk_update;

type
  TUpdChoice = (ucLater, ucUpdate, ucSkip);

function UpdateDialog(const U: TUpdateInfo; CanSelf: Boolean): TUpdChoice;
{ ghi chú markdown → chữ thường dễ đọc }
function PlainNotes(const S: string): string;

implementation

uses
  StrUtils, Math, tdk_brand, tdk_i18n;

type
  TUpdForm = class(TForm)
  private
    FChoice: TUpdChoice;
    procedure BtnUpdate(Sender: TObject);
    procedure BtnLater(Sender: TObject);
    procedure BtnSkip(Sender: TObject);
  end;

procedure TUpdForm.BtnUpdate(Sender: TObject);
begin
  FChoice := ucUpdate;
  ModalResult := mrOk;
end;

procedure TUpdForm.BtnLater(Sender: TObject);
begin
  FChoice := ucLater;
  ModalResult := mrCancel;
end;

procedure TUpdForm.BtnSkip(Sender: TObject);
begin
  FChoice := ucSkip;
  ModalResult := mrOk;
end;

function PlainNotes(const S: string): string;
var
  sl: TStringList;
  i: Integer;
  l: string;
begin
  sl := TStringList.Create;
  try
    sl.Text := S;
    for i := 0 to sl.Count - 1 do
    begin
      l := TrimRight(sl[i]);
      while AnsiStartsStr('#', l) do
        Delete(l, 1, 1);
      l := StringReplace(l, '**', '', [rfReplaceAll]);
      l := StringReplace(l, '`', '', [rfReplaceAll]);
      if l = '---' then
        l := '';
      if AnsiStartsStr('* ', l) then
        l := '- ' + Copy(l, 3, MaxInt);
      sl[i] := Trim(l);
    end;
    Result := Trim(sl.Text);
  finally
    sl.Free;
  end;
end;

function UpdateDialog(const U: TUpdateInfo; CanSelf: Boolean): TUpdChoice;
var
  f: TUpdForm;
  head, foot: TPanel;
  l1, l2: TLabel;
  m: TMemo;
  b: TTdkButton;
  x: Integer;

  function Btn(const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTdkButton;
  begin
    Result := TTdkButton.Create(f);
    Result.Parent := foot;
    Result.Kind := K;
    Result.Icon := AIcon;
    Result.Caption := Cap;
    Result.OnClick := Ev;
    Result.FitWidth;
    x := x - Result.Width;
    Result.SetBounds(x, (foot.Height - Result.Height) div 2, Result.Width, Result.Height);
    x := x - S(8);
  end;

begin
  f := TUpdForm.CreateNew(nil);
  try
    f.FChoice := ucLater;
    f.Caption := AppName + ' – ' + _('Có bản mới');
    f.BorderStyle := bsDialog;
    f.Position := poScreenCenter;
    f.Width := S(600);
    f.Height := Min(S(500), Screen.WorkAreaHeight - S(60));
    f.Font.Name := UIFontBody;
    f.Font.Size := FS(9);
    f.Color := clWhite;

    head := TPanel.Create(f);
    head.Parent := f;
    head.Align := alTop;
    head.Height := S(76);
    head.BevelOuter := bvNone;
    head.Color := ClrNavy;
    l1 := TLabel.Create(f);
    l1.Parent := head;
    l1.Caption := Format(_('Có bản mới: %s %s'), [AppName, U.Version]);
    l1.Font.Name := UIFontHead;
    l1.Font.Style := [fsBold];
    l1.Font.Size := FS(14);
    l1.Font.Color := clWhite;
    l1.SetBounds(S(20), S(12), S(540), S(28));
    l2 := TLabel.Create(f);
    l2.Parent := head;
    l2.Caption := Format(_('Bạn đang dùng bản %s.'), [AppVersion]);
    l2.Font.Color := HexToColor('#94A3B8');
    l2.SetBounds(S(20), S(46), S(540), S(20));

    foot := TPanel.Create(f);
    foot.Parent := f;
    foot.Align := alBottom;
    foot.Height := S(60);
    foot.BevelOuter := bvNone;
    foot.Color := ClrSoft;

    m := TMemo.Create(f);
    m.Parent := f;
    m.Align := alClient;
    m.BorderSpacing.Around := S(16);
    m.ReadOnly := True;
    m.ScrollBars := ssAutoVertical;
    m.WordWrap := True;
    m.BorderStyle := bsNone;
    m.Color := clWhite;
    m.Text := _('Có gì mới') + LineEnding + LineEnding + PlainNotes(U.Notes);

    x := f.ClientWidth - S(16);
    if CanSelf then
      b := Btn(_('CẬP NHẬT NGAY'), 'cloud-download', bkPrimary, @f.BtnUpdate)
    else
      b := Btn(_('MỞ TRANG TẢI'), 'external-link', bkPrimary, @f.BtnUpdate);
    b.Upper := True;
    Btn(_('Để sau'), '', bkLight, @f.BtnLater);
    Btn(_('Bỏ qua bản này'), '', bkGhost, @f.BtnSkip);

    f.ShowModal;
    Result := f.FChoice;
  finally
    f.Free;
  end;
end;

end.

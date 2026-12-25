unit tdk_histform;

{ Lịch sử kết nối tới máy này (DataDir/history.csv – thời điểm, thời lượng, kết quả, tên máy kia, địa chỉ / cách nối).
  Không có mật khẩu hay nội dung phiên. Xoá lịch sử chỉ xoá tệp này. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ComCtrls, ExtCtrls, StdCtrls, Dialogs, tdk_ui;

type
  THistForm = class(TForm)
  private
    FList: TListView;
    FBtnClear, FBtnRefresh: TTdkButton;
    FInfo: TLabel;
    procedure Fill;
    procedure ClearClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure DoResize(Sender: TObject);
  public
    constructor CreateHist(AOwner: TComponent);
  end;

procedure ShowHistory(AOwner: TComponent);

implementation

uses
  tdk_i18n, tdk_sys, tdk_host;

var
  GHist: THistForm = nil;

procedure ShowHistory(AOwner: TComponent);
begin
  if GHist = nil then
    GHist := THistForm.CreateHist(Application);
  GHist.Fill;
  GHist.Show;
  GHist.BringToFront;
end;

constructor THistForm.CreateHist(AOwner: TComponent);

  procedure Col(const T: string; W: Integer);
  var
    c: TListColumn;
  begin
    c := FList.Columns.Add;
    c.Caption := T;
    c.Width := W;
  end;

begin
  inherited CreateNew(AOwner);
  Caption := _('Lịch sử kết nối tới máy này');
  Width := Min(S(820), Screen.WorkAreaWidth - S(40));
  Height := Min(S(520), Screen.WorkAreaHeight - S(40));
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  FList := TListView.Create(Self);
  FList.Parent := Self;
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  Col(_('Thời điểm'), S(140));
  Col(_('Thời lượng'), S(90));
  Col(_('Kết quả'), S(170));
  Col(_('Máy kia'), S(160));
  Col(_('Địa chỉ / cách nối'), S(200));
  FInfo := TLabel.Create(Self);
  FInfo.Parent := Self;
  FInfo.Font.Color := ClrMuted;
  FBtnRefresh := TTdkButton.Create(Self);
  FBtnRefresh.Parent := Self;
  FBtnRefresh.Kind := bkLight;
  FBtnRefresh.Icon := 'refresh-cw';
  FBtnRefresh.Caption := _('Làm mới');
  FBtnRefresh.OnClick := @RefreshClick;
  FBtnRefresh.FitWidth;
  FBtnClear := TTdkButton.Create(Self);
  FBtnClear.Parent := Self;
  FBtnClear.Kind := bkWarn;
  FBtnClear.Icon := 'eraser';
  FBtnClear.Caption := _('Xoá lịch sử');
  FBtnClear.OnClick := @ClearClick;
  FBtnClear.FitWidth;
  OnResize := @DoResize;
  DoResize(nil);
end;

procedure THistForm.DoResize(Sender: TObject);
var
  m: Integer;
begin
  m := S(12);
  FBtnClear.SetBounds(ClientWidth - m - FBtnClear.Width, ClientHeight - m - FBtnClear.Height, FBtnClear.Width, FBtnClear.Height);
  FBtnRefresh.SetBounds(FBtnClear.Left - S(6) - FBtnRefresh.Width, FBtnClear.Top, FBtnRefresh.Width, FBtnRefresh.Height);
  FInfo.SetBounds(m, FBtnClear.Top + (FBtnClear.Height - FInfo.Height) div 2, FBtnRefresh.Left - 2 * m, FInfo.Height);
  FList.SetBounds(m, m, ClientWidth - 2 * m, FBtnClear.Top - 2 * m);
end;

function DurText(Sec: Integer): string;
begin
  if Sec < 60 then
    Result := Format(_('%d giây'), [Sec])
  else if Sec < 3600 then
    Result := Format(_('%d phút'), [Sec div 60])
  else
    Result := Format(_('%d giờ %d phút'), [Sec div 3600, (Sec mod 3600) div 60]);
end;

procedure THistForm.Fill;
var
  h: THistRecs;
  i: Integer;
  it: TListItem;
begin
  h := LoadHistory;
  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    for i := 0 to Min(High(h), 1999) do
    begin
      it := FList.Items.Add;
      it.Caption := FormatDateTime('yyyy-mm-dd hh:nn', h[i].Start);   {noi18n}
      it.SubItems.Add(DurText(Max(0, Round((h[i].Stop - h[i].Start) * 86400))));
      it.SubItems.Add(HistoryResultText(h[i].Result));
      it.SubItems.Add(h[i].Name);
      it.SubItems.Add(h[i].Addr);
    end;
  finally
    FList.Items.EndUpdate;
  end;
  if Length(h) = 0 then
    FInfo.Caption := _('Chưa có kết nối nào tới máy này.')
  else
    FInfo.Caption := Format(_('%d lần kết nối · chỉ lưu trên máy này, không có mật khẩu hay nội dung phiên'), [Length(h)]);
end;

procedure THistForm.RefreshClick(Sender: TObject);
begin
  Fill;
end;

procedure THistForm.ClearClick(Sender: TObject);
begin
  if MessageDlg(_('Xoá toàn bộ lịch sử kết nối tới máy này?'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  ClearHistory;
  Fill;
end;

end.

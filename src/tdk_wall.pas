unit tdk_wall;

{ Bảng nhiều máy: lưới hình thu nhỏ các máy đã tin có lưu mật khẩu cố định (vào được không cần ai bấm Chấp nhận).
  Mỗi ô là một phiên CHỈ XEM nhẹ (5 khung/giây, rộng ≤ 480, chất lượng Nhanh, không âm thanh) – máy kia vẫn hiện dải báo như mọi phiên.
  Bấm đúp một ô = mở phiên điều khiển đầy đủ (cửa sổ riêng). Mất kết nối → tự nối lại sau 15 giây.
  Luồng nền không gọi giao diện: bộ đếm giờ hỏi khung hình / trạng thái từng TRemoteClient. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, GraphType, IntfGraphics, tdk_ui, tdk_client;

type
  TWallTile = class(TCustomControl)
  private
    FClient: TRemoteClient;
    FBmp: TBitmap;
    FBuf: TBytes;
    FSeq: Integer;
    FName, FTarget, FPass, FFp: string;
    FRetryAt: QWord;
    FHasFrame: Boolean;
    procedure Connect;
    procedure Drop;
  protected
    procedure Paint; override;
  public
    constructor CreateTile(AOwner: TComponent; const AName, ATarget, APass, AFp: string);
    destructor Destroy; override;
    procedure Tick;
    property OnDblClick;
  end;

  TWallForm = class(TForm)
  private
    FTiles: TList;
    FTop: TPanel;
    FInfo: TLabel;
    FBtnRefresh: TTdkButton;
    FGrid: TPanel;
    FTimer: TTimer;
    FHidden: Integer;
    procedure Build;
    procedure Clear;
    procedure DoTick(Sender: TObject);
    procedure DoLayout(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure TileDbl(Sender: TObject);
    procedure DoClose(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor CreateWall(AOwner: TComponent);
    destructor Destroy; override;
  end;

procedure ShowWall;

implementation

uses
  LazUTF8, tdk_i18n, tdk_sys, tdk_proto, tdk_rdform;

const
  MAX_TILES = 16;

var
  GWall: TWallForm = nil;

procedure ShowWall;
begin
  if GWall = nil then
    GWall := TWallForm.CreateWall(Application)
  else if GWall.FTiles.Count = 0 then
    GWall.Build;
  GWall.Show;
  GWall.BringToFront;
end;

{ ---------------- ô ---------------- }

constructor TWallTile.CreateTile(AOwner: TComponent; const AName, ATarget, APass, AFp: string);
begin
  FFp := AFp;
  inherited Create(AOwner);
  FName := AName;
  FTarget := ATarget;
  FPass := APass;
  FBmp := TBitmap.Create;
  Color := ClrNavy;
  Cursor := crHandPoint;
  Hint := Format(_('%s – bấm đúp để điều khiển'), [AName]);
  ShowHint := True;
  Connect;
end;

destructor TWallTile.Destroy;
begin
  Drop;
  FBmp.Free;
  inherited Destroy;
end;

procedure TWallTile.Connect;
var
  h: string;
  p: Integer;
begin
  Drop;
  SplitHostPort(FTarget, h, p);
  FClient := TRemoteClient.Create;
  FClient.Host := h;
  FClient.Port := p;
  FClient.Password := FPass;
  FClient.ExpectFp := FFp;   // mật khẩu đã lưu chỉ gửi cho đúng máy đã lưu
  FClient.ViewOnly := True;        // bảng chỉ xem – điều khiển thì mở phiên riêng
  FClient.RememberPass := False;
  FClient.Quality := 0;
  FClient.Fps := 5;
  FClient.MaxW := 480;
  FClient.SetAudioOn(False);
  FClient.Go;
  FRetryAt := 0;
end;

procedure TWallTile.Drop;
begin
  if FClient = nil then
    Exit;
  FreeClientLater(FClient);
end;

procedure TWallTile.Tick;
var
  raw: TRawImage;
  w, h: Integer;
begin
  if FClient = nil then
    Exit;
  if FClient.State = csClosed then
  begin
    // sai mật khẩu → máy điều khiển đã xoá mật khẩu đã lưu: KHÔNG thử lại (mỗi 15 giây một lần sai → máy kia khoá địa chỉ này
    // tới cả giờ, chặn luôn người dùng tự kết nối). Đợi bấm Làm mới sau khi lưu lại mật khẩu
    if (FFp <> '') and (SavedPassword(FFp) = '') then
    begin
      Invalidate;
      Exit;
    end;
    // mất kết nối / máy tắt: thử lại sau 15 giây
    if FRetryAt = 0 then
      FRetryAt := GetTickCount64 + 15000
    else if GetTickCount64 >= FRetryAt then
      Connect;
    Invalidate;
    Exit;
  end;
  if FClient.Grab(FBuf, FSeq, w, h) and (w > 0) and (h > 0) and (Length(FBuf) >= w * h * 4) then
  begin
    raw.Init;
    raw.Description.Init_BPP32_B8G8R8_BIO_TTB(w, h);
    raw.Data := @FBuf[0];
    raw.DataSize := w * h * 4;
    FBmp.LoadFromRawImage(raw, False);
    FHasFrame := True;
    Invalidate;
  end;
end;

procedure TWallTile.Paint;
var
  r: TRect;
  sc: Double;
  dw, dh, bh: Integer;
  st, line: string;
begin
  Canvas.Brush.Color := ClrNavy;
  Canvas.FillRect(ClientRect);
  bh := S(26);
  r := Rect(0, 0, ClientWidth, ClientHeight - bh);
  if FHasFrame and (FBmp.Width > 0) then
  begin
    sc := Min((r.Right - r.Left) / FBmp.Width, (r.Bottom - r.Top) / FBmp.Height);
    dw := Max(1, Round(FBmp.Width * sc));
    dh := Max(1, Round(FBmp.Height * sc));
    Canvas.StretchDraw(Rect((ClientWidth - dw) div 2, (r.Bottom - dh) div 2, (ClientWidth - dw) div 2 + dw, (r.Bottom - dh) div 2 + dh), FBmp);
  end;
  // dòng dưới: tên · trạng thái
  if FClient = nil then
    st := ''
  else
    case FClient.State of
      csActive: if FHasFrame then st := Format('%.1f Mbps', [FClient.Kbps / 1000]) else st := _('Chờ hình…');   {noi18n}
      csClosed:
        if FClient.ErrText <> '' then st := FClient.ErrText else st := _('Mất kết nối – thử lại sau 15 giây');
    else
      st := _('Đang kết nối…');
    end;
  Canvas.Brush.Color := ClrNavy2;
  Canvas.FillRect(Rect(0, ClientHeight - bh, ClientWidth, ClientHeight));
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Size := FS(9);
  Canvas.Font.Color := clWhite;
  Canvas.Font.Style := [fsBold];
  Canvas.TextOut(S(8), ClientHeight - bh + (bh - Canvas.TextHeight('Ag')) div 2, FName);
  Canvas.Font.Style := [];
  if (FClient <> nil) and (FClient.State = csClosed) then
    Canvas.Font.Color := ClrWarn
  else
    Canvas.Font.Color := $00C8C8C8;
  line := st;
  while (UTF8Length(line) > 3) and (Canvas.TextWidth(line) > ClientWidth - Canvas.TextWidth(FName) - S(28)) do
    line := UTF8Copy(line, 1, UTF8Length(line) - 2) + '…';   // cắt theo ký tự (không chẻ đôi chữ có dấu)   {noi18n}
  Canvas.TextOut(ClientWidth - S(8) - Canvas.TextWidth(line), ClientHeight - bh + (bh - Canvas.TextHeight('Ag')) div 2, line);
end;

{ ---------------- cửa sổ ---------------- }

constructor TWallForm.CreateWall(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := _('Bảng nhiều máy');
  Width := Min(S(1200), Screen.WorkAreaWidth - S(40));
  Height := Min(S(780), Screen.WorkAreaHeight - S(40));
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := ClrSoft;
  OnClose := @DoClose;
  FTiles := TList.Create;
  FTop := TPanel.Create(Self);
  FTop.Parent := Self;
  FTop.Align := alTop;
  FTop.Height := S(48);
  FTop.BevelOuter := bvNone;
  FTop.Color := clWhite;
  FBtnRefresh := TTdkButton.Create(Self);
  FBtnRefresh.Parent := FTop;
  FBtnRefresh.Kind := bkLight;
  FBtnRefresh.Icon := 'refresh-cw';
  FBtnRefresh.Caption := _('Làm mới');
  FBtnRefresh.OnClick := @RefreshClick;
  FBtnRefresh.FitWidth;
  FBtnRefresh.SetBounds(S(12), (S(48) - FBtnRefresh.Height) div 2, FBtnRefresh.Width, FBtnRefresh.Height);
  FInfo := TLabel.Create(Self);
  FInfo.Parent := FTop;
  FInfo.Font.Color := ClrMuted;
  FInfo.SetBounds(FBtnRefresh.Left + FBtnRefresh.Width + S(14), (S(48) - S(18)) div 2, S(900), S(18));
  FGrid := TPanel.Create(Self);
  FGrid.Parent := Self;
  FGrid.Align := alClient;
  FGrid.BevelOuter := bvNone;
  FGrid.Color := ClrSoft;
  FGrid.OnResize := @DoLayout;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 120;
  FTimer.OnTimer := @DoTick;
  Build;
end;

destructor TWallForm.Destroy;
begin
  FTimer.Enabled := False;
  Clear;
  FTiles.Free;
  if GWall = Self then
    GWall := nil;
  inherited Destroy;
end;

procedure TWallForm.Clear;
var
  i: Integer;
begin
  for i := 0 to FTiles.Count - 1 do
    TWallTile(FTiles[i]).Free;
  FTiles.Clear;
end;

{ máy đã tin (known_hosts.txt) có mật khẩu cố định đã lưu; nhắm bằng ID (đi được cả qua Internet) hoặc địa chỉ cuối }
procedure TWallForm.Build;
var
  L: TStringList;
  i: Integer;
  p: TStringArray;
  pw, tgt: string;
  t: TWallTile;
begin
  Clear;
  FHidden := 0;
  L := TStringList.Create;
  try
    if FileExists(IncludeTrailingPathDelimiter(DataDir) + 'known_hosts.txt') then   {noi18n}
      L.LoadFromFile(IncludeTrailingPathDelimiter(DataDir) + 'known_hosts.txt');   {noi18n}
    for i := 0 to L.Count - 1 do
    begin
      p := L[i].Split([#9]);
      if Length(p) < 3 then
        Continue;
      pw := SavedPassword(p[0]);
      if (pw = '') or (FTiles.Count >= MAX_TILES) then
      begin
        Inc(FHidden);
        Continue;
      end;
      if (Length(p) > 3) and (p[3] <> '') then tgt := p[3] else tgt := p[2];
      t := TWallTile.CreateTile(Self, p[1], tgt, pw, p[0]);
      t.Parent := FGrid;
      t.OnDblClick := @TileDbl;
      FTiles.Add(t);
    end;
  finally
    L.Free;
  end;
  if FTiles.Count = 0 then
    FInfo.Caption := _('Chưa có máy nào: bảng chỉ hiện máy đã tin có lưu mật khẩu cố định (kết nối một lần bằng mật khẩu cố định, tích Nhớ mật khẩu).')
  else
  begin
    FInfo.Caption := Format(_('%d máy · chỉ xem, 5 khung/giây · bấm đúp một máy để điều khiển'), [FTiles.Count]);
    if FHidden > 0 then
      FInfo.Caption := FInfo.Caption + ' · ' + Format(_('%d máy chưa lưu mật khẩu cố định không hiện'), [FHidden]);
  end;
  DoLayout(nil);
  FTimer.Enabled := True;
end;

procedure TWallForm.DoLayout(Sender: TObject);
var
  n, cols, rows, i, w, h, m: Integer;
begin
  n := FTiles.Count;
  if n = 0 then
    Exit;
  m := S(10);
  cols := Ceil(Sqrt(n * FGrid.ClientWidth / Max(1, FGrid.ClientHeight) * 9 / 16));   // ô gần 16:9
  cols := EnsureRange(cols, 1, n);
  rows := Ceil(n / cols);
  w := (FGrid.ClientWidth - m * (cols + 1)) div cols;
  h := (FGrid.ClientHeight - m * (rows + 1)) div rows;
  for i := 0 to n - 1 do
    TWallTile(FTiles[i]).SetBounds(m + (i mod cols) * (w + m), m + (i div cols) * (h + m), w, h);
end;

procedure TWallForm.DoTick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to FTiles.Count - 1 do
    TWallTile(FTiles[i]).Tick;
end;

procedure TWallForm.RefreshClick(Sender: TObject);
begin
  Build;
end;

procedure TWallForm.TileDbl(Sender: TObject);
var
  t: TWallTile;
  f: TRemoteForm;
begin
  t := TWallTile(Sender);
  f := TRemoteForm.CreateSession(Application, t.FTarget, t.FPass, False, 1, True, t.FFp);
  f.Show;
end;

procedure TWallForm.DoClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  // đóng bảng = ngắt mọi phiên chỉ xem (không giữ kết nối ngầm)
  FTimer.Enabled := False;
  Clear;
  CloseAction := caHide;
end;

end.

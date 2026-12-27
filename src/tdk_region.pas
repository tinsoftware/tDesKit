{ tDesKit – chọn vùng trên màn hình (Region Selection – spec mục 7.2, dùng chung cho Quay màn hình và sau này Chụp màn hình).
  Chụp sẵn desktop ảo bằng ffmpeg (đúng pixel vật lý, cả toạ độ âm), phủ toàn bộ các màn hình: phần ngoài vùng làm tối, vùng chọn
  sáng, viền + kích thước / toạ độ. Kéo để vẽ vùng, kéo bên trong để di chuyển, kéo 8 điểm neo để đổi cỡ, mũi tên tinh chỉnh 1 px
  (Shift: 10 px, Ctrl: đổi cỡ), Enter / bấm đúp xác nhận, Esc huỷ. Khoá tỉ lệ khi khung xuất có tỉ lệ (VD 9:16). }
unit tdk_region;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Forms, Controls, Graphics, LCLType, LCLIntf, tdk_capture;

{ True nếu người dùng chọn xong; R theo toạ độ desktop ảo. AspW / AspH > 0: khoá tỉ lệ. Start: vùng gợi ý ban đầu (W = 0: không có) }
function PickRegion(var R: TCapRect; AspW, AspH: Integer; out Err: string): Boolean;
{ chụp một khung vùng R ra tệp PNG (ffmpeg) }
function GrabRegionPng(const R: TCapRect; const FN: string; out Err: string): Boolean;

implementation

uses
  tdk_ui, tdk_i18n, tdk_media, tdk_tools, tdk_sys;

type
  TDrag = (dgNone, dgNew, dgMove, dgL, dgR, dgT, dgB, dgLT, dgRT, dgLB, dgRB);

  TRegionForm = class(TForm)
  private
    FShot, FDim: TBitmap;
    FVD: TCapRect;
    FSel: TRect;
    FHas: Boolean;
    FDrag: TDrag;
    FAnchor: TPoint;
    FOrig: TRect;
    FAspW, FAspH: Integer;
    function HitTest(X, Y: Integer): TDrag;
    procedure Norm;
    procedure ApplyAspect(Moving: TDrag);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DblClick; override;
  public
    constructor CreateRegion(const VD: TCapRect; Shot: TBitmap; const Start: TCapRect; AspW, AspH: Integer);
    destructor Destroy; override;
  end;

function GrabRegionPng(const R: TCapRect; const FN: string; out Err: string): Boolean;
var
  a, inp: TStringArray;
  flt: string;
  i: Integer;
begin
  inp := CaptureInputArgs(R, 5, False, flt);
  a := ['-hide_banner', '-loglevel', 'error', '-y'];
  for i := 0 to High(inp) do
    a := Concat(a, [inp[i]]);
  if flt <> '' then
    a := Concat(a, ['-vf', flt]);
  a := Concat(a, ['-frames:v', '1', FN]);
  Result := FFRun(a, Err) and FileExists(FN);
end;

function PickRegion(var R: TCapRect; AspW, AspH: Integer; out Err: string): Boolean;
var
  vd: TCapRect;
  fn: string;
  png: TPortableNetworkGraphic;
  bmp: TBitmap;
  f: TRegionForm;
begin
  Result := False;
  Err := '';
  vd := VirtualDesktop(ListMonitors);
  if (vd.W <= 0) or (vd.H <= 0) then
  begin
    Err := _('Không đọc được màn hình.');
    Exit;
  end;
  fn := TempName('.png');
  if not GrabRegionPng(vd, fn, Err) then
    Exit;
  png := TPortableNetworkGraphic.Create;
  bmp := TBitmap.Create;
  try
    try
      png.LoadFromFile(fn);
      bmp.SetSize(png.Width, png.Height);
      bmp.Canvas.Draw(0, 0, png);
    except
      FreeAndNil(bmp);   // ảnh chụp hỏng – không rò bitmap
      raise;
    end;
  finally
    png.Free;
    DeleteFile(fn);
  end;
  f := TRegionForm.CreateRegion(vd, bmp, R, AspW, AspH);
  try
    if (f.ShowModal = mrOk) and f.FHas then
    begin
      R := CapRect(vd.X + f.FSel.Left, vd.Y + f.FSel.Top, f.FSel.Right - f.FSel.Left, f.FSel.Bottom - f.FSel.Top);
      Result := (R.W >= 16) and (R.H >= 16);
      if not Result then
        Err := _('Vùng quá nhỏ (tối thiểu 16 × 16).');
    end;
  finally
    f.Free;
  end;
end;

{ ---------------- TRegionForm ---------------- }

{ làm tối ảnh (nhân ~45 % từng kênh màu, giữ kênh alpha) – thao tác thẳng trên dữ liệu thô cho nhanh }
procedure DarkenBitmap(B: TBitmap);
var
  p: PByte;
  n, i, bpp, ab: PtrUInt;
begin
  bpp := B.RawImage.Description.BitsPerPixel;
  if not (bpp in [24, 32]) then
    Exit;
  ab := High(PtrUInt);
  if (bpp = 32) and (B.RawImage.Description.AlphaPrec > 0) then
    ab := B.RawImage.Description.AlphaShift div 8;
  B.BeginUpdate(False);
  try
    p := B.RawImage.Data;
    n := B.RawImage.DataSize;
    for i := 0 to n - 1 do
      if (bpp <> 32) or (i mod 4 <> ab) then
        p[i] := (p[i] * 115) shr 8;
  finally
    B.EndUpdate(False);
  end;
end;

constructor TRegionForm.CreateRegion(const VD: TCapRect; Shot: TBitmap; const Start: TCapRect; AspW, AspH: Integer);
begin
  inherited CreateNew(nil);
  FVD := VD;
  FShot := Shot;
  FAspW := AspW;
  FAspH := AspH;
  BorderStyle := bsNone;
  FormStyle := fsStayOnTop;
  ShowInTaskBar := stNever;
  KeyPreview := True;
  Cursor := crCross;
  DoubleBuffered := True;
  SetBounds(VD.X, VD.Y, VD.W, VD.H);
  // bản làm tối của ảnh chụp (ngoài vùng chọn)
  FDim := TBitmap.Create;
  FDim.SetSize(Shot.Width, Shot.Height);
  FDim.Canvas.Draw(0, 0, Shot);
  DarkenBitmap(FDim);
  if (Start.W > 0) and (Start.H > 0) then
  begin
    FSel := Rect(Start.X - VD.X, Start.Y - VD.Y, Start.X - VD.X + Start.W, Start.Y - VD.Y + Start.H);
    FHas := True;
    Norm;
  end;
end;

destructor TRegionForm.Destroy;
begin
  FDim.Free;
  FShot.Free;
  inherited Destroy;
end;

procedure TRegionForm.Norm;
var
  t: Integer;
begin
  if FSel.Right < FSel.Left then
  begin
    t := FSel.Left;
    FSel.Left := FSel.Right;
    FSel.Right := t;
  end;
  if FSel.Bottom < FSel.Top then
  begin
    t := FSel.Top;
    FSel.Top := FSel.Bottom;
    FSel.Bottom := t;
  end;
  FSel.Left := EnsureRange(FSel.Left, 0, FVD.W);
  FSel.Right := EnsureRange(FSel.Right, 0, FVD.W);
  FSel.Top := EnsureRange(FSel.Top, 0, FVD.H);
  FSel.Bottom := EnsureRange(FSel.Bottom, 0, FVD.H);
end;

procedure TRegionForm.ApplyAspect(Moving: TDrag);
var
  w, h: Integer;
begin
  if (FAspW <= 0) or (FAspH <= 0) then
    Exit;
  // kéo cạnh trên / dưới: chiều cao do người dùng chọn → chiều rộng theo tỉ lệ (không thì cạnh dưới kéo không nhúc nhích)
  if Moving in [dgT, dgB] then
  begin
    h := FSel.Bottom - FSel.Top;
    w := Round(Abs(h) * FAspW / FAspH);
    FSel.Right := FSel.Left + w;
    Exit;
  end;
  w := FSel.Right - FSel.Left;
  h := Round(Abs(w) * FAspH / FAspW);
  if Moving in [dgT, dgLT, dgRT] then
    FSel.Top := FSel.Bottom - h
  else
    FSel.Bottom := FSel.Top + Sign(FSel.Bottom - FSel.Top + 0.5) * h;
end;

function TRegionForm.HitTest(X, Y: Integer): TDrag;
var
  g: Integer;
  nl, nr, nt, nb: Boolean;
begin
  Result := dgNew;
  if not FHas then
    Exit;
  g := S(6);
  nl := Abs(X - FSel.Left) <= g;
  nr := Abs(X - FSel.Right) <= g;
  nt := Abs(Y - FSel.Top) <= g;
  nb := Abs(Y - FSel.Bottom) <= g;
  if (X < FSel.Left - g) or (X > FSel.Right + g) or (Y < FSel.Top - g) or (Y > FSel.Bottom + g) then
    Exit(dgNew);
  if nl and nt then Exit(dgLT);
  if nr and nt then Exit(dgRT);
  if nl and nb then Exit(dgLB);
  if nr and nb then Exit(dgRB);
  if nl then Exit(dgL);
  if nr then Exit(dgR);
  if nt then Exit(dgT);
  if nb then Exit(dgB);
  Result := dgMove;
end;

procedure TRegionForm.Paint;
var
  r: TRect;
  t: string;
  tw, th, k, cx, cy: Integer;
begin
  Canvas.Draw(0, 0, FDim);
  if FHas then
  begin
    r := FSel;
    Canvas.CopyRect(r, FShot.Canvas, r);
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Color := $003C3CF8;   // đỏ
    Canvas.Pen.Width := 2;
    Canvas.Rectangle(r.Left - 1, r.Top - 1, r.Right + 1, r.Bottom + 1);
    Canvas.Pen.Width := 1;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := clWhite;
    cx := (r.Left + r.Right) div 2;
    cy := (r.Top + r.Bottom) div 2;
    k := S(4);
    Canvas.Rectangle(r.Left - k, r.Top - k, r.Left + k, r.Top + k);
    Canvas.Rectangle(r.Right - k, r.Top - k, r.Right + k, r.Top + k);
    Canvas.Rectangle(r.Left - k, r.Bottom - k, r.Left + k, r.Bottom + k);
    Canvas.Rectangle(r.Right - k, r.Bottom - k, r.Right + k, r.Bottom + k);
    Canvas.Rectangle(cx - k, r.Top - k, cx + k, r.Top + k);
    Canvas.Rectangle(cx - k, r.Bottom - k, cx + k, r.Bottom + k);
    Canvas.Rectangle(r.Left - k, cy - k, r.Left + k, cy + k);
    Canvas.Rectangle(r.Right - k, cy - k, r.Right + k, cy + k);
    t := Format('%d × %d   ·   X %d  Y %d', [r.Right - r.Left, r.Bottom - r.Top, FVD.X + r.Left, FVD.Y + r.Top]);   {noi18n}
  end
  else
    t := _('Kéo chuột để chọn vùng quay · Enter: xong · Esc: huỷ');
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Size := FS(11);
  Canvas.Font.Color := clWhite;
  tw := Canvas.TextWidth(t) + S(20);
  th := Canvas.TextHeight(t) + S(10);
  if FHas then
  begin
    r := Rect(FSel.Left, FSel.Top - th - S(8), FSel.Left + tw, FSel.Top - S(8));
    if r.Top < 0 then
      Types.OffsetRect(r, 0, FSel.Bottom - r.Top + S(8));
  end
  else
    r := Rect((ClientWidth - tw) div 2, S(40), (ClientWidth + tw) div 2, S(40) + th);
  Canvas.Brush.Color := $002A1E0F;
  Canvas.FillRect(r);
  Canvas.Brush.Style := bsClear;
  Canvas.TextOut(r.Left + S(10), r.Top + S(5), t);
  Canvas.Brush.Style := bsSolid;
  if FHas then
  begin
    t := _('Enter: xong · Esc: huỷ · mũi tên: dịch 1 px (Shift 10 px, Ctrl đổi cỡ)');
    Canvas.Font.Size := FS(9);
    tw := Canvas.TextWidth(t) + S(20);
    r := Rect((ClientWidth - tw) div 2, ClientHeight - S(60), (ClientWidth + tw) div 2, ClientHeight - S(32));
    Canvas.Brush.Color := $002A1E0F;
    Canvas.FillRect(r);
    Canvas.Brush.Style := bsClear;
    Canvas.TextOut(r.Left + S(10), r.Top + S(4), t);
    Canvas.Brush.Style := bsSolid;
  end;
end;

procedure TRegionForm.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbRight then
  begin
    ModalResult := mrCancel;
    Exit;
  end;
  if Button <> mbLeft then
    Exit;
  FDrag := HitTest(X, Y);
  FAnchor := Point(X, Y);
  FOrig := FSel;
  if FDrag = dgNew then
  begin
    FSel := Rect(X, Y, X, Y);
    FHas := True;
  end;
end;

procedure TRegionForm.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  dx, dy, w, h: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if FDrag = dgNone then
  begin
    case HitTest(X, Y) of
      dgMove: Cursor := crSizeAll;
      dgL, dgR: Cursor := crSizeWE;
      dgT, dgB: Cursor := crSizeNS;
      dgLT, dgRB: Cursor := crSizeNWSE;
      dgRT, dgLB: Cursor := crSizeNESW;
    else
      Cursor := crCross;
    end;
    Exit;
  end;
  dx := X - FAnchor.X;
  dy := Y - FAnchor.Y;
  FSel := FOrig;
  case FDrag of
    dgNew:
      begin
        FSel := Rect(FAnchor.X, FAnchor.Y, X, Y);
        ApplyAspect(dgNew);
      end;
    dgMove:
      begin
        w := FOrig.Right - FOrig.Left;
        h := FOrig.Bottom - FOrig.Top;
        FSel.Left := EnsureRange(FOrig.Left + dx, 0, FVD.W - w);
        FSel.Top := EnsureRange(FOrig.Top + dy, 0, FVD.H - h);
        FSel.Right := FSel.Left + w;
        FSel.Bottom := FSel.Top + h;
      end;
    dgL: FSel.Left := FOrig.Left + dx;
    dgR: FSel.Right := FOrig.Right + dx;
    dgT: FSel.Top := FOrig.Top + dy;
    dgB: FSel.Bottom := FOrig.Bottom + dy;
    dgLT: begin FSel.Left := FOrig.Left + dx; FSel.Top := FOrig.Top + dy; end;
    dgRT: begin FSel.Right := FOrig.Right + dx; FSel.Top := FOrig.Top + dy; end;
    dgLB: begin FSel.Left := FOrig.Left + dx; FSel.Bottom := FOrig.Bottom + dy; end;
    dgRB: begin FSel.Right := FOrig.Right + dx; FSel.Bottom := FOrig.Bottom + dy; end;
  end;
  if FDrag in [dgL, dgR, dgT, dgB, dgLT, dgRT, dgLB, dgRB] then
    ApplyAspect(FDrag);
  if FDrag <> dgNew then
    Norm;
  Invalidate;
end;

procedure TRegionForm.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDrag := dgNone;
  Norm;
  Invalidate;
end;

procedure TRegionForm.DblClick;
begin
  inherited DblClick;
  if FHas then
    ModalResult := mrOk;
end;

procedure TRegionForm.KeyDown(var Key: Word; Shift: TShiftState);
var
  st: Integer;
begin
  inherited KeyDown(Key, Shift);
  st := IfThen(ssShift in Shift, 10, 1);
  case Key of
    VK_ESCAPE: ModalResult := mrCancel;
    VK_RETURN: if FHas then ModalResult := mrOk;
    VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN:
      if FHas then
      begin
        if ssCtrl in Shift then
        begin
          case Key of
            VK_LEFT: Dec(FSel.Right, st);
            VK_RIGHT: Inc(FSel.Right, st);
            VK_UP: Dec(FSel.Bottom, st);
            VK_DOWN: Inc(FSel.Bottom, st);
          end;
          ApplyAspect(dgR);
        end
        else
          case Key of
            VK_LEFT: Types.OffsetRect(FSel, -Min(st, FSel.Left), 0);
            VK_RIGHT: Types.OffsetRect(FSel, Min(st, FVD.W - FSel.Right), 0);
            VK_UP: Types.OffsetRect(FSel, 0, -Min(st, FSel.Top));
            VK_DOWN: Types.OffsetRect(FSel, 0, Min(st, FVD.H - FSel.Bottom));
          end;
        Norm;
        Invalidate;
      end;
  end;
  Key := 0;
end;

end.

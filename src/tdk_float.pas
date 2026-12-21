{ tDesKit – hiện / ẩn cửa sổ nổi (dải báo đang bị điều khiển, ô ● REC) mà KHÔNG lấy tiêu điểm bàn phím của cửa sổ người dùng
  đang làm việc. Windows: SetWindowPos + SWP_NOACTIVATE (cửa sổ luôn trên cùng); nơi khác: hiện rồi trả tiêu điểm cho cửa sổ trước. }
unit tdk_float;

{$mode objfpc}{$H+}

interface

uses
  Forms;

procedure FloatShow(F: TForm);
procedure FloatHide(F: TForm);
function FloatVisible(F: TForm): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF LCLGTK2}gtk2,{$ENDIF}
  Controls;

{$IFDEF WINDOWS}
procedure FloatShow(F: TForm);
begin
  if F.Tag = 1 then
    Exit;
  F.HandleNeeded;
  SetWindowPos(F.Handle, HWND_TOPMOST, F.Left, F.Top, F.Width, F.Height, SWP_NOACTIVATE or SWP_SHOWWINDOW);
  F.Tag := 1;
end;

procedure FloatHide(F: TForm);
begin
  if F.Tag <> 1 then
    Exit;
  ShowWindow(F.Handle, SW_HIDE);
  F.Tag := 0;
end;

function FloatVisible(F: TForm): Boolean;
begin
  Result := F.Tag = 1;
end;
{$ELSE}
procedure FloatShow(F: TForm);
var
  prev: TCustomForm;
begin
  if F.Visible then
    Exit;
  prev := Screen.ActiveCustomForm;
  {$IFDEF LCLGTK2}
  // cửa sổ không nhận tiêu điểm bàn phím, không lấy tiêu điểm khi hiện
  F.HandleNeeded;
  gtk_window_set_accept_focus(PGtkWindow(F.Handle), False);
  gtk_window_set_focus_on_map(PGtkWindow(F.Handle), False);
  {$ENDIF}
  F.Show;
  if (prev <> nil) and (prev <> F) and prev.Visible and prev.CanFocus then
    prev.SetFocus;
end;

procedure FloatHide(F: TForm);
begin
  F.Hide;
end;

function FloatVisible(F: TForm): Boolean;
begin
  Result := F.Visible;
end;
{$ENDIF}

end.

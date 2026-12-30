{ tDesKit – chụp / khôi phục trạng thái giao diện khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ áp dụng ngay).

  Cách làm chung (dùng lại được cho app tKit khác): duyệt cây component theo chủ sở hữu (Owner), đặt cho mỗi
  component một "đường dẫn" = chuỗi <lớp>#<thứ tự trong các anh em cùng lớp> từ form xuống, VD
  'TPanel#3/TTdkCombo#0'. Giao diện dựng bằng mã theo cùng trình tự nên bản mới có cùng đường dẫn; component tạo
  muộn (trang dựng khi mở lần đầu) chỉ nối vào cuối danh sách anh em nên không làm lệch đường dẫn của cái khác.
  Chỉ giữ thứ người dùng chọn / gõ – không đụng chữ đã dịch:
    - TPageControl: trang đang mở
    - TTdkCombo: mục đang chọn (cùng số mục), chữ gõ tay nếu là ô nhập được (csDropDown)
    - TTdkSpin: giá trị · TEdit (lớp chèn tdk_field, không nằm trong TTdkCombo / TTdkSpin): chữ
    - TCheckBox (lớp chèn tdk_field): đánh dấu – chỉ đặt khi khác (đặt sẽ gọi OnChange; ô đã lưu vào cấu hình thì giống nhau)
  Ô chữ nhiều dòng (TMemo), lựa chọn trong danh sách… do chế độ tự giữ (có thể chứa chữ đã dịch hoặc kích hoạt việc). }
unit tdk_uistate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, contnrs, Controls, StdCtrls, ComCtrls, tdk_combo, tdk_field;

type
  TUiSnap = class
  private
    FKeys: TFPStringHashTable;   // đường dẫn → giá trị
    FCount: Integer;
    procedure Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
    procedure Put(const Path, V: string);
    function Get(const Path: string; out V: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Capture(Root: TComponent);
    { trả về số component đã khôi phục }
    function Restore(Root: TComponent): Integer;
    function Count: Integer;
  end;

implementation

var
  GRestored: Integer;

constructor TUiSnap.Create;
begin
  FKeys := TFPStringHashTable.Create;
end;

destructor TUiSnap.Destroy;
begin
  FKeys.Free;
  inherited Destroy;
end;

function TUiSnap.Count: Integer;
begin
  Result := FCount;
end;

procedure TUiSnap.Put(const Path, V: string);
begin
  FKeys.Add(Path, #1 + V);   // #1: phân biệt chữ rỗng với "không có"
  Inc(FCount);
end;

function TUiSnap.Get(const Path: string; out V: string): Boolean;
begin
  V := FKeys.Items[Path];
  Result := V <> '';
  if Result then
    Delete(V, 1, 1);
end;

procedure TUiSnap.Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
var
  i, k, n: Integer;
  c: TComponent;
  cnt: TStringList;
  path, v, cls: string;
  cb: TTdkCombo;
  sp: TTdkSpin;
  ed: TEdit;
  p: SizeInt;
begin
  cnt := TStringList.Create;
  try
    cnt.Sorted := True;
    for i := 0 to Root.ComponentCount - 1 do
    begin
      c := Root.Components[i];
      cls := c.ClassName;
      k := cnt.IndexOf(cls);
      if k < 0 then
        k := cnt.AddObject(cls, TObject(PtrInt(0)));
      n := PtrInt(cnt.Objects[k]);
      cnt.Objects[k] := TObject(PtrInt(n + 1));
      path := Prefix + '/' + cls + '#' + IntToStr(n);
      if c is TPageControl then
      begin
        if Restore then
        begin
          if Get(path, v) and (StrToIntDef(v, -1) >= 0) and (StrToIntDef(v, -1) < TPageControl(c).PageCount) then
          begin
            TPageControl(c).ActivePageIndex := StrToIntDef(v, 0);
            Inc(GRestored);
          end;
        end
        else
          Put(path, IntToStr(TPageControl(c).ActivePageIndex));
      end
      else if c is TTdkCombo then
      begin
        cb := TTdkCombo(c);
        if Restore then
        begin
          if Get(path, v) then
          begin
            p := Pos('|', v);   // số mục|chỉ số|chữ
            if (p > 0) and (StrToIntDef(Copy(v, 1, p - 1), -1) = cb.Items.Count) then
            begin
              Delete(v, 1, p);
              p := Pos('|', v);
              if p > 0 then
              begin
                k := StrToIntDef(Copy(v, 1, p - 1), -2);
                Delete(v, 1, p);
                if (k >= -1) and (k < cb.Items.Count) and (cb.ItemIndex <> k) then
                  cb.ItemIndex := k;
                if (cb.Style = csDropDown) and (cb.Text <> v) then
                  cb.Text := v;
                Inc(GRestored);
              end;
            end;
          end;
        end
        else
          Put(path, IntToStr(cb.Items.Count) + '|' + IntToStr(cb.ItemIndex) + '|' + cb.Text);
      end
      else if c is TTdkSpin then
      begin
        sp := TTdkSpin(c);
        if Restore then
        begin
          if Get(path, v) and (StrToIntDef(v, sp.Value) <> sp.Value) then
          begin
            sp.Value := StrToIntDef(v, sp.Value);
            Inc(GRestored);
          end;
        end
        else
          Put(path, IntToStr(sp.Value));
      end
      else if (c is TCheckBox) and not (Root is TTdkCombo) and not (Root is TTdkSpin) then
      begin
        if Restore then
        begin
          if Get(path, v) and ((v = '1') <> TCheckBox(c).Checked) then
          begin
            TCheckBox(c).Checked := v = '1';
            Inc(GRestored);
          end;
        end
        else if TCheckBox(c).Checked then
          Put(path, '1')
        else
          Put(path, '0');
      end
      else if (c is TEdit) and not (Root is TTdkCombo) and not (Root is TTdkSpin) then
      begin
        ed := TEdit(c);
        if Restore then
        begin
          if Get(path, v) and (ed.Text <> v) then
          begin
            ed.Text := v;
            Inc(GRestored);
          end;
        end
        else
          Put(path, ed.Text);
      end;
      if c.ComponentCount > 0 then
        Walk(c, path, Restore);
    end;
  finally
    cnt.Free;
  end;
end;

procedure TUiSnap.Capture(Root: TComponent);
begin
  FKeys.Clear;
  FCount := 0;
  Walk(Root, '', False);
end;

function TUiSnap.Restore(Root: TComponent): Integer;
begin
  GRestored := 0;
  Walk(Root, '', True);
  Result := GRestored;
end;

end.

{ tDesKit – điều khiển máy tính khác trong mạng nội bộ & quay màn hình (tinsoftware). Bản giao diện.
  Có tham số dòng lệnh (--help) thì chạy chế độ dòng lệnh (không mở cửa sổ). }
program tdk;

{$mode objfpc}{$H+}
{$R assets/tdk_assets.res}   // biểu tượng Lucide + phông (scripts/build-assets.sh)
{$R assets/tdk_guide.res}    // Hướng dẫn sử dụng trong app – F1 (scripts/build-guide.sh)

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Interfaces, Forms, Dialogs, SysUtils, tdk_sys,
  tdk_brand, tdk_cli, tkit_browser, tdk_nativehost, tdk_ui, tdk_i18n, tkit_link, tdk_update, tdk_settings, tdk_kitlink, tdk_license, tdk_main;

{$R *.res}

{ --relaunch (sau cập nhật / đổi ngôn ngữ): phiên cũ đang thoát → chờ tối đa ~20 giây lấy khóa một phiên }
function RelaunchLock: Boolean;
var
  i: Integer;
  again: Boolean;
begin
  again := False;
  for i := 1 to ParamCount do
    if ParamStr(i) = '--relaunch' then
      again := True;
  Result := AcquireInstanceLock;
  i := 0;
  while (not Result) and (i < 80) and again do
  begin
    Sleep(250);
    Inc(i);
    Result := AcquireInstanceLock;
  end;
end;

{ tham số mở chế độ / điền sẵn địa chỉ (tKit Link mục 5) }
function OpenArgs: TStringArray;
var
  i: Integer;
begin
  Result := nil;
  i := 1;
  while i < ArgCount do
  begin
    if (Arg(i) = '--mode') or (Arg(i) = '--page') or (Arg(i) = '--connect') then
    begin
      SetLength(Result, Length(Result) + 2);
      Result[High(Result) - 1] := Arg(i);
      Result[High(Result)] := Arg(i + 1);
      Inc(i);
    end;
    Inc(i);
  end;
end;

{$IFDEF WINDOWS}
function AllowSetForegroundWindow(dwProcessId: DWORD): BOOL; stdcall; external 'user32.dll';   {noi18n}
{$ENDIF}

{ tDesKit đang chạy: chuyển tham số mở cho phiên đang chạy. Mở lại không tham số (lối tắt, extension tkit.open không trang,
  Ứng dụng liên kết › Mở) cũng chuyển ("--show" – chỉ đưa cửa sổ lên trước) thay vì hiện hộp "tDesKit đang chạy" }
function ForwardToRunning: Boolean;
var
  a: TStringArray;
begin
  a := OpenArgs;
  if Length(a) = 0 then
    a := ['--show'];   {noi18n}
  {$IFDEF WINDOWS}
  AllowSetForegroundWindow(DWORD(-1));   // ASFW_ANY: cho phiên đang chạy đưa cửa sổ lên trước
  {$ENDIF}
  Result := PostOpenRequest(a, 4000);
end;

begin
  // trình duyệt gọi (extension tKit tinsoftware) khi máy chỉ có tDesKit.exe – phục vụ như tDesKit-cli, không mở cửa sổ
  if KitIsNativeHostLaunch then
  begin
    NativeHostRun;
    Halt(0);
  end;
  if IsCliMode then
  begin
    ExitCode := RunCli;
    Halt(ExitCode);
  end;
  I18nInit(CfgLang);   // Cài đặt › Chung › Ngôn ngữ (auto / vi / en)
  UiZoom := CfgZoom;   // cỡ chữ & giao diện – trước khi dựng cửa sổ
  TranslateLclStrings;
  KitLinkInit;   // tKit Link: tải HTTPS, SHA-256, dịch (KitTranslate) – trang Cài đặt › Ứng dụng liên kết
  if not RelaunchLock then
  begin
    // tKit Link / extension trình duyệt mở "tDesKit --mode … / --connect …" (hoặc mở lại không tham số) khi app đang chạy →
    // chuyển cho phiên đang chạy; phiên đó không nhận trong 4 giây (treo / đang thoát) → báo như cũ
    if ForwardToRunning then
      Halt(0);
    Application.Initialize;
    MessageDlg(AppName, _('tDesKit đang chạy.'), mtInformation, [mbOK], 0);
    Halt(0);
  end;
  CleanupUpdate;   // xóa *.old / thư mục tạm của lần cập nhật trước
  RequireDerivedFormResource := False;
  // giao diện dựng bằng code đã nhân DPI qua S() – tắt tự phóng của LCL (như tVideoAuto)
  Application.Scaled := False;
  Application.UpdateFormatSettings := False;
  Application.Title := AppName;
  Application.Initialize;
  RegisterBrandFonts;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.

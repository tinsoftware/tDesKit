{ tDesKit – phần giao diện của tKit Link (tkit_link): khởi tạo (nối tải HTTP / SHA-256 / dịch, ghi danh tDesKit),
  mở app tinsoftware khác (tFolderAudit, tNetKit…) và hộp thoại khi app đó chưa có trên máy:
  Tải & cài tự động · Chọn đường dẫn… · Mở trang tải · Đóng. Chép từ tFolderAudit src/tfa_kitlink.pas; quy ước chung: skill tkit-link. }
unit tdk_kitlink;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tkit_link;

const
  // khả năng tDesKit nhận khi được app khác gọi (ghi danh + --capabilities) – thêm tham số mới thì thêm ở đây & skill tkit-link (bản gốc tFA)
  TDK_CAPS = 'mode,host,connect,discover,screens,record-screen,send-file,present,service,capabilities,find-app';

{ gọi sớm lúc khởi động (giao diện & dòng lệnh) }
procedure KitLinkInit;
{ --find-app <khoá>: đường dẫn, phiên bản, khả năng, nơi tìm thấy (Code 0 có · 1 chưa có · 2 khoá lạ) }
function KitFindAppText(const Key: string; out Code: Integer): string;
{ mở app Key với tham số; chưa có → hộp thoại cài. Purpose: câu ngắn "để làm gì" hiện trong hộp thoại. }
function KitOpenApp(const Key: string; const Args: array of string; const Purpose: string): Boolean;
{ hộp thoại cài / chọn đường dẫn (không chạy app) – True nếu sau đó đã có app }
function KitInstallDialog(const Key, Purpose: string; out F: TKitFound): Boolean;
function KitChooseExe(const Key: string; out F: TKitFound): Boolean;

implementation

uses
  {$IFNDEF TDK_CONSOLE}Forms, Controls, Dialogs, LCLIntf,{$ENDIF}
  StrUtils, tdk_i18n, tdk_brand, tdk_sys, tkit_sha256;

function Tr(const S: string): string;
begin
  Result := _(S);
end;

{ tải HTTPS bằng curl (như tự cập nhật) vào tệp tạm rồi chép sang Dest }
function Http(const Url: string; Dest: TStream; out Err: string): Boolean;
var
  tmp, o: string;
  fs: TFileStream;
begin
  Result := False;
  Err := '';
  tmp := GetTempFileName('', 'tkit');
  try
    if RunCapture(CurlExe, ['-sS', '-fL', '-m', '900', '-A', AppName + '/' + AppVersion, '-o', tmp, Url], o, 960000) <> 0 then
    begin
      Err := Trim(RightStr(o, 200));
      if Err = '' then
        Err := 'curl';
      Exit;
    end;
    fs := TFileStream.Create(tmp, fmOpenRead or fmShareDenyNone);
    try
      Dest.CopyFrom(fs, 0);
    finally
      fs.Free;
    end;
    Result := True;
  finally
    DeleteFile(tmp);
  end;
end;

function Sha(const FileName: string): string;
begin
  Result := LowerCase(Sha256File(FileName));
end;

function KitFindAppText(const Key: string; out Code: Integer): string;
var
  f: TKitFound;
  i, k: Integer;
  keys: string;
begin
  i := KitApp(Key);
  if i < 0 then
  begin
    keys := '';
    for k := 0 to High(KIT_APPS) do
      keys := keys + IfThen(keys <> '', ', ', '') + KIT_APPS[k].Key;
    Code := 2;
    Exit(Format(_('Không biết app "%s" – dùng một trong: %s.'), [Key, keys]));
  end;
  f := KitFind(Key);
  if not f.Ok then
  begin
    Code := 1;
    Exit(Format(_('%s chưa có trên máy này.'), [KIT_APPS[i].Name]) + ' ' + KIT_APPS[i].Page);
  end;
  Code := 0;
  Result := KIT_APPS[i].Name + LineEnding +
    'path=' + f.Path + LineEnding +   {noi18n}
    'cli=' + f.Cli + LineEnding +   {noi18n}
    'version=' + f.Version + LineEnding +   {noi18n}
    'caps=' + f.Caps + LineEnding +   {noi18n}
    'source=' + f.Source;   {noi18n}
end;

procedure KitLinkInit;
begin
  KitHttpGet := @Http;
  KitSha256File := @Sha;
  KitTranslate := @Tr;
  KitRegisterSelf('tdk', AppVersion, TDK_CAPS);
end;

{$IFDEF TDK_CONSOLE}
function KitChooseExe(const Key: string; out F: TKitFound): Boolean;
begin
  F := Default(TKitFound);
  Result := False;
end;

function KitInstallDialog(const Key, Purpose: string; out F: TKitFound): Boolean;
begin
  F := KitFind(Key);
  Result := F.Ok;
end;

function KitOpenApp(const Key: string; const Args: array of string; const Purpose: string): Boolean;
var
  f: TKitFound;
begin
  f := KitFind(Key);
  Result := f.Ok and KitLaunch(f, Args);
end;
{$ELSE}

type
  TSay = class
    procedure Say(const M: string);
  end;

procedure TSay.Say(const M: string);
begin
  Screen.Cursor := crHourGlass;
  Application.ProcessMessages;
end;

function KitChooseExe(const Key: string; out F: TKitFound): Boolean;
var
  d: TOpenDialog;
  i: Integer;
begin
  Result := False;
  F := Default(TKitFound);
  i := KitApp(Key);
  if i < 0 then
    Exit;
  d := TOpenDialog.Create(nil);
  try
    d.Title := Format(_('Chọn %s'), [KIT_APPS[i].Name]);
    {$IFDEF WINDOWS}
    d.Filter := KIT_APPS[i].Exe + '.exe|' + KIT_APPS[i].Exe + '.exe|' + _('Chương trình') + '|*.exe';
    {$ENDIF}
    if not d.Execute then
      Exit;
    if not SameText(ChangeFileExt(ExtractFileName(d.FileName), ''), KIT_APPS[i].Exe) then
    begin
      MessageDlg(Format(_('Cần chọn %s – tệp đã chọn: %s'), [KIT_APPS[i].Exe {$IFDEF WINDOWS} + '.exe'{$ENDIF},
        ExtractFileName(d.FileName)]), mtWarning, [mbOK], 0);
      Exit;
    end;
    KitSetManualPath(Key, d.FileName);
    F := KitFind(Key);
    Result := F.Ok;
  finally
    d.Free;
  end;
end;

function KitInstallDialog(const Key, Purpose: string; out F: TKitFound): Boolean;
var
  i: Integer;
  r: TModalResult;
  msg, err: string;
  s: TSay;
  ok: Boolean;
begin
  Result := False;
  F := Default(TKitFound);
  i := KitApp(Key);
  if i < 0 then
    Exit;
  msg := KitNotFoundText(Key, Purpose);
  {$IFDEF LINUX}
  r := QuestionDlg(KIT_APPS[i].Name, msg, mtInformation,
    [mrRetry, KitDlgCaption(1), mrAll, KitDlgCaption(2), mrCancel, KitDlgCaption(3)], 0);
  {$ELSE}
  r := QuestionDlg(KIT_APPS[i].Name, msg, mtInformation,
    [mrYes, KitDlgCaption(0), mrRetry, KitDlgCaption(1), mrAll, KitDlgCaption(2), mrCancel, KitDlgCaption(3)], 0);
  {$ENDIF}
  case r of
    mrYes:
      begin
        s := TSay.Create;
        try
          Screen.Cursor := crHourGlass;
          try
            ok := KitInstall(Key, @s.Say, F, err);
          finally
            Screen.Cursor := crDefault;
          end;
        finally
          s.Free;
        end;
        if not ok then
        begin
          MessageDlg(Format(_('Không cài được %s: %s'), [KIT_APPS[i].Name, err]) + LineEnding + LineEnding +
            _('Có thể tải tay ở trang tải.'), mtError, [mbOK], 0);
          Exit;
        end;
        Result := True;
      end;
    mrRetry:
      Result := KitChooseExe(Key, F);
    mrAll:
      OpenURL(KIT_APPS[i].Page);
  end;
end;

function KitOpenApp(const Key: string; const Args: array of string; const Purpose: string): Boolean;
var
  f: TKitFound;
  i: Integer;
begin
  Result := False;
  i := KitApp(Key);
  if i < 0 then
    Exit;
  f := KitFind(Key);
  if not f.Ok and not KitInstallDialog(Key, Purpose, f) then
    Exit;
  // app chưa khai khả năng (bản cũ / chưa từng chạy): mở thường, không truyền tham số mới
  if (Length(Args) > 0) and (f.Caps = '') then
    Result := KitLaunch(f, [])
  else
    Result := KitLaunch(f, Args);
  if not Result then
    MessageDlg(Format(_('Không mở được %s (%s).'), [KIT_APPS[i].Name, f.Path]), mtError, [mbOK], 0);
end;
{$ENDIF}

end.

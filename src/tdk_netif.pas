{ tDesKit – card mạng IPv4 của máy này: địa chỉ + địa chỉ quảng bá từng mạng con. Không phụ thuộc LCL.
  - Windows: GetIpAddrTable (iphlpapi) – không đọc chữ của ipconfig (khác nhau theo ngôn ngữ Windows).
  - Linux: `ip -4 -o addr show` (có brd), dự phòng `ifconfig`.
  Dùng để hiện địa chỉ cho người kia nhập và để tìm máy: Windows gửi 255.255.255.255 chỉ ra một card (VD card VPN / VMware),
  nên gửi thêm quảng bá riêng từng mạng con (VD 192.168.9.255). }
unit tdk_netif;

{$mode objfpc}{$H+}

interface

type
  TNetIf = record
    Addr, Bcast: string;
    Mac: string;   // aa:bb:cc:dd:ee:ff của card (Wake-on-LAN); '' nếu không đọc được
  end;
  TNetIfs = array of TNetIf;

function LocalNets: TNetIfs;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Classes, SysUtils, tdk_sys;

function Skip(const A: string): Boolean;
begin
  Result := (A = '') or (A = '0.0.0.0') or (Copy(A, 1, 4) = '127.') or (Copy(A, 1, 8) = '169.254.');
end;

{$IFDEF WINDOWS}
type
  TIpAddrRow = record
    dwAddr, dwIndex, dwMask, dwBCastAddr, dwReasmSize: DWORD;
    unused1, wType: Word;
  end;

function GetIpAddrTable_(pTable: Pointer; var pdwSize: ULONG; bOrder: BOOL): DWORD; stdcall;
  external 'iphlpapi.dll' name 'GetIpAddrTable';
function GetIfEntry_(pIfRow: Pointer): DWORD; stdcall; external 'iphlpapi.dll' name 'GetIfEntry';

{ MAC của card theo chỉ số (MIB_IFROW: wszName 512 byte, dwIndex @512, dwPhysAddrLen @528, bPhysAddr @532) }
function MacOfIndex(Idx: DWORD): string;
var
  row: array[0..1023] of Byte;
  n, i: Integer;
begin
  Result := '';
  FillChar(row, SizeOf(row), 0);
  PDWORD(@row[512])^ := Idx;
  if GetIfEntry_(@row[0]) <> 0 then
    Exit;
  n := PDWORD(@row[528])^;
  if n <> 6 then
    Exit;
  for i := 0 to 5 do
  begin
    if i > 0 then
      Result := Result + ':';
    Result := Result + LowerCase(IntToHex(row[532 + i], 2));
  end;
end;

{ DWORD giữ thứ tự byte mạng trong bộ nhớ }
function IpStr(V: DWORD): string;
var
  b: array[0..3] of Byte absolute V;
begin
  Result := Format('%d.%d.%d.%d', [b[0], b[1], b[2], b[3]]);
end;

function LocalNets: TNetIfs;
var
  sz: ULONG;
  buf: array of Byte;
  n, i: DWORD;
  row: ^TIpAddrRow;
  a: string;
begin
  Result := nil;
  sz := 0;
  GetIpAddrTable_(nil, sz, True);
  if sz = 0 then
    Exit;
  SetLength(buf, sz);
  if GetIpAddrTable_(@buf[0], sz, True) <> 0 then
    Exit;
  n := PDWORD(@buf[0])^;
  for i := 0 to n - 1 do
  begin
    row := @buf[SizeOf(DWORD) + i * SizeOf(TIpAddrRow)];
    if (row^.wType and $0008) <> 0 then   // MIB_IPADDR_DISCONNECTED
      Continue;
    a := IpStr(row^.dwAddr);
    if Skip(a) then
      Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Addr := a;
    Result[High(Result)].Bcast := IpStr((row^.dwAddr and row^.dwMask) or not row^.dwMask);
    Result[High(Result)].Mac := MacOfIndex(row^.dwIndex);
  end;
end;
{$ELSE}
function LocalNets: TNetIfs;
var
  outp, ln, a, b, t: string;
  L: TStringList;
  i, p: Integer;

  function Word1(const S: string; P: Integer): string;
  var
    t: string;
  begin
    t := TrimLeft(Copy(S, P, 80));
    Result := Copy(t, 1, Pos(' ', t + ' ') - 1);
  end;

begin
  Result := nil;
  L := TStringList.Create;
  try
    if RunCapture('ip', ['-4', '-o', 'addr', 'show'], outp, 5000) <> 0 then
      RunCapture('ifconfig', [], outp, 5000);
    L.Text := outp;
    for i := 0 to L.Count - 1 do
    begin
      ln := L[i];
      p := Pos('inet ', ln);
      if p = 0 then
        Continue;
      a := Word1(ln, p + 5);
      a := StringReplace(Copy(a, 1, Pos('/', a + '/') - 1), 'addr:', '', []);
      b := '';
      p := Pos(' brd ', ln);
      if p > 0 then
        b := Word1(ln, p + 5)
      else
      begin
        p := Pos('broadcast ', ln);
        if p > 0 then
          b := Word1(ln, p + 10)
        else
        begin
          p := Pos('Bcast:', ln);
          if p > 0 then
            b := Word1(ln, p + 6);
        end;
      end;
      if Skip(a) then
        Continue;
      if b = '' then
        b := Copy(a, 1, LastDelimiter('.', a)) + '255';   // không rõ mặt nạ: coi như /24
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)].Addr := a;
      Result[High(Result)].Bcast := b;
      // `ip -o`: "2: eth0    inet …" – tên card ở cột 2 → /sys/class/net/<card>/address
      Result[High(Result)].Mac := '';
      t := Trim(Copy(ln, Pos(':', ln) + 1, MaxInt));
      t := Copy(t, 1, Pos(' ', t + ' ') - 1);
      t := StringReplace(t, ':', '', [rfReplaceAll]);
      if (t <> '') and FileExists('/sys/class/net/' + t + '/address') then
      try
        with TStringList.Create do
        try
          LoadFromFile('/sys/class/net/' + t + '/address');
          if (Count > 0) and (Length(Trim(Strings[0])) = 17) and (Trim(Strings[0]) <> '00:00:00:00:00:00') then
            Result[High(Result)].Mac := LowerCase(Trim(Strings[0]));
        finally
          Free;
        end;
      except
      end;
    end;
  finally
    L.Free;
  end;
end;
{$ENDIF}

end.

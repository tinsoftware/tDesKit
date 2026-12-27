unit tdk_wol;

{ Wake-on-LAN: bật máy đã tin từ xa trong cùng mạng nội bộ.
  - Máy được điều khiển gửi "wol" (MAC@quảng bá;…) trong M_ACCEPT – chỉ sau khi đã xác thực, trong kênh mã hóa.
  - Máy điều khiển lưu ở DataDir/wake.txt (mã xác minh<TAB>ID<TAB>tên<TAB>danh sách) – không gửi đi đâu.
  - Gói "magic packet" (6 × FF + 16 × MAC) gửi UDP cổng 9 và 7 tới quảng bá của mạng máy kia, 255.255.255.255 và quảng bá từng card máy này.
  Máy kia phải bật Wake-on-LAN trong BIOS / card mạng, và thường chỉ chạy trong cùng mạng LAN (router không chuyển quảng bá ra Internet).
  Thử: TDK_WOL_PORT (cổng khác 9), TDK_WOL_TO (thêm một địa chỉ nhận). }

{$mode objfpc}{$H+}

interface

{ "mac@bcast;mac@bcast" của máy này (máy được điều khiển gửi trong M_ACCEPT) }
function LocalWakeSpec: string;
{ máy điều khiển: ghi / tìm theo mã xác minh, ID 9 số hoặc tên }
procedure RememberWake(const Fp, DevId, Name, Spec: string);
function FindWake(const Key: string; out Name: string): string;
{ gửi magic packet; Spec = "mac@bcast;…" hoặc một MAC trần. False + Err khi MAC sai / không gửi được }
function SendWake(const Spec: string; out Err: string): Boolean;
function NormMac(const S: string): string;

implementation

uses
  Classes, SysUtils, sockets, tdk_sys, tdk_netif, tdk_proto;

function WakeFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'wake.txt';   {noi18n}
end;

function NormMac(const S: string): string;
var
  i: Integer;
  h: string;
begin
  h := '';
  for i := 1 to Length(S) do
    if S[i] in ['0'..'9', 'a'..'f', 'A'..'F'] then
      h := h + LowerCase(S[i])
    else if not (S[i] in [':', '-', '.', ' ']) then
      Exit('');
  if (Length(h) <> 12) or (h = '000000000000') or (h = 'ffffffffffff') then
    Exit('');
  Result := '';
  for i := 0 to 5 do
  begin
    if i > 0 then
      Result := Result + ':';
    Result := Result + Copy(h, i * 2 + 1, 2);
  end;
end;

function LocalWakeSpec: string;
var
  n: TNetIfs;
  i: Integer;
begin
  Result := '';
  n := LocalNets;
  for i := 0 to High(n) do
    if NormMac(n[i].Mac) <> '' then
    begin
      if Result <> '' then
        Result := Result + ';';
      Result := Result + NormMac(n[i].Mac) + '@' + n[i].Bcast;
    end;
end;

function ParseIp4(const Ip: string; out B: array of Integer): Boolean;
var
  p: TStringArray;
  i: Integer;
begin
  p := Trim(Ip).Split(['.']);
  if Length(p) <> 4 then
    Exit(False);
  for i := 0 to 3 do
  begin
    B[i] := StrToIntDef(p[i], -1);
    if (B[i] < 0) or (B[i] > 255) then
      Exit(False);
  end;
  Result := True;
end;

{ địa chỉ quảng bá máy kia khai chỉ dùng khi thuộc mạng riêng (10/8, 172.16/12, 192.168/16, 169.254/16), CGNAT / VPN 100.64/10
  hoặc trùng quảng bá một card mạng máy này – máy kia không khiến được --wake gửi gói ra địa chỉ Internet bất kỳ }
function BcastAllowed(const Ip: string; const Nets: TNetIfs): Boolean;
var
  b: array[0..3] of Integer;
  i: Integer;
begin
  if not ParseIp4(Ip, b) then
    Exit(False);
  Result := ((b[0] = 255) and (b[1] = 255) and (b[2] = 255) and (b[3] = 255)) or (b[0] = 10) or
    ((b[0] = 172) and (b[1] >= 16) and (b[1] <= 31)) or ((b[0] = 192) and (b[1] = 168)) or ((b[0] = 169) and (b[1] = 254)) or
    ((b[0] = 100) and (b[1] >= 64) and (b[1] <= 127));
  if not Result then
    for i := 0 to High(Nets) do
      if Nets[i].Bcast = Trim(Ip) then
        Exit(True);
end;

{ làm sạch "mac@bcast;…" máy kia gửi: tối đa 8 mục, MAC + IPv4 đúng dạng (địa chỉ được lọc lúc gửi – BcastAllowed) }
function CleanSpec(const Spec: string): string;
var
  items: TStringArray;
  i, n, at: Integer;
  mac, bc: string;
  b: array[0..3] of Integer;
begin
  Result := '';
  n := 0;
  items := Copy(Spec, 1, 1024).Split([';']);
  for i := 0 to High(items) do
  begin
    at := Pos('@', items[i]);
    if at = 0 then
      Continue;
    mac := NormMac(Copy(items[i], 1, at - 1));
    bc := Trim(Copy(items[i], at + 1, MaxInt));
    if (mac = '') or not ParseIp4(bc, b) then
      Continue;
    if Result <> '' then
      Result := Result + ';';
    Result := Result + mac + '@' + bc;
    Inc(n);
    if n >= 8 then
      Break;
  end;
end;

procedure RememberWake(const Fp, DevId, Name, Spec: string);
var
  L: TStringList;
  i: Integer;
  sp: string;
begin
  KnownFilesLock;   // nhiều phiên cùng ghi wake.txt
  try
    sp := CleanSpec(Spec);
    if (Fp = '') or (sp = '') or (Pos(#9, Fp + DevId) > 0) then
      Exit;
    L := TStringList.Create;
    try
      try
        if FileExists(WakeFile) then
          L.LoadFromFile(WakeFile);
      except
        L.Clear;
      end;
      for i := L.Count - 1 downto 0 do
        if Copy(L[i], 1, Length(Fp) + 1) = Fp + #9 then
          L.Delete(i);
      L.Add(Fp + #9 + DevId + #9 + Copy(StringReplace(StringReplace(StringReplace(Name, #9, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]), #13, ' ', [rfReplaceAll]), 1, 100) + #9 + sp);
      try
        ForceDirectories(DataDir);
        L.SaveToFile(WakeFile);
      except
      end;
    finally
      L.Free;
    end;
  finally
    KnownFilesUnlock;
  end;
end;

function FindWake(const Key: string; out Name: string): string;
var
  L: TStringList;
  i: Integer;
  p: TStringArray;
  k, digits: string;
begin
  Result := '';
  Name := '';
  k := Trim(Key);
  digits := StringReplace(StringReplace(k, ' ', '', [rfReplaceAll]), '-', '', [rfReplaceAll]);
  if not FileExists(WakeFile) then
    Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(WakeFile);
    except
      Exit;
    end;
    // mã xác minh / ID trước (máy kia không tự chọn được); tên máy kia tự đặt → chỉ dùng khi đúng một máy mang tên đó
    for i := 0 to L.Count - 1 do
    begin
      p := L[i].Split([#9]);
      if Length(p) < 4 then
        Continue;
      if (p[0] = k) or ((p[1] <> '') and (p[1] = digits)) then
      begin
        Name := p[2];
        Exit(CleanSpec(p[3]));
      end;
    end;
    for i := 0 to L.Count - 1 do
    begin
      p := L[i].Split([#9]);
      if (Length(p) >= 4) and SameText(p[2], k) then
      begin
        if Result <> '' then
        begin
          Result := '';   // nhiều máy cùng tên – không đoán
          Name := '';
          Exit;
        end;
        Name := p[2];
        Result := CleanSpec(p[3]);
      end;
    end;
  finally
    L.Free;
  end;
end;

function SendTo(S: TSocket; const Pkt: string; const Ip: string; Port: Word): Boolean;
var
  a: TInetSockAddr;
begin
  FillChar(a, SizeOf(a), 0);
  a.sin_family := AF_INET;
  a.sin_port := htons(Port);
  a.sin_addr := StrToNetAddr(Ip);
  if a.sin_addr.s_addr = 0 then
    Exit(False);
  Result := fpsendto(S, @Pkt[1], Length(Pkt), 0, @a, SizeOf(a)) = Length(Pkt);
end;

function SendWake(const Spec: string; out Err: string): Boolean;
var
  items, dests: TStringList;
  parts: TStringArray;
  i, j, k: Integer;
  mac, bc, pkt, raw: string;
  s: TSocket;
  one: LongInt;
  nets: TNetIfs;
  ports: array of Word;
  sent: Integer;
begin
  Result := False;
  Err := '';
  items := TStringList.Create;
  dests := TStringList.Create;
  dests.Duplicates := dupIgnore;
  dests.Sorted := True;
  s := fpsocket(AF_INET, SOCK_DGRAM, 0);
  try
    parts := Spec.Split([';', ',']);
    for i := 0 to High(parts) do
      if Trim(parts[i]) <> '' then
        items.Add(Trim(parts[i]));
    if items.Count = 0 then
    begin
      Err := 'no MAC';   {noi18n}
      Exit;
    end;
    if s < 0 then
    begin
      Err := 'socket';   {noi18n}
      Exit;
    end;
    one := 1;
    fpsetsockopt(s, SOL_SOCKET, SO_BROADCAST, @one, SizeOf(one));
    nets := LocalNets;
    if GetEnvironmentVariable('TDK_WOL_PORT') <> '' then
      ports := [Word(StrToIntDef(GetEnvironmentVariable('TDK_WOL_PORT'), 9))]
    else
      ports := [9, 7];
    sent := 0;
    for i := 0 to items.Count - 1 do
    begin
      mac := items[i];
      bc := '';
      if Pos('@', mac) > 0 then
      begin
        bc := Copy(mac, Pos('@', mac) + 1, MaxInt);
        mac := Copy(mac, 1, Pos('@', mac) - 1);
      end;
      mac := NormMac(mac);
      if mac = '' then
        Continue;
      raw := '';
      for j := 0 to 5 do
        raw := raw + Chr(StrToInt('$' + Copy(mac, j * 3 + 1, 2)));
      pkt := StringOfChar(#$FF, 6);
      for j := 1 to 16 do
        pkt := pkt + raw;
      dests.Clear;
      if (bc <> '') and BcastAllowed(bc, nets) then
        dests.Add(bc);
      dests.Add('255.255.255.255');
      for j := 0 to High(nets) do
        dests.Add(nets[j].Bcast);
      if GetEnvironmentVariable('TDK_WOL_TO') <> '' then
        dests.Add(GetEnvironmentVariable('TDK_WOL_TO'));
      for j := 0 to dests.Count - 1 do
        for k := 0 to High(ports) do
          if SendTo(s, pkt, dests[j], ports[k]) then
            Inc(sent);
    end;
    Result := sent > 0;
    if not Result then
      Err := 'send failed';   {noi18n}
  finally
    if s >= 0 then
      CloseSocket(s);
    items.Free;
    dests.Free;
  end;
end;

end.

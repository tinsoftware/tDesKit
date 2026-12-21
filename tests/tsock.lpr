{ Chẩn đoán socket Windows: máy chủ accept → đọc 5 byte theo từng biến thể; máy khách gửi 5 byte. }
program tsock;
{$mode objfpc}{$H+}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Classes, SysUtils, sockets, ssockets, tdk_proto;

var
  Variant: Integer;
  LSock: TSocket;

type
  TSrv = class(TThread)
  protected
    procedure Execute; override;
  end;

procedure TSrv.Execute;
var
  addr: TInetSockAddr;
  len: TSockLen;
  c: TSocket;
  buf: array[0..15] of Char;
  r: Integer;
  st: TSocketStream;
begin
  len := SizeOf(addr);
  c := fpaccept(LSock, @addr, @len);
  WriteLn('  srv accept handle=', c);
  if Variant >= 2 then SockSetBlocking(c);
  if Variant >= 3 then SockSetTimeout(c, 5000);
  if Variant >= 4 then TuneSocket(c, 256 * 1024);
  if Variant >= 1 then
  begin
    st := TSocketStream.Create(c);
    WriteLn('  srv stream handle=', st.Handle);
    r := st.Read(buf, 5);
  end
  else
    r := fprecv(c, @buf, 5, 0);
  WriteLn('  srv recv r=', r, ' err=', SocketError, ' data=', Copy(string(buf), 1, 5));
end;

var
  a: TInetSockAddr;
  s: TSrv;
  cl: TSocketStream;
  e: string;
  msg: string;
  w: Integer;
begin
  for Variant := 0 to 4 do
  begin
    WriteLn('== variant ', Variant);
    LSock := fpsocket(AF_INET, SOCK_STREAM, 0);
    FillChar(a, SizeOf(a), 0);
    a.sin_family := AF_INET;
    a.sin_port := htons(47600 + Variant);
    a.sin_addr.s_addr := 0;
    WriteLn('  bind=', fpbind(LSock, @a, SizeOf(a)), ' listen=', fplisten(LSock, 4), ' lsock=', LSock);
    s := TSrv.Create(False);
    Sleep(200);
    cl := TcpConnect('127.0.0.1', 47600 + Variant, 3000, e);
    if cl = nil then begin WriteLn('  connect fail ', e); Continue; end;
    msg := 'HELLO';
    w := cl.Write(msg[1], 5);
    WriteLn('  cli handle=', cl.Handle, ' write=', w, ' err=', SocketError);
    s.WaitFor;
    cl.Free;
    s.Free;
    CloseSocket(LSock);
  end;
end.

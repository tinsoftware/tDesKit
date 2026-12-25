# Kiểm thử --tv-scan: TV giả ở địa chỉ ARG1 trả lời kết nối trễ ARG2 giây (hàng đợi đầy nên gói đầu bị bỏ), sống 14 giây
import socket,threading,time,sys,json
ip=sys.argv[1]
def serve(port,body):
    s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind((ip,port)); s.listen(0)
    fill=[]
    for _ in range(3):
        c=socket.socket(); c.setblocking(False)
        try: c.connect((ip,port))
        except BlockingIOError: pass
        fill.append(c)
    time.sleep(float(sys.argv[2]))
    for c in fill: c.close()
    while True:
        c,_=s.accept()
        def h(c=c):
            try:
                c.settimeout(3); d=c.recv(2000)
                if d.startswith(b'GET'): c.sendall(b'HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n'%len(body)+body)
            except Exception: pass
            c.close()
        threading.Thread(target=h,daemon=True).start()
b=json.dumps({"app":"tDesKit-TV","version":"0.8.0","name":"TV thu","id":"abc"}).encode()
for p in (8765,5555,6466): threading.Thread(target=serve,args=(p,b),daemon=True).start()
time.sleep(14)

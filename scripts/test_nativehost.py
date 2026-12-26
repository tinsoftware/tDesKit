#!/usr/bin/env python3
"""tDesKit – kiểm thử chương trình nhận của extension trình duyệt "tKit tinsoftware" (Native Messaging, tdk_nativehost).

  python3 scripts/test_nativehost.py <tDesKit-cli> <thư mục tạm>

Trình duyệt chạy bản dòng lệnh với tham số chrome-extension://<id>/ – khung tin = 4 byte độ dài (little-endian) + JSON UTF-8.
"Bản giao diện" là script giả (ghi lại tham số được gọi) qua ManualPath của tKit Link (TKIT_APPS_INI) – không mở cửa sổ thật.
Kiểm tra: tkit.hello (pages, actions, pro, update, page), tdk.connect (IPv4 / ID / tên máy → "--mode tremote --connect <giá trị>";
giá trị lạ → bad_params, KHÔNG mở app), tdk.tremote / trecord / tshare, tkit.open (chế độ / trang lạ), tdk.discover (nhanh, không trả
mã xác minh / mật khẩu), tkit.status, unknown_method."""
import json, os, struct, subprocess, sys, time

CLI, T = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
EXT = 'chrome-extension://nijjajgpikhdjfnophlofihfamkgcmfd/'
fails = 0


def check(name, cond, info=''):
    global fails
    print(('OK   ' if cond else 'LỖI ') + name + ('' if cond else '  ' + str(info)[:400]))
    if not cond:
        fails += 1


def enc(o):
    b = json.dumps(o, ensure_ascii=False).encode()
    return struct.pack('<I', len(b)) + b


def run(msgs, env, args=None):
    t0 = time.time()
    p = subprocess.run([CLI] + (args or [EXT]), input=b''.join(enc(m) for m in msgs), capture_output=True, timeout=60, env=env)
    out, d, i = {}, p.stdout, 0
    while i + 4 <= len(d):
        n = struct.unpack('<I', d[i:i + 4])[0]
        o = json.loads(d[i + 4:i + 4 + n].decode())
        out[o.get('id')] = o
        i += 4 + n
    check('khung tin đọc hết (không lẫn chữ khác trong stdout)', i == len(d) and len(out) == len(msgs), d[i:i + 120])
    return out, time.time() - t0


def launches(n):
    """chờ tới khi script giả ghi đủ n dòng (mỗi lần mở app một dòng)"""
    for _ in range(60):
        if os.path.exists(launched):
            L = open(launched, encoding='utf-8').read().splitlines()
            if len(L) >= n:
                return L
        time.sleep(0.1)
    return open(launched, encoding='utf-8').read().splitlines() if os.path.exists(launched) else []


home, data, fake = os.path.join(T, 'home'), os.path.join(T, 'data'), os.path.join(T, 'gui')
for d in (home, data, fake):
    os.makedirs(d, exist_ok=True)
launched = os.path.join(T, 'launched.txt')
if os.path.exists(launched):
    os.remove(launched)
gui = os.path.join(fake, 'tDesKit')
with open(gui, 'w') as f:
    f.write('#!/bin/sh\necho "$*" >> "%s"\n' % launched)
os.chmod(gui, 0o755)
apps = os.path.join(T, 'apps.ini')
with open(apps, 'w', encoding='utf-8') as f:
    f.write('[tDesKit]\nManualPath=%s\n' % gui)
env = dict(os.environ, HOME=home, TDK_DATA=data, TKIT_APPS_INI=apps, TDK_LANG='vi')

# ---- tkit.hello + tdk.connect hợp lệ
r, _ = run([{'id': 1, 'method': 'tkit.hello', 'lang': 'vi'},
            {'id': 2, 'method': 'tdk.connect', 'params': {'value': ' 192.168.1.20 '}, 'lang': 'vi'},
            {'id': 3, 'method': 'tdk.connect', 'params': {'value': 'ID: 123 456 789'}, 'lang': 'vi'},
            {'id': 4, 'method': 'tdk.connect', 'params': {'value': 'PC-KeToan.local'}, 'lang': 'vi'},
            {'id': 5, 'method': 'tdk.connect', 'params': {'value': '10.0.0.7:47600'}, 'lang': 'en'}], env)
h = r.get(1, {}).get('result', {})
check('tkit.hello: app tDesKit, key tdk, protocol 1', h.get('app') == 'tDesKit' and h.get('key') == 'tdk' and h.get('protocol') == 1, h)
acts = {a['id']: a for a in h.get('actions', [])}
check('tkit.hello: tdk.connect (selection · any · action)',
      acts.get('tdk.connect', {}).get('contexts') == ['selection'] and acts['tdk.connect']['match'] == 'any'
      and acts['tdk.connect']['kind'] == 'action', acts)
for m in ('tremote', 'trecord', 'tshare'):
    a = acts.get('tdk.' + m, {})
    check('tkit.hello: tdk.%s (popup · action)' % m, a.get('contexts') == ['popup'] and a.get('kind') == 'action', a)
check('tkit.hello: tdk.discover (popup · read)',
      acts.get('tdk.discover', {}).get('contexts') == ['popup'] and acts['tdk.discover']['kind'] == 'read', acts)
check('tkit.hello: pages = các chế độ', [p['id'] for p in h.get('pages', [])] == ['tremote', 'trecord', 'tshare', 'ttvkit'], h.get('pages'))
check('tkit.hello: pro / update / page', isinstance(h.get('pro'), bool) and 'update' in h
      and h.get('page') == 'https://tinsoftware.net/app/tdeskit', h)
res = r.get(2, {}).get('result', {})
check('tdk.connect IP: "Đã mở tDesKit để kết nối tới 192.168.1.20"',
      res.get('summary') == 'Đã mở tDesKit để kết nối tới 192.168.1.20' and res.get('level') == 'ok', r.get(2))
check('tdk.connect ID: hiện "123 456 789"', '123 456 789' in r.get(3, {}).get('result', {}).get('summary', ''), r.get(3))
check('tdk.connect tên máy: ok', r.get(4, {}).get('result', {}).get('level') == 'ok', r.get(4))
check('tdk.connect lang en', r.get(5, {}).get('result', {}).get('summary', '').startswith('Opened tDesKit'), r.get(5))
L = launches(4)
check('tdk.connect: mở đúng "--mode tremote --connect <giá trị>" (không tự kết nối – tham số 1 không phải --connect)',
      sorted(L) == sorted(['--mode tremote --connect 192.168.1.20', '--mode tremote --connect 123456789',
                           '--mode tremote --connect PC-KeToan.local', '--mode tremote --connect 10.0.0.7:47600']), L)

# ---- giá trị lạ → bad_params, không mở app
os.remove(launched)
bad = ['', 'rm -rf /', '1.2.3.999', 'a b', '--host', '"; calc.exe', '192.168.1.1:99999', 'http://evil/x', '12345678',
       'x' * 300, '-x.com', 'máy-kế-toán', '$(id)']
r, _ = run([{'id': 100 + i, 'method': 'tdk.connect', 'params': {'value': v}} for i, v in enumerate(bad)], env)
for i, v in enumerate(bad):
    e = r.get(100 + i, {}).get('error', {})
    check('tdk.connect %r → bad_params' % v[:20], e.get('code') == 'bad_params', r.get(100 + i))
time.sleep(0.5)
check('giá trị lạ: không mở app', not os.path.exists(launched), open(launched).read() if os.path.exists(launched) else '')

# ---- chế độ, tkit.open, status, discover, lệnh lạ
r, dt = run([{'id': 1, 'method': 'tdk.tshare'},
             {'id': 2, 'method': 'tkit.open', 'params': {'page': 'trecord'}},
             {'id': 3, 'method': 'tkit.open', 'params': {'page': 'settings'}},
             {'id': 4, 'method': 'tkit.status'},
             {'id': 5, 'method': 'tdk.discover'},
             {'id': 6, 'method': 'tdk.host'},
             {'id': 7, 'method': 'tdk.ttvkit'}], env)
check('tdk.tshare: ok', r.get(1, {}).get('result', {}).get('level') == 'ok', r.get(1))
check('tkit.open trecord: ok', r.get(2, {}).get('result', {}).get('ok') is True, r.get(2))
check('tkit.open trang lạ → bad_params', r.get(3, {}).get('error', {}).get('code') == 'bad_params', r.get(3))
st = r.get(4, {}).get('result', {})
check('tkit.status: lines + badge', isinstance(st.get('lines'), list) and len(st['lines']) >= 1 and 'badge' in st, st)
dv = r.get(5, {}).get('result', {})
check('tdk.discover: có tiêu đề + nút Mở tRemote', dv.get('title') and any(b.get('params', {}).get('page') == 'tremote'
                                                                          for b in dv.get('buttons', [])), dv)
txt = json.dumps(dv).lower()
check('tdk.discover: không trả mã xác minh / mật khẩu', '"fp"' not in txt and 'pass' not in txt, dv)
check('tdk.discover + 6 lệnh khác < 5 giây', dt < 5, dt)
check('tdk.host → unknown_method', r.get(6, {}).get('error', {}).get('code') == 'unknown_method', r.get(6))
check('tdk.ttvkit (không có nút popup) → unknown_method', r.get(7, {}).get('error', {}).get('code') == 'unknown_method', r.get(7))
L = launches(2)
check('chế độ / tkit.open: "--mode tshare" + "--page trecord"', sorted(L) == ['--mode tshare', '--page trecord'], L)

# ---- Firefox: <tệp khai báo> tkit@tinsoftware.net
r, _ = run([{'id': 9, 'method': 'tkit.hello'}], env, ['/x/net.tinsoftware.tdk.json', 'tkit@tinsoftware.net'])
check('Firefox: tkit.hello', r.get(9, {}).get('result', {}).get('key') == 'tdk', r.get(9))

print('\n%s' % ('TẤT CẢ ĐẠT' if fails == 0 else '%d LỖI' % fails))
sys.exit(1 if fails else 0)

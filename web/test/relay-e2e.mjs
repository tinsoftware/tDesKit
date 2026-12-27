// tDesKit – kiểm thử máy chủ chuyển tiếp đang chạy (wrangler dev): node test/relay-e2e.mjs [http://127.0.0.1:8787]
// Giả ID (khoá không khớp ID) → bị đóng 4403; máy chưa online → 404; quá nhiều lần thử → 429.
import { x25519, x25519Public, authMac, deviceId } from '../src/relay.js';

const base = process.argv[2] || 'http://127.0.0.1:8787';
const ws = (path) => new WebSocket(base.replace(/^http/, 'ws') + path);
const hex = (b) => [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
const unhex = (s) => Uint8Array.from(s.match(/../g).map((h) => parseInt(h, 16)));
const fail = (m) => { console.error('FAIL', m); process.exit(1); };

async function register(id, sk) {
  return new Promise((resolve) => {
    const w = ws('/relay/host?id=' + id);
    w.onmessage = async (e) => {
      const o = JSON.parse(e.data);
      if (o.t === 'chal') {
        const mac = await authMac(x25519(sk, unhex(o.pk)), unhex(o.n));
        w.send(JSON.stringify({ t: 'auth', pk: hex(x25519Public(sk)), mac: hex(mac) }));
      } else if (o.t === 'ok') resolve({ ok: true, w });
    };
    w.onclose = (e) => resolve({ ok: false, code: e.code });
  });
}

// 1. khoá thật của một ID → được nhận
const sk = crypto.getRandomValues(new Uint8Array(32));
const id = await deviceId(x25519Public(sk));
const r1 = await register(id, sk);
if (!r1.ok) fail('host thật bị từ chối');
// 2. người khác giả ID đó bằng khoá của mình → 4403
const r2 = await register(id, crypto.getRandomValues(new Uint8Array(32)));
if (r2.ok || r2.code !== 4403) fail('giả ID không bị chặn: ' + JSON.stringify(r2));
// 3. host thật vẫn online
const st = await (await fetch(base + '/relay/status?id=' + id)).json();
if (!st.online) fail('host thật mất sau lần giả');
r1.w.close();
// 3b. chính máy đó nối lại vẫn được (ID đã ghi cho khoá này)
const r3 = await register(id, sk);
if (!r3.ok) fail('host nối lại bị từ chối');
r3.w.close();
// 4. ID chưa online → 404 (không nâng cấp WebSocket)
const offOpen = await new Promise((res) => { const w = ws('/relay/connect?id=000000007'); w.onopen = () => { w.close(); res(true); }; w.onerror = () => res(false); });
if (offOpen) fail('máy chưa online mà vẫn mở được kênh');
// 5. sai định dạng ID → 400
if ((await fetch(base + '/relay/status?id=abc')).status !== 400) fail('id sai định dạng');
console.log('relay e2e OK – id', id);

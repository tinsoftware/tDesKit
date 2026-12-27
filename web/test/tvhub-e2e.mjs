// tDesKit – kiểm thử Gia đình từ xa trên máy chủ đang chạy (wrangler dev): node test/tvhub-e2e.mjs [http://127.0.0.1:8787]
import assert from 'node:assert/strict';
import { fakeTv } from './faketv.mjs';
import { parseLink, importKey, hello, accept, pack, unpack, unb64, hex } from '../public/tv/crypt.js';

const base = process.argv[2] || 'http://127.0.0.1:8787', wsb = base.replace(/^http/, 'ws');
const phone = (room, origin = base) => {
  const w = new WebSocket(`${wsb}/relay/tv/phone?room=${room}`, { headers: { Origin: origin } }), q = [], need = [];
  w.binaryType = 'arraybuffer';
  const put = (x) => (need.length ? need.shift()(x) : q.push(x));
  w.onmessage = (e) => put(typeof e.data === 'string' ? JSON.parse(e.data) : new Uint8Array(e.data));
  w.onclose = (e) => put({ closed: e.code });
  w.onerror = () => {};
  return { w, next: () => (q.length ? Promise.resolve(q.shift()) : new Promise((r) => need.push(r))) };
};
const join = async (link) => {
  const l = typeof link === 'string' ? parseLink(link) : link, p = phone(l.room), key = l.key instanceof Uint8Array ? await importKey(l.key) : l.key;
  const tv = await p.next();
  if (!tv.on) return { p, tv };
  const h = hello(l.dev);
  p.w.send(h.frame);
  const a = await p.next();
  if (a.closed) return { p, closed: a.closed };
  const ch = await accept(key, l.dev, h.np, a);
  assert.ok(ch, 'TV chứng minh được khoá');
  return { p, ch, ask: async (o, blob) => { p.w.send(await ch.seal(pack(o, blob))); return unpack(await ch.open(await p.next())); } };
};

const tv = await fakeTv(base), link = await tv.invite(), l = parseLink(link);
assert.equal(l.name, 'Tivi thử');
// ghép: đổi mã QR lấy khoá riêng, mã QR cũ hết dùng được
const a = await join(link), [r] = await a.ask({ i: 1, m: 'PAIR', name: 'Máy A' });
assert.equal(r.s, 200);
a.p.w.close();
assert.equal((await join(link)).closed, 4403, 'mã QR chỉ dùng một lần');
const mine = { room: l.room, dev: unb64(r.b.dev), key: unb64(r.b.key) }, b = await join(mine);
// tin nhắn + ảnh 800 KB tới nguyên vẹn
const pic = new Uint8Array(800000).map((_, i) => i * 7);
const [m] = await b.ask({ i: 2, m: 'POST', p: '/api/family/msg', q: { from: 'Mẹ', text: 'Ăn cơm' } }, pic);
assert.equal(m.b.msgs[0].text, 'Ăn cơm');
assert.equal(hex(tv.pic), hex(pic));
// khoá sai: không nhận ra TV; phát lại gói cũ: TV không giải được
const p2 = phone(l.room); await p2.next();
const h = hello(mine.dev); p2.w.send(h.frame);
assert.equal(await accept(await importKey(new Uint8Array(32)), mine.dev, h.np, await p2.next()), null);
const old = await b.ch.seal(pack({ i: 3, m: 'POST', p: '/api/family', b: { op: 'lock' } }));
b.p.w.send(old); await b.p.next(); const n = tv.log.length; b.p.w.send(old); await new Promise((x) => setTimeout(x, 300));
assert.ok(tv.log.slice(n).every((x) => x.err), 'phát lại phải bị từ chối');
// TV giả (khoá phòng sai) và trang web lạ không vào được
const bad = (url, headers) => new Promise((ok) => { const w = new WebSocket(url, { headers }); w.onopen = () => ok(false); w.onerror = () => ok(true); });
assert.ok(await bad(`${wsb}/relay/tv/host?room=${l.room}`, { Authorization: 'Bearer ' + '0'.repeat(64) }), 'giả TV');
assert.ok(await bad(`${wsb}/relay/tv/phone?room=${l.room}`, { Origin: 'https://example.com' }), 'trang lạ');
// tối đa 8 điện thoại
const many = []; for (let i = 0; i < 6; i++) { const p = phone(l.room); await p.next(); many.push(p); }
assert.ok(await bad(`${wsb}/relay/tv/phone?room=${l.room}`, { Origin: base }), 'quá 8 điện thoại');
many.forEach((p) => p.w.close());
// TV tắt: điện thoại biết ngay; TV mở lại (cùng khoá phòng) thì có lại
const c = phone(l.room); assert.equal((await c.next()).on, true);
tv.w.onclose = null; tv.w.close();
assert.equal((await c.next()).on, false);
const tv2 = await fakeTv(base, { secret: tv.secret });
assert.equal((await c.next()).on, true);
tv2.w.onclose = null; tv2.w.close();
console.log('tvhub e2e OK');
process.exit(0);

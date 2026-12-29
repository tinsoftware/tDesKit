// tDesKit – MÁY CHỦ CHUYỂN TIẾP (relay) qua Internet: Durable Object "RelayHub", mỗi ID máy 9 số một đối tượng (idFromName(id)).
// Chỉ ghép hai đầu WebSocket và chuyển byte – dữ liệu bên trong là kênh tDK1 đã mã hóa đầu cuối (X25519 + ChaCha20-Poly1305) giữa
// hai máy, máy chủ KHÔNG đọc được hình, phím, mật khẩu, tệp. Không lưu nội dung, chỉ đếm để chặn dò.
//
//   /relay/host?id=<9 số>         máy được điều khiển giữ kết nối điều khiển (WebSocket). Máy chủ gửi {t:'chal', pk, n}; máy trả
//                                 {t:'auth', pk, mac} với mac = HMAC-SHA256(X25519(khoá máy, pk máy chủ), "tdk relay auth" ‖ n) →
//                                 máy chủ kiểm mac và DeviceId(pk) = id (không ai giả được ID của máy khác). "ping" → "pong" tự trả
//                                 lời khi Durable Object ngủ (không tốn thời gian chạy).
//   /relay/connect?id=<9 số>      máy điều khiển: máy kia chưa online → 404; quá nhiều lần thử → 429. Có → máy chủ báo máy kia
//                                 {t:'in', s, k, ip}; byte đến trước khi máy kia nối kênh dữ liệu được giữ tạm (≤ 1 MB).
//   /relay/accept?id=&s=&k=       máy được điều khiển mở kênh dữ liệu cho phiên s (k = mã một lần do máy chủ cấp) → ghép với máy điều khiển.
//   /relay/status?id=<9 số>       {online} – cho giao diện.
// P2P (tdk_p2p): máy được điều khiển báo "p2p" lúc xác minh → máy chủ gửi máy điều khiển {t:'peer', p2p}; hai bên trao ứng viên địa chỉ UDP
// bằng tin chữ trên kênh này rồi tự đục NAT nối thẳng – thành công thì đóng kênh relay (máy chủ không còn chuyển dữ liệu phiên đó).
// Giới hạn: 8 phiên / ID, 30 lần kết nối / 10 phút / địa chỉ IP / ID, tin ≤ 1 MB.

export const RELAY_MAX_SESSIONS = 8;
export const RELAY_RATE = { max: 30, windowMs: 10 * 60 * 1000 };
export const RELAY_KEEP_MS = 180 * 86400 * 1000;

import { tvFetch, over } from './tvhub.js';

const enc = new TextEncoder();
const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
const unhex = (s) => {
  if (typeof s !== 'string' || !/^([0-9a-f]{2})*$/i.test(s)) return null;
  const o = new Uint8Array(s.length / 2);
  for (let i = 0; i < o.length; i++) o[i] = parseInt(s.substr(i * 2, 2), 16);
  return o;
};
const rand = (n) => crypto.getRandomValues(new Uint8Array(n));
const cat = (...a) => { const o = new Uint8Array(a.reduce((s, x) => s + x.length, 0)); let p = 0; for (const x of a) { o.set(x, p); p += x.length; } return o; };

/* ---------- X25519 (RFC 7748) – BigInt, chỉ dùng cho bước xác minh ID (vài lần mỗi lần máy nối) ---------- */
const P = (1n << 255n) - 19n;
const A24 = 121665n;
const md = (a) => { const r = a % P; return r < 0n ? r + P : r; };
const pw = (b, e) => { let r = 1n; b = md(b); while (e > 0n) { if (e & 1n) r = md(r * b); b = md(b * b); e >>= 1n; } return r; };
const leToBig = (u) => { let r = 0n; for (let i = u.length - 1; i >= 0; i--) r = (r << 8n) | BigInt(u[i]); return r; };
const bigToLe = (n) => { const o = new Uint8Array(32); for (let i = 0; i < 32; i++) { o[i] = Number(n & 255n); n >>= 8n; } return o; };
export function x25519(scalar, u) {
  const k = Uint8Array.from(scalar);
  k[0] &= 248; k[31] &= 127; k[31] |= 64;
  const uu = Uint8Array.from(u); uu[31] &= 127;
  const x1 = leToBig(uu), kn = leToBig(k);
  let x2 = 1n, z2 = 0n, x3 = x1, z3 = 1n, swap = 0n;
  for (let t = 254n; t >= 0n; t--) {
    const kt = (kn >> t) & 1n;
    swap ^= kt;
    if (swap) { [x2, x3] = [x3, x2]; [z2, z3] = [z3, z2]; }
    swap = kt;
    const a = md(x2 + z2), aa = md(a * a), b = md(x2 - z2), bb = md(b * b), e = md(aa - bb);
    const c = md(x3 + z3), d = md(x3 - z3), da = md(d * a), cb = md(c * b);
    x3 = md((da + cb) ** 2n); z3 = md(x1 * md((da - cb) ** 2n));
    x2 = md(aa * bb); z2 = md(e * md(aa + A24 * e));
  }
  if (swap) { [x2, x3] = [x3, x2]; [z2, z3] = [z3, z2]; }
  return bigToLe(md(x2 * pw(z2, P - 2n)));
}
const BASE = (() => { const b = new Uint8Array(32); b[0] = 9; return b; })();
export const x25519Public = (sk) => x25519(sk, BASE);

export async function sha256(u8) { return new Uint8Array(await crypto.subtle.digest('SHA-256', u8)); }
export async function hmac(key, msg) {
  const k = await crypto.subtle.importKey('raw', key, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return new Uint8Array(await crypto.subtle.sign('HMAC', k, msg));
}
/** ID 9 số – giống tdk_proto.DeviceId: SHA-256("tdk1 id9" ‖ khoá) → 64 bit đầu (big-endian) mod 10⁹ */
export async function deviceId(pk) {
  const h = await sha256(cat(enc.encode('tdk1 id9'), pk));
  let v = 0n;
  for (let i = 0; i < 8; i++) v = (v << 8n) | BigInt(h[i]);
  return String(v % 1000000000n).padStart(9, '0');
}
/** bằng chứng máy giữ khoá riêng của ID: HMAC(X25519(sk, serverPk), "tdk relay auth" ‖ nonce) */
export async function authMac(shared, nonce) { return hmac(shared, cat(enc.encode('tdk relay auth'), nonce)); }

/** ID đang thuộc khoá nào: 'ok' nhận, 'new' nhận và ghi lại, 'taken' từ chối. Ghi trong Durable Object nên máy đang tắt vẫn giữ được ID. */
export function claimId(own, pk, now) {
  if (own && own.pk !== pk && now - own.at < RELAY_KEEP_MS) return 'taken';
  return own && own.pk === pk && now - own.at < 86400 * 1000 ? 'ok' : 'new';
}

const okId = (s) => typeof s === 'string' && /^\d{9}$/.test(s);
const json = (o, status = 200) => new Response(JSON.stringify(o), { status, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' } });

/** Worker: chuyển /relay/* tới Durable Object của ID */
export async function relayFetch(req, env) {
  const url = new URL(req.url);
  if (url.pathname.startsWith('/relay/tv/')) return tvFetch(req, env, url);
  const m = /^\/relay\/(host|connect|accept|status)$/.exec(url.pathname);
  const id = url.searchParams.get('id');
  if (!m || !okId(id)) return json({ ok: false, code: 'bad' }, 400);
  if (!env.RELAY) return json({ ok: false, code: 'norelay' }, 503);
  if (m[1] !== 'status' && req.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return json({ ok: false, code: 'upgrade' }, 426);
  // giới hạn theo IP ở tầng Worker (mọi ID): giới hạn trong từng Durable Object không chặn được người dò lần lượt nhiều ID khác nhau
  if (m[1] !== 'accept' && over(relayIps, m[1] + ':' + (req.headers.get('CF-Connecting-IP') || '?'), RELAY_IP_LIMIT[m[1]]))
    return json({ ok: false, code: 'rate' }, 429);
  return env.RELAY.get(env.RELAY.idFromName(id)).fetch(req);
}

const relayIps = new Map();
// mỗi IP / 10 phút / máy chủ Worker: status (dò ID) · connect · host (máy nối lại khi mạng chập chờn)
const RELAY_IP_LIMIT = { status: { max: 120, windowMs: 600000 }, connect: { max: 60, windowMs: 600000 }, host: { max: 120, windowMs: 600000 } };

export class RelayHub {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.pending = new Map();   // sid → [message…] đến trước khi máy kia nối kênh dữ liệu
    this.rate = new Map();      // ip → [thời điểm…]
    try { state.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong')); } catch (e) { /* môi trường thử */ }
  }

  sockets(tag) { return this.state.getWebSockets(tag); }
  att(ws) { try { return ws.deserializeAttachment() || {}; } catch (e) { return {}; } }
  host() { return this.sockets('h').find((w) => this.att(w).ok) || null; }

  limited(ip) {
    const now = Date.now();
    const a = (this.rate.get(ip) || []).filter((t) => now - t < RELAY_RATE.windowMs);
    a.push(now);
    this.rate.set(ip, a);
    return a.length > RELAY_RATE.max;
  }

  accept(tags, att) {
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    this.state.acceptWebSocket(server, tags);
    server.serializeAttachment(att);
    return { client, server };
  }

  async fetch(req) {
    const url = new URL(req.url);
    const kind = url.pathname.split('/').pop();
    const id = url.searchParams.get('id');
    const ip = req.headers.get('CF-Connecting-IP') || req.headers.get('X-Real-IP') || '?';
    if (kind === 'status') {
      if (this.limited('s:' + ip)) return json({ ok: false, code: 'rate' }, 429);
      return json({ ok: true, online: !!this.host() });
    }
    if (kind === 'host') {
      if (this.limited('h:' + ip)) return json({ ok: false, code: 'rate' }, 429);
      // kết nối chưa xác minh: tối đa 4 (bỏ cái cũ nhất), tự đóng sau 15 giây – không ai giữ chỗ / làm nghẽn ID của người khác
      const wait = this.sockets('h').filter((w) => !this.att(w).ok);
      if (wait.length >= 4) try { wait[0].close(4408, 'timeout'); } catch (e) { /* */ }
      const sk = rand(32), n = rand(16);
      const { client, server } = this.accept(['h'], { role: 'h', id, sk: hex(sk), n: hex(n), ok: false, ip, at: Date.now() });
      await this.state.storage.setAlarm(Date.now() + 15000);
      server.send(JSON.stringify({ t: 'chal', pk: hex(x25519Public(sk)), n: hex(n) }));
      return new Response(null, { status: 101, webSocket: client });
    }
    if (kind === 'connect') {
      if (this.limited(ip)) return json({ ok: false, code: 'rate' }, 429);
      const h = this.host();
      if (!h) return json({ ok: false, code: 'offline' }, 404);
      // một IP giữ tối đa 2 phiên chưa được máy kia nhận – mở dồn để chiếm hết chỗ thì cắt phiên cũ nhất của chính IP đó
      const mine = this.sockets('c').filter((w) => this.att(w).ip === ip && !this.sockets('d:' + this.att(w).s).length);
      if (mine.length >= 2) try { mine[0].close(4408, 'timeout'); } catch (e) { /* */ }
      if (this.sockets('c').length >= RELAY_MAX_SESSIONS) return json({ ok: false, code: 'busy' }, 429);
      const s = hex(rand(8)), k = hex(rand(16));
      const { client, server } = this.accept(['c', 'c:' + s], { role: 'c', s, k, ip, at: Date.now() });
      if (!(await this.state.storage.getAlarm())) await this.state.storage.setAlarm(Date.now() + 15000);
      this.pending.set(s, { q: [], n: 0 });
      // báo máy điều khiển: máy kia có hẹn gặp P2P được không (bản cũ chỉ nhận dữ liệu tDK1 – tin chữ bị bỏ qua)
      server.send(JSON.stringify({ t: 'peer', p2p: !!this.att(h).p2p }));
      h.send(JSON.stringify({ t: 'in', s, k, ip }));
      return new Response(null, { status: 101, webSocket: client });
    }
    if (kind === 'accept') {
      const s = url.searchParams.get('s') || '', k = url.searchParams.get('k') || '';
      const c = this.sockets('c:' + s)[0];
      if (!c || this.att(c).k !== k || this.sockets('d:' + s).length) return json({ ok: false, code: 'nosession' }, 403);
      const { client, server } = this.accept(['d', 'd:' + s], { role: 'd', s });
      const p = this.pending.get(s);
      this.pending.delete(s);
      if (p) for (const m of p.q) server.send(m);
      return new Response(null, { status: 101, webSocket: client });
    }
    return json({ ok: false, code: 'bad' }, 400);
  }

  // đóng kết nối máy chưa xác minh sau 15 giây; dọn bảng đếm lượt (bảng nằm trong bộ nhớ – mất khi đối tượng ngủ, không sao)
  async alarm() {
    const now = Date.now();
    let left = false;
    for (const w of this.sockets('h')) {
      const a = this.att(w);
      if (a.ok) continue;
      if (now - (a.at || 0) >= 15000) try { w.close(4408, 'timeout'); } catch (e) { /* */ } else left = true;
    }
    for (const w of this.sockets('c')) {   // máy kia không mở kênh dữ liệu: trả chỗ
      const a = this.att(w);
      if (this.sockets('d:' + a.s).length) continue;
      if (now - (a.at || 0) >= 15000) { this.pending.delete(a.s); try { w.close(4408, 'timeout'); } catch (e) { /* */ } } else left = true;
    }
    for (const [k, v] of this.rate) if (!v.some((t) => now - t < RELAY_RATE.windowMs)) this.rate.delete(k);
    if (left) await this.state.storage.setAlarm(now + 15000);
  }

  async webSocketMessage(ws, msg) {
    const a = this.att(ws);
    if (a.role === 'h') {
      if (typeof msg !== 'string') return;
      let o;
      try { o = JSON.parse(msg); } catch (e) { return; }
      if (o.t !== 'auth' || a.ok) return;
      const pk = unhex(o.pk), mac = unhex(o.mac), sk = unhex(a.sk), n = unhex(a.n);
      let good = !!(pk && mac && pk.length === 32 && mac.length === 32);
      if (good) {
        const shared = x25519(sk, pk);
        // khoá công khai bậc thấp → bí mật chung toàn 0: không chứng minh được gì
        good = shared.some((b) => b !== 0);
        if (good) {
          const want = await authMac(shared, n);
          good = want.every((b, i) => b === mac[i]) && (await deviceId(pk)) === a.id;
        }
      }
      if (!good) { ws.close(4403, 'auth'); return; }
      // ID chỉ 9 số: khoá KHÁC không được chiếm chỗ máy đang online (chỉ chính khoá đó nối lại mới thay kết nối cũ)
      const old = this.sockets('h').filter((w) => w !== ws && this.att(w).ok);
      if (old.some((w) => this.att(w).pk !== o.pk.toLowerCase())) { ws.close(4409, 'taken'); return; }
      const pkh = o.pk.toLowerCase(), now = Date.now(), claim = claimId(await this.state.storage.get('own'), pkh, now);
      if (claim === 'taken') { ws.close(4409, 'taken'); return; }
      if (claim === 'new') await this.state.storage.put('own', { pk: pkh, at: now });
      for (const w of this.sockets('h')) if (w !== ws) try { w.close(4000, 'replaced'); } catch (e) { /* */ }
      ws.serializeAttachment({ role: 'h', id: a.id, ok: true, ip: a.ip, p2p: o.p2p === true, pk: o.pk.toLowerCase() });
      ws.send(JSON.stringify({ t: 'ok' }));
      return;
    }
    if (a.role === 'c') {
      const d = this.sockets('d:' + a.s)[0];
      if (d) { d.send(msg); return; }
      const p = this.pending.get(a.s);
      const size = typeof msg === 'string' ? msg.length : msg.byteLength;
      if (!p || p.n + size > 1024 * 1024) { ws.close(4408, 'timeout'); return; }
      p.q.push(msg); p.n += size;
      return;
    }
    if (a.role === 'd') {
      const c = this.sockets('c:' + a.s)[0];
      if (c) c.send(msg); else ws.close(1000, 'gone');
    }
  }

  async webSocketClose(ws, code, reason) {
    const a = this.att(ws);
    const shut = (list) => { for (const w of list) try { w.close(1000, 'peer'); } catch (e) { /* */ } };
    if (a.role === 'c') { shut(this.sockets('d:' + a.s)); this.pending.delete(a.s); }
    else if (a.role === 'd') shut(this.sockets('c:' + a.s));
    else if (a.role === 'h' && a.ok && !this.host()) { shut(this.sockets('c')); shut(this.sockets('d')); }
    try { ws.close(code === 1005 ? 1000 : code, reason); } catch (e) { /* đã đóng */ }
  }

  async webSocketError(ws) { return this.webSocketClose(ws, 1011, 'error'); }
}

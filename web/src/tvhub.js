// tDesKit – "Gia đình" từ xa: ghép TV (app tDesKit cho Android TV) với điện thoại của bố mẹ qua Internet. Mỗi TV một Durable Object "TvHub".
// Máy chủ chỉ chuyển gói đã mã hóa đầu cuối giữa điện thoại và TV (AES-256-GCM, khoá nằm trong mã QR ở phần sau dấu # nên không gửi lên đây);
// không đọc được tin nhắn, ảnh, giờ xem. Không lưu gì.
//
//   phòng = 32 ký tự hex = 16 byte đầu SHA-256("tdk tv room" ‖ khoá phòng 32 byte). Chỉ TV giữ khoá phòng → không ai giả được TV; số phòng
//   128 bit nên không dò được TV của người khác.
//   /relay/tv/host?room=   TV, đầu mục Authorization: Bearer <khoá phòng hex>. Kiểm ngay ở Worker, sai thì không tạo Durable Object.
//   /relay/tv/phone?room=  điện thoại (trang /tv, đúng Origin).
// Tin chữ: máy chủ → điện thoại {t:'tv', on} · máy chủ → TV {t:'in'|'out', s} · TV → máy chủ {t:'bye', s} (ngắt điện thoại chưa ghép).
// Tin nhị phân: điện thoại gửi gói g → TV nhận s(8 byte) ‖ g; TV gửi s ‖ g → điện thoại nhận g. "ping" → "pong" tự trả khi ngủ.

export const TV_MAX_PHONES = 8;
export const TV_MAX_MSG = 1000 * 1000;
export const TV_RATE = { max: 60, windowMs: 10 * 60 * 1000 };
export const TV_FLOOD = { max: 240, windowMs: 60 * 1000 };

const enc = new TextEncoder();
const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
const unhex = (s) => Uint8Array.from(s.match(/../g) || [], (h) => parseInt(h, 16));
const json = (o, status = 200) => new Response(JSON.stringify(o), { status, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' } });

export async function roomOf(secretHex) {
  const s = unhex(secretHex), p = enc.encode('tdk tv room'), a = new Uint8Array(p.length + s.length);
  a.set(p); a.set(s, p.length);
  return hex(await crypto.subtle.digest('SHA-256', a)).slice(0, 32);
}

/** đếm trong cửa sổ thời gian; true = quá giới hạn */
export function over(map, key, lim, now = Date.now()) {
  if (map.size > 5000) map.clear();
  const a = (map.get(key) || []).filter((t) => now - t < lim.windowMs).slice(-lim.max);
  a.push(now);
  map.set(key, a);
  return a.length > lim.max;
}

const ips = new Map();   // theo từng máy chủ Worker: chặn thô người gọi dồn dập vào nhiều phòng

export async function tvFetch(req, env, url) {
  const m = /^\/relay\/tv\/(host|phone)$/.exec(url.pathname), room = url.searchParams.get('room') || '';
  if (!m || !/^[0-9a-f]{32}$/.test(room)) return json({ ok: false, code: 'bad' }, 400);
  if (!env.TVHUB) return json({ ok: false, code: 'norelay' }, 503);
  if (req.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return json({ ok: false, code: 'upgrade' }, 426);
  if (over(ips, req.headers.get('CF-Connecting-IP') || '?', { max: 200, windowMs: 600000 })) return json({ ok: false, code: 'rate' }, 429);
  if (m[1] === 'host') {
    const k = /^Bearer ([0-9a-f]{64})$/.exec(req.headers.get('Authorization') || '');
    if (!k || (await roomOf(k[1])) !== room) return json({ ok: false, code: 'auth' }, 403);
  } else {
    let o = '';
    try { o = new URL(req.headers.get('Origin') || '').host; } catch (e) { /* */ }
    if (o !== url.host) return json({ ok: false, code: 'origin' }, 403);
  }
  // khoá phòng dừng ở đây, không chuyển tiếp
  const h = new Headers(req.headers);
  h.delete('Authorization');
  return env.TVHUB.get(env.TVHUB.idFromName(room)).fetch(new Request(req.url, { headers: h }));
}

export class TvHub {
  constructor(state) {
    this.state = state;
    this.rate = new Map();
    this.flood = new Map();
    try { state.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong')); } catch (e) { /* môi trường thử */ }
  }

  list(tag) { return this.state.getWebSockets(tag).filter((w) => w.readyState === undefined || w.readyState === 1); }
  att(ws) { try { return ws.deserializeAttachment() || {}; } catch (e) { return {}; } }
  put(ws, msg) { try { ws.send(msg); return true; } catch (e) { return false; } }
  shut(ws, code, why) { try { ws.close(code, why); } catch (e) { /* đã đóng */ } }
  host() { const l = this.list('h'); return l[l.length - 1] || null; }

  async fetch(req) {
    const kind = new URL(req.url).pathname.split('/').pop();
    if (over(this.rate, kind + ' ' + (req.headers.get('CF-Connecting-IP') || '?'), TV_RATE)) return json({ ok: false, code: 'rate' }, 429);
    const [client, server] = Object.values(new WebSocketPair());
    if (kind === 'host') {
      for (const w of this.list('h')) { w.serializeAttachment({ role: 'old' }); this.shut(w, 4000, 'replaced'); }
      this.state.acceptWebSocket(server, ['h']);
      server.serializeAttachment({ role: 'h' });
      this.put(server, '{"t":"ok"}');
      for (const p of this.list('p')) { this.put(server, JSON.stringify({ t: 'in', s: this.att(p).s })); this.put(p, '{"t":"tv","on":true}'); }
    } else {
      if (this.list('p').length >= TV_MAX_PHONES) return json({ ok: false, code: 'busy' }, 429);
      const s = hex(crypto.getRandomValues(new Uint8Array(8))), h = this.host();
      this.state.acceptWebSocket(server, ['p', 'p:' + s]);
      server.serializeAttachment({ role: 'p', s });
      if (h) this.put(h, JSON.stringify({ t: 'in', s }));
      this.put(server, JSON.stringify({ t: 'tv', on: !!h }));
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, msg) {
    const a = this.att(ws), text = typeof msg === 'string';
    if (a.role === 'p') {
      if (text) return;
      if (msg.byteLength > TV_MAX_MSG) return this.shut(ws, 1009, 'size');
      if (over(this.flood, a.s, TV_FLOOD)) return this.shut(ws, 4429, 'rate');
      const h = this.host();
      if (!h) { this.put(ws, '{"t":"tv","on":false}'); return; }
      const o = new Uint8Array(8 + msg.byteLength);
      o.set(unhex(a.s)); o.set(new Uint8Array(msg), 8);
      this.put(h, o);
    } else if (a.role === 'h') {
      if (text) {
        let o;
        try { o = JSON.parse(msg); } catch (e) { return; }
        if (o && o.t === 'bye' && typeof o.s === 'string') for (const p of this.list('p:' + o.s)) this.shut(p, 4403, 'auth');
        return;
      }
      if (msg.byteLength < 9 || msg.byteLength > TV_MAX_MSG + 8) return;
      const p = this.list('p:' + hex(msg.slice(0, 8)))[0];
      if (p) this.put(p, msg.slice(8));
    }
  }

  async webSocketClose(ws, code, reason) {
    const a = this.att(ws);
    if (a.role === 'p') {
      this.flood.delete(a.s);
      const h = this.host();
      if (h) this.put(h, JSON.stringify({ t: 'out', s: a.s }));
    } else if (a.role === 'h') {
      const other = this.list('h').some((w) => w !== ws);
      if (!other) for (const p of this.list('p')) this.put(p, '{"t":"tv","on":false}');
    }
    this.shut(ws, code === 1005 || code === 1006 ? 1000 : code, reason);
  }

  async webSocketError(ws) { return this.webSocketClose(ws, 1011, 'error'); }
}

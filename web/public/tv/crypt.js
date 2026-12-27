// tDesKit – kênh mã hóa đầu cuối giữa điện thoại và TV (khớp TvLink.kt của app TV – đổi một bên thì đổi cả hai).
//   liên kết ghép: /tv/#1.<phòng 16 byte>.<mã thiết bị 8 byte>.<khoá 32 byte>.<tên TV>   (base64url; phần sau # không gửi lên máy chủ)
//   điện thoại → TV  01 ‖ mã thiết bị ‖ Np(16)
//   TV → điện thoại  02 ‖ Nt(16) ‖ HMAC(khoá, "tdk tv srv" ‖ mã ‖ Np ‖ Nt)   → biết đúng là TV
//   k = HMAC(khoá, "tdk tv keys" ‖ mã ‖ Np ‖ Nt); hai chiều dùng khoá riêng: HMAC(k, "c2s"), HMAC(k, "s2c")
//   dữ liệu          10 ‖ AES-256-GCM(nonce = 4 byte 0 ‖ số thứ tự 8 byte, aad = 10) – số thứ tự tăng dần nên không phát lại được
//   nội dung         độ dài JSON u32 BE ‖ JSON ‖ tệp kèm (ảnh)
const enc = new TextEncoder(), dec = new TextDecoder();
export const cat = (...a) => { const o = new Uint8Array(a.reduce((n, x) => n + x.length, 0)); let p = 0; for (const x of a) { o.set(x, p); p += x.length; } return o; };
export const b64 = (u) => btoa(String.fromCharCode(...u)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
export const unb64 = (s) => Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));
export const hex = (u) => [...u].map((x) => x.toString(16).padStart(2, '0')).join('');

export function parseLink(s) {
  const m = /(?:^|#)1\.([\w-]{22})\.([\w-]{11})\.([\w-]{43})(?:\.([^\s]*))?$/.exec(String(s).trim());
  if (!m) return null;
  let name = '';
  try { name = decodeURIComponent(m[4] || ''); } catch (e) { /* tên hỏng thì bỏ */ }
  return { room: hex(unb64(m[1])), dev: unb64(m[2]), key: unb64(m[3]), name: name.slice(0, 60) };
}

/** Khoá nhập vào trình duyệt ở dạng không xuất ra được: mã chạy trong trang chỉ dùng được, không chép đi được. */
export const importKey = (raw) => crypto.subtle.importKey('raw', raw, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
const mac = async (k, ...p) => new Uint8Array(await crypto.subtle.sign('HMAC', k, cat(...p.map((x) => (typeof x === 'string' ? enc.encode(x) : x)))));
const same = (a, b) => a.length === b.length && a.reduce((d, x, i) => d | (x ^ b[i]), 0) === 0;
const aes = (raw, use) => crypto.subtle.importKey('raw', raw, 'AES-GCM', false, [use]);
const TAG = Uint8Array.of(0x10);
const nonce = (n) => { const o = new Uint8Array(12); new DataView(o.buffer).setBigUint64(4, BigInt(n)); return o; };

export const pack = (o, blob = new Uint8Array(0)) => { const j = enc.encode(JSON.stringify(o)), h = new Uint8Array(4); new DataView(h.buffer).setUint32(0, j.length); return cat(h, j, blob); };
export const unpack = (u) => { const n = new DataView(u.buffer, u.byteOffset).getUint32(0); return [JSON.parse(dec.decode(u.subarray(4, 4 + n))), u.subarray(4 + n)]; };

export class Channel {
  constructor(send, recv) { this.s = send; this.r = recv; this.ns = 0; this.nr = 0; }
  async seal(plain) { const n = nonce(this.ns++); return cat(TAG, new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv: n, additionalData: TAG }, this.s, plain))); }
  async open(frame) {
    if (frame[0] !== 0x10) throw new Error('frame');
    return new Uint8Array(await crypto.subtle.decrypt({ name: 'AES-GCM', iv: nonce(this.nr++), additionalData: TAG }, this.r, frame.subarray(1)));
  }
}

async function keys(key, dev, np, nt, client) {
  const k = await importKey(await mac(key, 'tdk tv keys', dev, np, nt));
  const c2s = await mac(k, 'c2s'), s2c = await mac(k, 's2c');
  return new Channel(await aes(client ? c2s : s2c, 'encrypt'), await aes(client ? s2c : c2s, 'decrypt'));
}
export function hello(dev) { const np = crypto.getRandomValues(new Uint8Array(16)); return { np, frame: cat(Uint8Array.of(1), dev, np) }; }
/** Điện thoại: kiểm câu trả lời của TV; null = không phải TV đã ghép. */
export async function accept(key, dev, np, frame) {
  if (frame.length !== 49 || frame[0] !== 2) return null;
  const nt = frame.slice(1, 17);
  return same(await mac(key, 'tdk tv srv', dev, np, nt), frame.slice(17)) ? keys(key, dev, np, nt, true) : null;
}
/** Phía TV – dùng cho kiểm thử. */
export async function answer(key, frame) {
  const dev = frame.slice(1, 9), np = frame.slice(9, 25), nt = crypto.getRandomValues(new Uint8Array(16));
  return { frame: cat(Uint8Array.of(2), nt, await mac(key, 'tdk tv srv', dev, np, nt)), ch: await keys(key, dev, np, nt, false) };
}

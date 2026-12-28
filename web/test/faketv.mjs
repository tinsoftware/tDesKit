// TV giả cho kiểm thử Gia đình từ xa: nối phòng, ghép máy, trả lời như app TV (RemoteLink.kt kho tTVKit).
import { b64, unb64, hex, importKey, answer, pack, unpack } from '../public/tv/crypt.js';
import { roomOf } from '../src/tvhub.js';

const rnd = (n) => crypto.getRandomValues(new Uint8Array(n));
export async function fakeTv(base, state = {}) {
  const secret = state.secret || rnd(32), room = await roomOf(hex(secret));
  const tv = { room, secret, keys: new Map(), sess: new Map(), log: [], push: null, drop: false, fam: { msgOn: true, overlay: true, admin: false, usage: true, timeOn: true, pinSet: true, ok: true, used: 1500, left: 900, parent: 0, reason: '', app: 'YouTube', msgs: [], ask: null, apps: [], rules: { workMin: 60, restMin: 90, bed: false, bedFrom: '21:00', bedTo: '06:30', breakEvery: 0, offAfter: 0, asks: 3, lockText: '', chores: '', guard: false, free: [] }, remote: { vapid: '', devs: [] } } };
  const newDev = async (name) => { const dev = rnd(8), key = rnd(32); tv.keys.set(hex(dev), { dev, raw: key, key: await importKey(key), name, fresh: !name }); return { dev, key }; };
  tv.invite = async () => { const { dev, key } = await newDev(''); return `${base}/tv/#1.${b64(unb64(b64(Uint8Array.from(room.match(/../g), (h) => parseInt(h, 16)))))}.${b64(dev)}.${b64(key)}.${encodeURIComponent('Tivi thử')}`; };
  const w = new WebSocket(base.replace(/^http/, 'ws') + '/relay/tv/host?room=' + room, { headers: { Authorization: 'Bearer ' + hex(secret) } });
  w.binaryType = 'arraybuffer';
  tv.w = w;
  let q = Promise.resolve();
  const reply = async (s, o, blob) => w.send(new Uint8Array([...unb64(b64(Uint8Array.from(s.match(/../g), (h) => parseInt(h, 16)))), ...await tv.sess.get(s).ch.seal(pack(o, blob))]));
  tv.event = async () => { for (const s of tv.sess.keys()) await reply(s, { e: 1 }); };
  const onBin = async (u) => {
    const s = hex(u.subarray(0, 8)), f = u.slice(8), x = tv.sess.get(s);
    if (f[0] === 1) {
      const d = tv.keys.get(hex(f.slice(1, 9)));
      if (!d) return w.send(JSON.stringify({ t: 'bye', s }));
      const a = await answer(d.key, f);
      tv.sess.set(s, { ch: a.ch, d });
      return w.send(new Uint8Array([...u.subarray(0, 8), ...a.frame]));
    }
    const [o, blob] = unpack(await x.ch.open(f));
    tv.log.push({ ...o, size: blob.length });
    let b = { error: 'nofound' }, st = 404;
    if (o.m === 'PAIR' && x.d.fresh) { const n = await newDev(o.name); tv.keys.delete(hex(x.d.dev)); st = 200; b = { dev: b64(n.dev), key: b64(n.key), name: 'Tivi thử' }; }
    else if (o.p === '/api/family/msg') { tv.fam.msgs = [{ id: tv.log.length, at: Date.now(), from: o.q.from, text: o.q.text, photo: blob.length > 0, state: 'show' }, ...tv.fam.msgs]; tv.pic = blob; st = 200; b = tv.fam; }
    else if (o.p === '/api/family') {
      st = 200;
      if (o.b?.op === 'grant') tv.fam.left += o.b.min * 60;
      if (o.b?.op === 'lock') tv.fam.reason = 'manual';
      if (o.b?.op === 'unlock') tv.fam.reason = '';
      if (o.b?.op === 'answer') tv.fam.ask = null;
      const pw = tv.fam.power;
      if (pw && o.b?.op === 'screen') pw.awake = o.b.on;
      if (pw && o.b?.op === 'sleep') pw.sleep = o.b.min * 60;
      if (pw && o.b?.op === 'plan') { Object.assign(pw.plan, o.b.plan); pw.plan.list.sort((a, c) => a.at < c.at ? -1 : 1); }
      if (o.b?.op === 'push') tv.push = o.b;
      if (o.b?.op === 'invite') { const link = await tv.invite(); b = { ...tv.fam, link }; } else b = tv.fam;
      tv.fam.remote.devs = [...tv.keys.values()].filter((d) => !d.fresh).map((d) => ({ id: b64(d.dev), name: d.name, at: Date.now(), me: d === x.d }));
    } else if (o.p === '/api/family/photo') return reply(s, { i: o.i, s: 200 }, tv.pic);
    await reply(s, { i: o.i, s: st, b });
  };
  w.onmessage = (e) => {
    if (typeof e.data !== 'string') { q = q.then(() => onBin(new Uint8Array(e.data))).catch((x) => tv.log.push({ err: String(x) })); return; }
    const o = JSON.parse(e.data);
    if (o.t === 'out') tv.sess.delete(o.s);
    if (o.t === 'ok') tv.ready();
  };
  await new Promise((ok, no) => { tv.ready = ok; w.onerror = () => no(new Error('host')); w.onclose = (e) => no(new Error('host ' + e.code)); });
  return tv;
}

// tDesKit web – kiểm thử: node --test test/*.test.js (không cần mạng: basic.js tắt khi không có env.ASSETS)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.js';
import { SLUGS, SITE, TOOLS, PAGES } from '../src/page.js';
import { ARTICLES, TOPICS, artPath, articleById, topicById, topicPath } from '../src/articles.js';
import { ICONS } from '../src/icons.js';
import { streamMbps } from '../public/js/bandwidth-core.js';
import { claimId } from '../src/relay.js';
import { b64, parseLink, importKey, hello, accept, answer, pack, unpack } from '../public/tv/crypt.js';
import { readFileSync } from 'node:fs';

const get = (path) => worker.fetch(new Request('https://tdeskit.tinsoftware.net' + path), {});

test('trang chủ vi / en: canonical, hreflang, liên kết mọi công cụ, nút tải bản máy tính', async () => {
  for (const [path, lang] of [['/', 'vi'], ['/en', 'en']]) {
    const r = await get(path);
    assert.equal(r.status, 200);
    const h = await r.text();
    assert.match(h, new RegExp(`<html lang="${lang}">`));
    assert.ok(h.includes(`<link rel="canonical" href="${SITE}${path === '/' ? '/' : path}">`));
    assert.ok(h.includes('hreflang="en"') && h.includes('hreflang="x-default"'));
    for (const s of SLUGS) assert.ok(h.includes(`href="${lang === 'en' ? '/en' : ''}/${s}"`), s);
    assert.ok(h.includes('tDesKit-releases/releases/latest'));
    assert.ok(h.includes('"@type":"FAQPage"') && h.includes('"@type":"SoftwareApplication"'));
    assert.ok(r.headers.get('content-security-policy').includes("default-src 'self'"));
    assert.ok(!/camera giám sát|RTSP|tCamKit|tcc-/i.test(h), 'không còn nội dung tCamKit');
  }
});

test('trang công cụ: tiêu đề riêng, HowTo, nạp đúng file JS, chữ giao diện, quyền micro / chia sẻ màn hình', async () => {
  const js = { 'quay-man-hinh-online': 'recorder', 'tinh-bang-thong-dieu-khien-tu-xa': 'bandwidth' };
  assert.deepEqual(TOOLS.map((x) => x.slug).sort(), Object.keys(js).sort());
  for (const s of Object.keys(js)) {
    for (const pre of ['', '/en']) {
      const r = await get(`${pre}/${s}`);
      assert.equal(r.status, 200, s);
      const h = await r.text();
      assert.ok(h.includes(`<script type="module" src="/js/${js[s]}.js">`), s);
      assert.ok(h.includes('id="tdk-ui"'), s);
      assert.ok(h.includes('"@type":"HowTo"'), s);
      assert.ok(h.includes(`<link rel="canonical" href="${SITE}${pre}/${s}">`), s);
      assert.ok(r.headers.get('permissions-policy').includes('display-capture=(self)'));
    }
  }
  assert.match(await (await get('/quay-man-hinh-online')).text(), /<title>Quay màn hình online/);
  assert.match(await (await get('/en/tinh-bang-thong-dieu-khien-tu-xa')).text(), /<title>Remote desktop &amp; screen sharing bandwidth/);
});

test('lõi tính băng thông: tăng theo độ phân giải, FPS, mức nét; không vượt trần hợp lý', () => {
  const a = streamMbps(1, 3, 1, 0), b = streamMbps(3, 3, 1, 0), c = streamMbps(1, 4, 1, 0), d = streamMbps(1, 3, 2, 0), v = streamMbps(1, 3, 1, 2);
  // trung bình tăng theo độ phân giải / FPS / nội dung; đỉnh = trần -maxrate của app (3 / 8 / 20M), không tăng theo độ phân giải
  assert.ok(b.avg > a.avg && c.avg > a.avg && d.peak > a.peak && v.avg > a.avg);
  assert.ok(a.peak <= 8.01 && a.avg < a.peak, JSON.stringify(a));   // 1080p30 Cân bằng: trần 8 Mbps như tdk_host
  for (const r of [0, 1, 2, 3]) for (const fp of [0, 1, 2, 3, 4]) for (const q of [0, 1, 2]) {
    const x = streamMbps(r, fp, q, 2);
    assert.ok(x.peak <= [3, 8, 20][q] + 1e-9 && x.avg <= x.peak);
  }
});

test('sitemap, robots, chính sách, đường dẫn lạ', async () => {
  const sm = await (await get('/sitemap.xml')).text();
  assert.equal((sm.match(/<url>/g) || []).length, (SLUGS.length + 1 + 1 + TOPICS.length + ARTICLES.length) * 2);
  assert.match(await (await get('/robots.txt')).text(), /Sitemap: https:\/\/tdeskit\.tinsoftware\.net\/sitemap\.xml/);
  const pv = await get('/privacy');
  assert.equal(pv.status, 302);
  assert.equal(pv.headers.get('location'), 'https://tinsoftware.net/app/tdeskit/privacy');
  assert.equal((await get('/khong-co')).status, 404);
  assert.equal((await get('/en/khong-co')).status, 404);
  assert.equal((await get('/en/privacy')).headers.get('location'), 'https://tinsoftware.net/en/app/tdeskit/privacy');
  const st = await (await get('/api/v1/status')).json();
  assert.equal(st.ok, true);
  assert.equal(st.app, 'tDesKit');
});

test('trang Hỏi đáp: FAQPage, mẹo, không nạp JS công cụ', async () => {
  for (const pg of PAGES) {
    for (const pre of ['', '/en']) {
      const r = await get(`${pre}/${pg.slug}`);
      assert.equal(r.status, 200, pg.slug);
      const h = await r.text();
      assert.ok(h.includes(`<link rel="canonical" href="${SITE}${pre}/${pg.slug}">`));
      assert.ok(h.includes('"@type":"BreadcrumbList"') && h.includes('"@type":"FAQPage"'));
      assert.ok(!h.includes('type="module"'), 'trang nội dung không nạp công cụ');
    }
  }
  const faq = await (await get('/hoi-dap-dieu-khien-tu-xa')).text();
  assert.ok(faq.includes('Mẹo nhanh') && faq.includes('màn hình khoá'));
});

test('blog (TS-SKILL mục 5): /blog/<slug> · /blog/cat/<chuyên mục> · /en/blog/…, Article + FAQPage + Breadcrumb 4 cấp, hreflang ghép cặp', async () => {
  const slugs = new Set(SLUGS);
  const seen = { vi: new Set(), en: new Set() };
  for (const tp of TOPICS) {
    assert.ok(ICONS[tp.icon], tp.id);
    assert.ok(ARTICLES.some((a) => a.topic === tp.id), `chuyên mục trống ${tp.id}`);
    for (const lang of ['vi', 'en']) {
      const path = topicPath(lang, tp);
      assert.equal(path, (lang === 'en' ? '/en/blog/cat/' : '/blog/cat/') + tp.slug[lang]);
      const h = await (await get(path)).text();
      assert.ok(h.includes('"@type":"CollectionPage"') && h.includes(`<link rel="canonical" href="${SITE}${path}">`), path);
      for (const a of ARTICLES.filter((x) => x.topic === tp.id)) assert.ok(h.includes(`href="${artPath(lang, a)}"`), `${path} → ${a.id}`);
      // slug chuyên mục ngôn ngữ kia, /chuyen-muc/, /category/ → 301
      for (const from of [(lang === 'en' ? '/en/blog/cat/' : '/blog/cat/') + tp.slug[lang === 'en' ? 'vi' : 'en'], (lang === 'en' ? '/en/blog/category/' : '/blog/chuyen-muc/') + tp.slug[lang]]) {
        if (from === path) continue;
        const r = await get(from);
        assert.equal(r.status, 301, from); assert.equal(new URL(r.headers.get('location')).pathname, path, from);
      }
    }
  }
  for (const a of ARTICLES) {
    assert.match(a.id, /^[a-z0-9-]+$/);
    assert.ok(topicById(a.topic), `${a.id}: chuyên mục ${a.topic}`);
    assert.ok(ICONS[a.icon], `biểu tượng ${a.icon}`);
    for (const sl of a.tools) assert.ok(slugs.has(sl), `${a.id} → công cụ ${sl}`);
    for (const id of a.related) assert.ok(articleById(id) && id !== a.id, `${a.id} → bài ${id}`);
    for (const lang of ['vi', 'en']) {
      const x = a[lang];
      assert.match(x.slug, /^[a-z0-9-]+$/);
      assert.ok(!seen[lang].has(x.slug), `slug trùng ${x.slug}`); seen[lang].add(x.slug);
      assert.ok(x.title && x.desc && x.h1 && x.secs.length >= 3 && x.faq.length >= 2 && x.app, `${a.id} ${lang}`);
      assert.ok(x.desc.length <= 185, `${a.id} ${lang}: mô tả quá dài (${x.desc.length})`);
      assert.ok(x.title.length <= 70 && x.title.endsWith(' | tDesKit'), `${a.id} ${lang}: tiêu đề (${x.title.length})`);
      const path = artPath(lang, a);
      assert.equal(path, (lang === 'en' ? '/en/blog/' : '/blog/') + x.slug);
      const r = await get(path);
      assert.equal(r.status, 200, path);
      const h = await r.text();
      for (const k of ['"@type":"Article"', '"articleSection"', '"@type":"FAQPage"', '"@type":"BreadcrumbList"', '"position":4', 'property="og:type" content="article"', 'href="#s1"',
        `<link rel="canonical" href="${SITE}${path}">`, `hreflang="vi" href="${SITE}${artPath('vi', a)}"`, `hreflang="en" href="${SITE}${artPath('en', a)}"`, `href="${topicPath(lang, topicById(a.topic))}"`])
        assert.ok(h.includes(k), `${path}: ${k}`);
      assert.ok(!h.includes('type="module"'));
      const o = await get((lang === 'en' ? '/en/blog/' : '/blog/') + a[lang === 'en' ? 'vi' : 'en'].slug);
      if (a.vi.slug !== a.en.slug) { assert.equal(o.status, 301); assert.equal(new URL(o.headers.get('location')).pathname, path); }
    }
  }
  const hub = await (await get('/blog')).text();
  assert.ok(hub.includes('"@type":"CollectionPage"'));
  for (const a of ARTICLES) assert.ok(hub.includes(`href="${artPath('vi', a)}"`), a.id);
  for (const tp of TOPICS) assert.ok(hub.includes(`href="${topicPath('vi', tp)}"`), tp.id);
  assert.ok((await (await get('/en/blog')).text()).includes('hreflang="vi" href="' + SITE + '/blog"'));
  assert.equal((await get('/blog/khong-co')).status, 404);
  assert.equal((await get('/blog/cat/khong-co')).status, 404);
  const home = await (await get('/en')).text();
  assert.ok(home.includes(`href="${artPath('en', articleById('lan'))}"`) && home.includes('href="/en/blog"'));
  const tool = await (await get('/tinh-bang-thong-dieu-khien-tu-xa')).text();
  assert.ok(tool.includes(`href="${artPath('vi', articleById('lan'))}"`), 'công cụ có bài liên quan');
  const sm = await (await get('/sitemap.xml')).text();
  for (const a of ARTICLES) assert.ok(sm.includes(`<loc>${SITE}${artPath('en', a)}</loc><lastmod>`), a.id);
  for (const tp of TOPICS) assert.ok(sm.includes(`<loc>${SITE}${topicPath('vi', tp)}</loc>`), tp.id);
});

test('SEO: mô tả gọn, không đánh dấu sai loại trang, không lặp hỏi đáp', async () => {
  for (const path of ['/', '/en', ...TOPICS.flatMap((tp) => [topicPath('vi', tp), topicPath('en', tp)]), '/blog', '/en/blog']) {
    const h = await (await get(path)).text();
    const d = /name="description" content="([^"]*)"/.exec(h)[1];
    assert.ok(d.length <= 215, `${path}: mô tả ${d.length}`);
    const blog = path.includes('/blog');
    assert.equal(h.includes('"@type":"WebApplication"'), !blog, path);
    assert.equal(h.includes('"@type":"FAQPage"'), !blog, path);
    assert.equal(h.includes('id="faq"'), !blog, path);
    for (const m of h.matchAll(/<script type="application\/ld\+json">(.*?)<\/script>/g)) JSON.parse(m[1]);
  }
});

test('/blog/cat (thiếu chuyên mục) → 301 về /blog', async () => {
  const r = await get('/blog/cat');
  assert.equal(r.status, 301);
  assert.equal(new URL(r.headers.get('location')).pathname, '/blog');
});

test('wrangler run_worker_first có mọi trang', () => {
  const w = readFileSync(new URL('../wrangler.jsonc', import.meta.url), 'utf8');
  for (const s of [...SLUGS, 'blog', 'blog/*']) assert.ok(w.includes(`"/${s}"`), s);
});

test('relay: X25519 (vector RFC 7748), /relay/* không có Durable Object → 503 / sai ID → 400', async () => {
  const { x25519Public, x25519 } = await import('../src/relay.js');
  const un = (h) => Uint8Array.from(h.match(/../g).map((x) => parseInt(x, 16)));
  const hx = (b) => [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
  const a = un('77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a');
  const b = un('5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb');
  assert.equal(hx(x25519Public(a)), '8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a');
  assert.equal(hx(x25519(a, x25519Public(b))), '4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742');
  assert.equal((await get('/relay/status?id=12345')).status, 400);
  assert.equal((await get('/relay/status?id=123456789')).status, 503);
});

test('ID máy chủ chuyển tiếp: khoá đầu tiên giữ ID, khoá khác bị từ chối tới khi bỏ lâu', () => {
  const day = 86400000, own = { pk: 'aa', at: 0 };
  assert.equal(claimId(undefined, 'aa', 1), 'new');
  assert.equal(claimId(own, 'aa', 1000), 'ok');
  assert.equal(claimId(own, 'aa', 2 * day), 'new');   // gia hạn mỗi ngày một lần
  assert.equal(claimId(own, 'bb', 100 * day), 'taken');
  assert.equal(claimId(own, 'bb', 181 * day), 'new');
});

test('Gia đình từ xa: mã hóa hai chiều, liên kết ghép, chữ đủ hai thứ tiếng', async () => {
  const key = crypto.getRandomValues(new Uint8Array(32)), dev = new Uint8Array(8).fill(5), k = await importKey(key);
  const h = hello(dev), a = await answer(k, h.frame), c = await accept(k, dev, h.np, a.frame);
  for (const x of ['một', 'hai']) assert.equal(unpack(await a.ch.open(await c.seal(pack({ x }))))[0].x, x);
  assert.deepEqual([...unpack(await c.open(await a.ch.seal(pack({ x: 1 }, Uint8Array.of(9, 8)))))[1]], [9, 8]);
  const f = await c.seal(pack({})); f[5] ^= 1;
  await assert.rejects(a.ch.open(f), 'gói bị sửa');
  const l = parseLink(`https://x/tv/#1.${b64(new Uint8Array(16).fill(1))}.${b64(dev)}.${b64(key)}.TV%20nh%C3%A0`);
  assert.deepEqual([l.room, l.name], ['01'.repeat(16), 'TV nhà']);
  assert.equal(parseLink('https://x/tv/#1.abc'), null);
  const js = readFileSync(new URL('../public/tv/tv.js', import.meta.url), 'utf8'), html = readFileSync(new URL('../public/tv/index.html', import.meta.url), 'utf8');
  const T = new Function(js.slice(js.indexOf('const T='), js.indexOf('const MAX_PIC')) + 'return T')();
  assert.deepEqual(Object.keys(T.vi).sort(), Object.keys(T.en).sort());
  for (const [, x] of html.matchAll(/data-t="(\w+)"/g)) assert.ok(T.vi[x], x);
  assert.ok(!/ on\w+=|<script(?! type="module" src)/.test(html), 'không có mã chèn trong trang (CSP)');
});

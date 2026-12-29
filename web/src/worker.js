// tDesKit – bản web (Cloudflare Worker): tdeskit.tinsoftware.net
//  - Trang HTML dựng sẵn cho SEO: / · /en · /<công cụ> · /en/<công cụ> (page.js); công cụ chạy trên trình duyệt (public/js).
//  - Blog: /blog · /blog/<slug> · /blog/cat/<chuyên mục> · /en/blog/… (articles.js – TS-SKILL mục 5).
//  - Quản trị từ tVietCalendar › Quản trị › tDesKit › Thiết lập (basic.js): SEO trang chủ, robots, sitemap, ads.txt, mã chèn, khu vực chèn.
//  - /privacy, /terms → trang chính sách của tDesKit trên tinsoftware.net.
//  - Không nhận file của người dùng, không lưu gì.
import { renderPage, renderArticle, renderHub, renderTopic, sitemap, SLUGS, SITE, INTRO_URL, INTRO_URL_EN, TOOLS, PAGES } from './page.js';
import { articleBySlug, artPath, topicBySlug, topicPath, LEGACY_ROOT, ARTICLES } from './articles.js';
import { relayFetch, RelayHub } from './relay.js';
import { TvHub } from './tvhub.js';
import { getBasic, getZones, zonesWith, cspWith, htmlWith, robotsTxt, sitemapWith } from './basic.js';

const VERSION = '0.1.0';

// Durable Object của máy chủ chuyển tiếp (relay.js) – phải xuất từ tệp chính của Worker
export { RelayHub, TvHub };

const CSP = "default-src 'self'; img-src 'self' data: blob: https:; media-src 'self' blob:; style-src 'self' 'unsafe-inline'; font-src 'self'; " +
  "script-src 'self' 'unsafe-inline'; connect-src 'self'; worker-src 'self' blob:; frame-ancestors 'none'; base-uri 'none'; form-action 'self'";
const SEC = { 'Strict-Transport-Security': 'max-age=31536000', 'X-Content-Type-Options': 'nosniff', 'Referrer-Policy': 'strict-origin-when-cross-origin', 'Permissions-Policy': 'camera=(), geolocation=(), microphone=(self), display-capture=(self)' };

/** /llms.txt (vi) · /en/llms.txt: tóm tắt trang + công cụ + bài viết (tiêu đề, đường dẫn, trả lời nhanh / mô tả) cho trợ lý AI */
function llmsTxt(lang) {
  const en = lang === 'en', pre = en ? '/en' : '';
  const L = [en ? '# tDesKit – remote desktop, presenting & screen recording (tinsoftware)' : '# tDesKit – điều khiển từ xa, trình chiếu & quay màn hình (tinsoftware)', '',
    en ? '> Free desktop app (Windows, Linux): control computers on the LAN or over the Internet by 9-digit ID with always-on end-to-end encryption, send files and folders, present to many viewers, record the screen pixel-exact, design screens for Android TV. No account, no hidden mode.'
      : '> Ứng dụng máy tính miễn phí (Windows, Linux): điều khiển máy khác trong mạng nội bộ hoặc qua Internet bằng ID 9 số, mã hóa đầu cuối luôn bật, gửi tệp / thư mục, trình chiếu cho nhiều người xem, quay màn hình chính xác từng pixel, soạn màn hình cho Android TV. Không tài khoản, không chế độ ẩn.', '',
    en ? '## Tools' : '## Công cụ'];
  for (const x of [...TOOLS, ...PAGES]) L.push(`- [${x[lang].name}](${SITE}${pre}/${x.slug}): ${x[lang].lead}`);
  L.push('', en ? '## Guides' : '## Bài viết');
  for (const a of ARTICLES) {
    const t = a[lang];
    L.push(`- [${t.name}](${SITE}${artPath(lang, a)}): ${(t.tldr && t.tldr.length ? t.tldr.join(' ') : t.desc)}`);
  }
  L.push('', en ? '## Download' : '## Tải về', `- ${en ? INTRO_URL_EN : INTRO_URL}`, '');
  return L.join('\n');
}

const json = (obj, status = 200) => new Response(JSON.stringify(obj), { status, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' } });

export default {
  async fetch(req, env = {}) {
    const url = new URL(req.url);
    const p = url.pathname.replace(/\/+$/, '') || '/';
    // máy chủ chuyển tiếp qua Internet (relay.js): /relay/host · /relay/connect · /relay/accept · /relay/status
    if (p.startsWith('/relay/')) return relayFetch(req, env);
    if (p === '/api/v1/status') return json({ ok: true, app: 'tDesKit', version: VERSION, tools: SLUGS });
    if (p.startsWith('/api/')) return json({ ok: false, code: 'notfound' }, 404);
    if (p === '/privacy' || p === '/terms') return Response.redirect(INTRO_URL + p, 302);
    if (p === '/en/privacy' || p === '/en/terms') return Response.redirect(INTRO_URL_EN + p.slice(3), 302);
    if (p === '/sitemap.xml') return new Response(sitemapWith(sitemap(), await getBasic(env), SITE), { headers: { 'Content-Type': 'application/xml; charset=utf-8', 'Cache-Control': 'public, max-age=3600' } });
    if (p === '/llms.txt' || p === '/en/llms.txt')
      return new Response(llmsTxt(p === '/llms.txt' ? 'vi' : 'en'), { headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'public, max-age=3600', ...SEC } });
    if (p === '/robots.txt') return new Response(robotsTxt(await getBasic(env), SITE), { headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'public, max-age=300' } });
    if (p === '/ads.txt') {
      const ads = String((await getBasic(env)).adsTxt || '').trim();
      return ads ? new Response(ads + '\n', { headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'public, max-age=300' } }) : new Response('Not found', { status: 404 });
    }
    // blog (TS-SKILL mục 5, mẫu tFolderAudit): /blog · /blog/<slug> · /blog/cat/<chuyên mục> (vi) – /en/blog · /en/blog/<slug> · /en/blog/cat/<category> (en);
    // /chuyen-muc/, /category/ → /cat/; slug của ngôn ngữ kia → 301 về đúng trang
    const bm = /^(\/en)?\/blog(?:\/(cat|chuyen-muc|category))?(?:\/([a-z0-9-]+))?$/.exec(p);
    if (bm) {
      if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method not allowed', { status: 405 });
      if (url.pathname !== p) return Response.redirect(url.origin + p + url.search, 301);   // một địa chỉ cho mỗi trang (bỏ "/" cuối)
      const lang = bm[1] ? 'en' : 'vi', oth = lang === 'en' ? 'vi' : 'en';
      const nf = () => new Response('Not found', { status: 404, headers: { 'Content-Type': 'text/plain; charset=utf-8', ...SEC } });
      let art = null, tp = null;
      if (bm[2]) {
        if (!bm[3]) return Response.redirect(url.origin + artPath(lang), 301);
        if (bm[2] !== 'cat') { const c = topicBySlug(lang, bm[3]) || topicBySlug(oth, bm[3]); return c ? Response.redirect(url.origin + topicPath(lang, c), 301) : nf(); }
        tp = topicBySlug(lang, bm[3]);
        if (!tp) { const o = topicBySlug(oth, bm[3]); return o ? Response.redirect(url.origin + topicPath(lang, o), 301) : nf(); }
      } else if (bm[3]) {
        art = articleBySlug(lang, bm[3]);
        if (!art) { const o = articleBySlug(oth, bm[3]); return o ? Response.redirect(url.origin + artPath(lang, o), 301) : nf(); }
      }
      const b = await getBasic(env), z = await getZones(env);
      const page = art ? renderArticle(lang, art, b) : tp ? renderTopic(lang, tp, b) : renderHub(lang, b);
      return new Response(zonesWith(htmlWith(page, b, false), z), {
        headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'public, max-age=300', 'Content-Security-Policy': cspWith(CSP, b, z), ...SEC },
      });
    }
    // bài từng đặt ở gốc tên miền → 301 về /blog/… (tDesKit chưa có – LEGACY_ROOT rỗng)
    const lg = /^(\/en)?\/([a-z0-9-]+)$/.exec(p);
    if (lg && LEGACY_ROOT.includes(lg[2])) return Response.redirect(url.origin + artPath(lg[1] ? 'en' : 'vi', articleBySlug('vi', lg[2])), 301);
    const m = /^(?:\/(en))?(?:\/([a-z0-9-]+))?$/.exec(p === '/' ? '' : p);
    if (m && (!m[2] || SLUGS.includes(m[2]))) {
      if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method not allowed', { status: 405 });
      if (url.pathname !== p && url.pathname !== '/') return Response.redirect(url.origin + p + url.search, 301);
      const b = await getBasic(env), z = await getZones(env);
      return new Response(zonesWith(htmlWith(renderPage(m[1] ? 'en' : 'vi', m[2] || '', b), b, !m[1] && !m[2]), z), {
        headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'public, max-age=300', 'Content-Security-Policy': cspWith(CSP, b, z), ...SEC },
      });
    }
    // đường dẫn lạ dưới /en → 404 thật (chuyển về trang chủ bị máy tìm kiếm coi là soft 404); còn lại: file tĩnh hoặc 404
    if (p.startsWith('/en/')) return new Response('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="robots" content="noindex"><title>Page not found | tDesKit</title><p>Page not found. <a href="/en">Go to tDesKit</a></p></html>',
      { status: 404, headers: { 'Content-Type': 'text/html; charset=utf-8', 'Content-Security-Policy': CSP, ...SEC } });
    if (env.ASSETS) return env.ASSETS.fetch(req);
    return new Response('Not found', { status: 404 });
  },
};

// Trang tùy chỉnh TV dùng từ xa = trang trong app TV (app/src/main/assets/web.html kho tTVKit), tách phần mã ra tệp riêng vì
// trang /tv không cho chạy mã nằm trong HTML. Sửa ở kho tTVKit rồi chạy lại: node web/scripts/tv-setup.mjs <web.html>
import fs from 'node:fs';

const src = process.argv[2], out = new URL('../public/tv/', import.meta.url);
let h = fs.readFileSync(src, 'utf8');
const cut = (a, b, to) => {
  const i = h.indexOf(a), j = h.indexOf(b, i + a.length);
  if (i < 0 || j < 0 || h.indexOf(a, i + 1) >= 0) throw new Error('không thấy đúng một: ' + a);
  const s = h.slice(i + a.length, j);
  h = h.slice(0, i) + to + h.slice(j + b.length);
  return s;
};
const js = cut('<script>', '</script>', '<script src="/tv/setup.js" defer></script>').trim();
const fonts = /@font-face\{[^}]*\}\n?/g;
if ((h.match(fonts) || []).length !== 2) throw new Error('phông');
h = h.replace(fonts, '').replace('<style>', '<link rel="stylesheet" href="/fonts/eco.css">\n<meta name="robots" content="noindex">\n<style>');
if (/<script(?! src)|\son\w+=/.test(h)) throw new Error('còn mã trong HTML');
fs.writeFileSync(new URL('setup.html', out), h);
fs.writeFileSync(new URL('setup.js', out), '// Sinh tự động từ kho tTVKit bằng web/scripts/tv-setup.mjs – không sửa tay.\nif (window === parent) location.replace("/tv/");\n' + js + '\n');

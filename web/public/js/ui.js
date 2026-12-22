// tDesKit web – tiện ích dùng chung cho các công cụ (chữ giao diện lấy từ <script id="tdk-ui">, do trang dựng sẵn).
export const U = JSON.parse(document.getElementById('tdk-ui')?.textContent || '{}');
export const $ = (id) => document.getElementById(id);
/** "%1 / %2" → thay theo thứ tự */
export const f = (s, ...a) => String(s).replace(/%(\d)/g, (_, i) => a[i - 1] ?? '');
export function say(el, text, err = false) {
  el.textContent = text || '';
  el.className = err ? 'msg err' : 'msg';
}
export function download(blob, name) {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = name;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 30000);
}
export const readText = (file) => file.text();
export const baseName = (n) => String(n || "video").replace(/\.[^.]+$/, '');
export const extOf = (n) => (/\.([^.]+)$/.exec(String(n || '')) || [, ''])[1].toLowerCase();
export const tstr = (s) => { s = Math.max(0, s); const m = Math.floor(s / 60); return m + ':' + (s - m * 60).toFixed(1).padStart(4, '0'); };
export const human = (b) => (b >= 1e6 ? (b / 1e6).toFixed(1) + ' MB' : Math.max(1, Math.round(b / 1e3)) + ' KB');

// tDesKit – nhận thông báo từ TV (con xin xem thêm…). TV mã hóa sẵn nội dung cho đúng điện thoại này; không lưu đệm trang.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));
self.addEventListener('push', (e) => {
  let d = {};
  try { d = e.data.json(); } catch (x) { /* thông báo trống */ }
  e.waitUntil(self.registration.showNotification(d.t || 'tDesKit TV', { body: d.b || '', icon: '/icon-192.png', badge: '/icon-192.png', tag: d.g || 'tdk-tv', renotify: true, data: { r: d.r || '' } }));
});
self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  const r = /^[0-9a-f]{32}$/.test(e.notification.data?.r || '') ? '?tv=' + e.notification.data.r : '';
  e.waitUntil((async () => {
    const l = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    const c = l.find((x) => new URL(x.url).pathname.startsWith('/tv'));
    if (c) { c.postMessage({ tv: e.notification.data.r }); return c.focus(); }
    return self.clients.openWindow('/tv/' + r);
  })());
});

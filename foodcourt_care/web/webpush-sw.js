self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('push', event => {
  event.waitUntil((async () => {
    // Suppress expired/unsubscribed device notifications, including queued sends.
    if (!await self.registration.pushManager.getSubscription()) return;
    let data = {};
    try { data = event.data?.json() || {}; } catch (_) {}
    await self.registration.showNotification('FoodCourtCare', {
      body: 'มีแจ้งเตือนใหม่ กรุณาเข้าสู่ระบบเพื่อดูรายละเอียด',
      tag: typeof data.tag === 'string' ? data.tag : 'foodcourtcare',
      icon: new URL('icons/Icon-192.png', self.location.href).href,
      data: {url: new URL('./#/notifications', self.location.href).href},
    });
  })());
});
self.addEventListener('notificationclick', event => {
  event.notification.close();
  // Destination is hardcoded to the inbox, never trusted from push payload.
  event.waitUntil(self.clients.openWindow(new URL('./#/notifications', self.location.href).href));
});

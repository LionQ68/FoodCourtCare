// No credentials are persisted here. Subscription registration uses the app's
// authenticated API client; this bridge only handles browser permission.
window.fccPushPermission = async function () {
  if (!window.isSecureContext || !('serviceWorker' in navigator) || !('PushManager' in window))
    throw new Error('เบราว์เซอร์นี้ไม่รองรับ Push หรือยังไม่ได้ใช้ HTTPS');
  const permission = await Notification.requestPermission();
  if (permission !== 'granted') throw new Error('ยังไม่ได้อนุญาตแจ้งเตือน กรุณาตรวจสิทธิ์ในเบราว์เซอร์');
  return true;
};
window.fccEnablePush = async function (key) {
  if (Notification.permission !== 'granted') throw new Error('ยังไม่ได้อนุญาตแจ้งเตือน');
  const registration = await navigator.serviceWorker.register('webpush-sw.js', {scope: 'push/'});
  if (!registration.active) await new Promise((resolve, reject) => {
    const worker = registration.installing || registration.waiting;
    if (!worker) return reject(new Error('Service worker ยังไม่พร้อม'));
    worker.addEventListener('statechange', () => {
      if (worker.state === 'activated') resolve();
      if (worker.state === 'redundant') reject(new Error('Service worker ติดตั้งไม่สำเร็จ'));
    });
  });
  let subscription = await registration.pushManager.getSubscription();
  if (!subscription) {
    const raw = atob(key.replace(/-/g, '+').replace(/_/g, '/'));
    const applicationServerKey = Uint8Array.from(raw, c => c.charCodeAt(0));
    subscription = await registration.pushManager.subscribe({userVisibleOnly: true, applicationServerKey});
  }
  return JSON.stringify(subscription.toJSON());
};
window.fccDisablePush = async function () {
  if (!('serviceWorker' in navigator)) return '';
  const registration = await navigator.serviceWorker.getRegistration(new URL('push/', document.baseURI));
  const subscription = await registration?.pushManager.getSubscription();
  if (!subscription) return '';
  const endpoint = subscription.endpoint;
  await subscription.unsubscribe();
  for (const notice of await registration.getNotifications()) notice.close();
  return endpoint;
};

const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');
const assert = require('node:assert/strict');
const handlers = {};
const shown = [];
const opened = [];
let subscribed = true;
const self = {
  location: {href: 'https://example.test/app/webpush-sw.js'},
  addEventListener: (event, handler) => handlers[event] = handler,
  skipWaiting() {},
  registration: {
    pushManager: {getSubscription: async () => subscribed ? {} : null},
    showNotification: async (title, options) => shown.push({title, options}),
  },
  clients: {openWindow: async url => opened.push(url)},
};
runInNewContext(readFileSync('web/webpush-sw.js', 'utf8'), {self, URL});
(async () => {
  let pending;
  handlers.push({data: {json: () => ({tag: 'fcc-1', body: 'secret', url: 'https://evil.test'})}, waitUntil: p => pending = p});
  await pending;
  assert.equal(shown.length, 1);
  assert.equal(shown[0].options.body.includes('secret'), false);
  assert.equal(shown[0].options.tag, 'fcc-1');
  handlers.notificationclick({notification: {close() {}}, waitUntil: p => pending = p});
  await pending;
  assert.equal(opened[0], 'https://example.test/app/#/notifications');
  subscribed = false;
  handlers.push({waitUntil: p => pending = p});
  await pending;
  assert.equal(shown.length, 1);
  console.log('Web push worker tests passed');
})().catch(error => { console.error(error); process.exitCode = 1; });

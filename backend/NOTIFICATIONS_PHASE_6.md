# Phase 6 — Web Push (browser/PWA)

Implemented opt-in browser subscriptions, encrypted subscription storage, token ownership, private lock-screen messages, retries (up to five), expired-subscription cleanup and logout revocation. Native Android/iOS Firebase/APNs integration is not included.

## Deployment prerequisites

1. `composer install` and `php artisan migrate`.
2. Generate VAPID keys using `Minishlink\WebPush\VAPID::createVapidKeys()` in a secure local environment. Set `WEBPUSH_PUBLIC_KEY`, `WEBPUSH_PRIVATE_KEY`, `WEBPUSH_SUBJECT` (your real HTTPS site URL or mailto contact) in server environment. Never commit or send private keys to the browser. Keys are not generated or activated by this change because the deployment contact/domain has not been supplied. On this XAMPP installation set `OPENSSL_CONF=C:/xampp/php/extras/ssl/openssl.cnf` in the process environment BEFORE starting PHP/Apache/scheduler. Setting it after PHP starts is insufficient. Adjust that path on other hosts.
3. Serve the built Flutter web app over HTTPS (localhost is development only). Keep `webpush.js` and `webpush-sw.js` with the build. The worker uses a separate `push/` scope, avoiding Flutter's worker scope.
4. Run the existing scheduler. It runs inbox delivery and `notifications:push` once per minute. A shared cache is required for worker locking on multiple servers.
5. User opens notification center → Push menu → enable. Browser permission is requested only on opt-in. Test with a new inbox event while the tab is closed, then click the OS notification to open the authenticated inbox.

Browser/OS policies can prevent delivery when the browser is completely terminated. This is not a guarantee of background execution on every device. Denied permission must be changed in browser settings. Lock-screen payloads contain only a generic message/tag, never nutrition, amounts, slips or account information. Notification clicks open the inbox, not arbitrary URLs.

Backend logout currently revokes all account tokens; push subscriptions are likewise removed for that account. Browser unsubscribe also runs before client logout, including offline logout attempts. A successful browser send is not proof of display/read. A crash after remote acceptance can cause a retry; stable notification tags replace duplicate OS cards.

Configuration is deliberately disabled until all three VAPID settings exist. Native push and actual production delivery remain deployment follow-up. Tests mock push transport; no real device push is claimed by automated tests.

Library: https://github.com/web-push-libs/web-push-php

Composer audit during implementation reported existing dependency advisories (21 across 3 packages). Review `composer audit` and remediate before public deployment; adding Web Push did not upgrade the application's existing framework/HTTP dependencies.

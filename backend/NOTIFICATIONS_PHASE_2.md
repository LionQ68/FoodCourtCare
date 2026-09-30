# Phase 2: notification center

The shared Flutter `/notifications` page is reachable from the customer home
bell, profile, and vendor/admin sidebar bells (rail on narrow screens).
It supports all/unread filters, local-date groups, paginated loading, pull to
refresh, reading individual messages, and reading all messages.

API (authenticated, recipient scoped):
- GET `/api/notifications?unread=1&page=1&per_page=20` (max 50 per page).
- GET `/api/notifications/unread-count` counts the entire inbox.
- PUT `/api/notifications/read-all` updates only currently unread rows owned by
  the caller. PUT `/api/notifications/{id}/read` preserves the first read time.

The client accepts `message` and legacy `body`. The duplicate repository paths
now export the same implementation. No inbox contents are cached across accounts;
late requests are discarded when the provider's account or filter changes.

Known payload destinations are resolved locally by role. Customer order alerts
open `/order/{id}`; vendor order alerts open order history filtered to that ID,
with a button to return to all orders. Menu and vendor approval alerts link to
the appropriate management pages. Unknown types show the complete message in a
dialog. Arbitrary URLs in payloads are not followed. Destination APIs retain
their own access checks.

The unread badge is refreshed when loading/refreshing the center, reading
messages and returning from the center. Realtime/push updates remain in later
phases. Phase 1's scheduler must run for outbox messages to enter the inbox.

Verification: NotificationFoundationTest, notification_center_test.dart and
cross_account_session_leakage_test.dart. No database migration is needed in
Phase 2. Rebuild/restart the Flutter client to load the new UI.

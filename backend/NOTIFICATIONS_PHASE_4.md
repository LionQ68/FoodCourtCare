# Phase 4 — approval notifications

New vendor registrations and new menu submissions enqueue a pending notice to their owner and active administrators. Menu submissions use MenuService's existing recipe transaction. Vendor registration now saves the user, vendor and outbox atomically.

Admin status changes notify only the owner. Vendor rejection includes the existing rejection note; menu review has no rejection-reason field in the current workflow. Returning to pending also alerts active admins. Repeated identical status requests do not notify again. Row locks serialize status changes, and each actual transition uses a new event key so later review cycles are not suppressed.

Destinations reuse Phase 2: admin menus/vendors, vendor menus/settings. These open the management list, not a specific row. No sales, payment or slip data is included. Delivery uses the Phase 1 scheduler; no push or email is enabled.

Important existing access restriction: pending/rejected vendors cannot log in. Their notifications are persisted but cannot be viewed until access is restored. This phase deliberately does not weaken account permissions. Immediate off-app rejection delivery requires a later email/push channel.

Tests: ApprovalNotificationTest, NotificationFoundationTest, notification_center_test.dart.

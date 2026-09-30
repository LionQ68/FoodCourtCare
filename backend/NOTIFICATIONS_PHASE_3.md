# Phase 3: payment and order notifications

- Each rejected slip or provider failure queues one customer notification per verification attempt. Messages identify the vendor; payloads contain IDs only, not account numbers or private slip paths.
- Successful payment uses the existing customer `order.status_changed` / `paid` event per generated vendor order. It is committed with payment fulfillment, not when OCR merely validates an image.
- Creating a paid kitchen ticket queues `order.vendor_new` for that vendor's owner. Unpaid/failed vendors receive no order notification. Selecting it opens KDS.
- Accepted, preparing, ready, completed and cancelled order transitions notify the customer. Cancelled orders also notify the owner and open the matching order history. Legacy OrderService transitions use the same deduplicated events.
- Stable order/status and attempt keys prevent duplicate notifications on retries. Outbox/inbox delivery remains Phase 1's scheduler (`php artisan schedule:work` locally, or the production scheduler). No realtime/push delivery is introduced.
- Failed-slip notifications currently open a full-message dialog, not an unrelated active checkout. Resubmission is through the original payment screen; restoring an expired checkout from notification ID is not implemented.
- OCR mode is temporary image-based checking, not bank confirmation. Notification delivery never upgrades that assurance.

Regression checks: NotificationFoundationTest, VendorOcrPaymentTest, BankTransferSlipPaymentTest and Flutter notification_center_test.dart.

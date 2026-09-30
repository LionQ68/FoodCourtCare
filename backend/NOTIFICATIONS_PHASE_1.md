# Notification foundation

`notifications` is the only inbox exposed by the API. `notification_outbox`
stores durable delivery intent. `order_notifications` remains a compatibility
log for existing order consumers; no existing history is deleted.

Call `NotificationService::enqueue($recipient, $eventKey, $type, $title,
$message, $data)` inside the business transaction. Use a stable key for the
specific event, not a random key on each retry. The unique recipient/event pair
prevents duplicate enqueue and delivery. Data may contain entity IDs; destination
APIs must still authorize the authenticated user. Do not put bank/slip contents
or other users' private information into notification payloads.

The existing order `send()` adapter now writes pending intent. Delivery runs in
a separate scheduler process, so rolled-back orders have no message, and inbox
delivery failure cannot roll back an order. Intent persistence itself is atomic
with the business transaction: a database failure at that point must roll back
rather than silently lose the event.

## Local/deployment setup

1. Run `php artisan migrate`.
2. Run `php artisan notifications:deliver --import-legacy` once to import existing
   in-app order history. It is safe to repeat; read timestamps are preserved.
3. Keep `php artisan schedule:work` running locally, or run Laravel's scheduler
   every minute on the server. `notifications:deliver` is scheduled every minute.

Delivery locks each outbox row and writes the inbox plus delivery status in a
transaction. Failed deliveries back off at 30, 60, 120 and 240 seconds, stopping
after five attempts. Inspect `notification_outbox` for failed rows; `last_error`
contains only the exception class. After fixing the cause, run
`php artisan notifications:deliver --retry-failed` to requeue exhausted rows.
`delivered` means persisted in the in-app inbox, not seen by the device.

GET `/api/notifications` is scoped to the current user. PUT
`/api/notifications/{id}/read` rejects other users' IDs with 404 and preserves the
first read time. The inbox read time is authoritative. The old order log is not
used to compute unread counts.

Phase 1 does not add UI, push/email/SMS delivery or new business event types.
The existing order status hooks are connected; later phases add more producers.

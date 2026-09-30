# Vendor confirmation before paid

New bank-transfer checkout payments are split per vendor (`vendor_review` provider). Upload stores the original slip privately and sets `raw_payload.review.status=pending`; the Payment remains pending, with no Order/KitchenTicket yet. OCR is no longer a prerequisite or an authority to mark these payments paid.

KDS has a separate review panel with customer, vendor-scoped menu items, amount, and the immutable receiver snapshot. Only the owning vendor can retrieve a slip or decide. Approval requires the vendor-entered bank transaction reference after checking the actual account balance. Rejection requires a reason and allows a replacement slip. Pending uploads are idempotent; decisions include attempt IDs to reject stale reviews.

Approval, reference/image claims, audit reviewer/time, Payment paid, Order, queue, ticket and notification intent commit together. Duplicate approvals do not create orders again; other vendors remain unpaid until independently confirmed. A rejected attempt does not create a kitchen ticket. The approved slip remains available through the existing vendor order-history proof endpoints.

Existing paid payments are unchanged. Previously created vendor OCR payments switch to review on their next upload; OCR's previous automatic confirmation is blocked. Unpaid central-account payments cannot be attributed to one vendor, so further uploads are blocked with instructions to contact support with the original slip and not transfer again. They are not retroactively assigned to a vendor.

Client polls pending payment state every 10 seconds after upload and also provides manual refresh. KDS review panel refreshes every 10 seconds. Notifications use the existing outbox/scheduler.

Tests: VendorPaymentReviewTest, Flutter vendor_kitchen_page_test.dart, central_transfer_payment_test.dart. Legacy VendorOcrPaymentTest expectations of immediate paid after upload are superseded by this flow.

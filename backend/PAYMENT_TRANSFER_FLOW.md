# Central bank-transfer payment audit

Implemented for the requested FoodCourtCare central-receiver flow. Vendor QR settings and historical paid records are preserved, but new checkout transfers do not use vendor QR images.

## Flow

1. `POST /api/payments/create` with `provider=bank_transfer` creates exactly one pending Payment per checkout. Checkout total, recipient and per-vendor allocations are snapshotted. No orders or kitchen tickets are created yet.
2. The app shows FoodCourtCare, the configured account holder/number, QR and full total. Missing configuration blocks creation before asking the customer to transfer.
3. Upload a JPEG/PNG/WebP slip (maximum 4 MB) to `POST /api/payments/{id}/slip`.
4. Slips are saved to `storage/app/private/payment-slips`. The API does not expose private paths or raw provider responses.
5. `SlipVerificationProviderInterface` is bound to EasySlip v2. There is no image-only/local payment acceptance fallback.
6. The backend requires provider success, a transaction reference, exact amount in satang, THB, the exact registered full recipient account and bank code, and a transfer timestamp not before Payment creation or in the future. Times use bank timestamp precision (seconds).
7. Database unique constraints reserve both transaction-reference hash and image hash. Payment locking serialises same-payment uploads. Validated evidence is saved before fulfillment so a retry can reuse that evidence.
8. `PaymentService.confirmPayment()` requires a validated EasySlip attempt and its unique claim. In one transaction it marks the attempt verified and Payment paid, creates per-vendor orders/queues/KDS tickets and in-app notifications. KDS creation events are dispatched after commit. Vendor order totals add up to the original charged total.
9. Rejected/provider-error slips leave Payment pending and create no orders. A failed fulfillment transaction rolls back payment/orders/queues/notifications; the validated original slip remains reserved and can be submitted again without another verification API call. A valid transferred payment can be completed after the checkout UI timer expires so an already transferred customer is not asked to pay again.

Customer-supplied legacy payment confirmations, unsigned mock callbacks and dummy refund endpoints are blocked. Payment status reads never confirm money. Vendor counter approval cannot confirm a bank transfer.

Vendors can retrieve proof only for their own orders through authenticated `payment-proof` and `payment-slip` endpoints. For central payments the proof identifies both the total bank transfer and that vendor's own order amount. A central slip can contain the combined payment total; it is not a per-vendor transfer receipt.

## Required deployment settings

Set these on the **backend only**, in `.env` or the deployment secret manager. Never put the API key in Flutter or paste it in chat:

```dotenv
EASYSLIP_API_KEY=<your real EasySlip key>
EASYSLIP_VERIFY_URL=https://api.easyslip.com/v2/verify/bank
EASYSLIP_TIMEOUT=20
TRANSFER_ACCOUNT_NAME=<actual recipient account holder>
TRANSFER_ACCOUNT_NUMBER=<full bank account number, not masked>
TRANSFER_BANK_CODE=<three-digit bank code>
TRANSFER_QR_PATH=public/payment-qr/default_vendor_payment_qr.jpg
```

Register the same recipient with EasySlip. The supplied QR is retained as the default image; verify that its recipient really matches these settings before enabling transfers. A QR picture alone does not supply enough verified account information. To change the central QR, use an application image path/URL and ensure image CORS permits Flutter web to load it. Vendor QR uploads no longer change the central recipient.

```shell
php artisan migrate --path=database/migrations/2026_09_12_000300_create_payment_slip_claims_table.php --force
php artisan config:clear
php artisan payments:check-transfer
```

The check prints presence/readiness, never credentials; it does not call EasySlip or certify the QR. Restart long-running backend workers and rebuild/reload the Flutter client after deployment.

Existing per-vendor pending transfers are not silently merged into a new central payment. Their upload is blocked as a legacy flow; review any already transferred funds manually before asking that customer to create/pay a new checkout. Historical mock-paid records are **not** evidence of real bank settlement and have not been retroactively changed by this audit. A provider duplicate after an ambiguous network failure may require manual investigation; the system must not bypass the duplicate check or request another transfer automatically.

## Verification

Feature tests use Laravel HTTP fakes shaped like the real EasySlip v2 response, not a fake image-validation payment provider. Tests cover multiple vendors, rejected amount/account/bank/currency/time/reference, external and local duplicate detection, private proof authorization, idempotent creation/submission, provider outage, order rollback/retry, and queue-number reuse. Flutter tests cover central receiver presentation and pending-to-paid state with multiple order IDs.

Real bank verification has **not** been exercised on this machine: API key and central recipient settings are missing. Complete a controlled end-to-end test with a real valid slip only after these are configured. Do not mark a payment paid to work around missing credentials.

Reference: [Official EasySlip bank verification API v2](https://document.easyslip.com/en/v2/verify/bank/). `matchAccount=true`, `matchAmount`, and `checkDuplicate=true` are sent; the app independently validates the returned recipient and transaction data.

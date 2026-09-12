# Temporary per-vendor slip OCR

Set PAYMENT_VERIFICATION_MODE=image_ocr in the backend environment and run php artisan config:clear. Install local dependencies with npm ci in backend/ocr. Node.js is required. Run php artisan payments:check-transfer to check the OCR runtime. Apply database migrations first.

Each vendor must save a QR image, account holder name, full account number and supported bank in vendor settings. These must describe the same receiving account. Existing masked QR images do not supply a full account number automatically.

Checkout creates one pending payment per vendor and snapshots account details, QR path and allocated price. Changes to vendor settings apply only to future payments. Old QR files are retained for pending/history snapshots.

Each upload is stored privately. Local Tesseract reads Thai/English text; the parser requires amount, currency, recipient name/bank/account, reference and transfer time. Masked accounts require matching visible digits (at least four) in the same positions. Minute-precision transfer times are accepted within the payment creation minute. Unreadable or mismatching slips can be replaced without sending orders to the kitchen.

Passing image checks reserves unique image/reference claims and atomically marks only that payment paid and creates only its vendor order/KDS ticket. Retrying the same payment does not create another order. Other payments remain pending. Vendors can retrieve only their own order proof through authenticated endpoints.

This temporary mode cannot prove a transaction exists or detect a carefully edited slip. The stored method is image_ocr and bank_verified remains false. Vendors must reconcile actual account receipts. It uses local OCR without paid verification API calls; server resource costs still apply. The bank_api mode retains the central EasySlip flow and requires its own credentials/recipient configuration.

<?php

namespace App\Console\Commands;

use App\Services\Payments\TransferReceiver;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Schema;

class CheckTransferPayment extends Command
{
    protected $signature = 'payments:check-transfer';

    protected $description = 'Check central bank transfer configuration without displaying credentials or calling the provider';

    public function handle(): int
    {
        if (config('services.slip_verification.mode') === 'image_ocr') {
            $process = new \Symfony\Component\Process\Process([
                config('services.slip_verification.node_binary', 'node'), base_path('ocr/recognize.mjs'), '--check',
            ], base_path('ocr'), null, null, 60);
            $process->run();
            if (! $process->isSuccessful()) {
                $this->error('OCR unavailable. Run npm ci in backend/ocr and check Node.js.');
                return self::FAILURE;
            }
            $missing = 0;
            foreach (\App\Models\Vendor::cursor() as $vendor) {
                try { \App\Services\Payments\VendorTransferReceiver::snapshot($vendor); }
                catch (\Illuminate\Validation\ValidationException) { $missing++; }
            }
            $this->info('Local OCR ready (eng/tha). Bank settlement is NOT verified.');
            $this->line('Vendors missing receiver configuration: '.$missing);
            return self::SUCCESS;
        }
        foreach ([
            'EASYSLIP_API_KEY' => 'services.easyslip.api_key',
            'TRANSFER_ACCOUNT_NAME' => 'services.transfer.account_name',
            'TRANSFER_ACCOUNT_NUMBER' => 'services.transfer.account_number',
            'TRANSFER_BANK_CODE' => 'services.transfer.bank_code',
            'TRANSFER_QR_PATH' => 'services.transfer.qr_path',
        ] as $label => $key) {
            $this->line($label.': '.(filled(config($key)) ? 'configured (value hidden)' : 'MISSING'));
        }
        $schemaReady = Schema::hasTable('payment_slip_claims');
        $this->line('Unique slip claims table: '.($schemaReady ? 'ready' : 'MISSING - run migration'));
        if (! TransferReceiver::configured() || ! $schemaReady) {
            $this->error('Not ready to accept bank transfers. Configure the full account number and three-digit bank code.');

            return self::FAILURE;
        }
        $this->info('Local configuration is ready. This does not verify API credentials, registered recipient, QR contents, or a real bank transaction.');

        return self::SUCCESS;
    }
}

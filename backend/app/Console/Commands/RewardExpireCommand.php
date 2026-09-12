<?php

namespace App\Console\Commands;

use App\Services\RewardService;
use Illuminate\Console\Command;

class RewardExpireCommand extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'reward:expire';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Automatically expire loyalty reward points earned older than the configured expiry period';

    /**
     * Execute the console command.
     */
    public function handle(RewardService $rewardService): int
    {
        $this->info('Starting automated reward points expiration check...');

        $expiredCount = $rewardService->expireOldPoints();

        $this->info("Points expiration completed. Processed {$expiredCount} customer balances.");

        return Command::SUCCESS;
    }
}

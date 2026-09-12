<?php

namespace App\Repositories\Interfaces;

use App\Models\RewardPoint;
use App\Models\RewardRedemption;
use App\Models\RewardTransaction;
use Illuminate\Pagination\LengthAwarePaginator;

interface RewardRepositoryInterface
{
    /**
     * Get or initialize the point balance for a user.
     */
    public function getBalance(int $userId): RewardPoint;

    /**
     * Record earning points.
     */
    public function earnPoints(int $userId, int $points, string $description, ?int $orderId = null): RewardTransaction;

    /**
     * Record redeeming points.
     */
    public function redeemPoints(int $userId, int $points, string $rewardName, string $couponCode): RewardRedemption;

    /**
     * Record expired points.
     */
    public function expirePoints(int $userId, int $points, string $description): RewardTransaction;

    /**
     * Record manual point adjustments.
     */
    public function adjustPoints(int $userId, int $points, string $description, ?int $createdBy = null): RewardTransaction;

    /**
     * Get paginated point transaction history.
     */
    public function getHistory(int $userId, int $perPage = 15): LengthAwarePaginator;

    /**
     * Find redemption by id.
     */
    public function findRedemptionById(int $id): ?RewardRedemption;
}

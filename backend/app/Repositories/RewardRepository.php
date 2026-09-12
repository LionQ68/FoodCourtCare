<?php

namespace App\Repositories;

use App\Models\RewardPoint;
use App\Models\RewardRedemption;
use App\Models\RewardTransaction;
use App\Repositories\Interfaces\RewardRepositoryInterface;
use Exception;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class RewardRepository implements RewardRepositoryInterface
{
    public function getBalance(int $userId): RewardPoint
    {
        return RewardPoint::firstOrCreate(
            ['user_id' => $userId],
            [
                'current_points' => 0,
                'lifetime_points' => 0,
                'expired_points' => 0,
            ]
        );
    }

    public function earnPoints(int $userId, int $points, string $description, ?int $orderId = null): RewardTransaction
    {
        return DB::transaction(function () use ($userId, $points, $description, $orderId) {
            $balance = $this->getBalance($userId);

            // Increment points
            $balance->current_points += $points;
            $balance->lifetime_points += $points;
            $balance->save();

            // Record transaction
            return RewardTransaction::create([
                'user_id' => $userId,
                'order_id' => $orderId,
                'type' => 'earn',
                'points' => $points,
                'balance_after' => $balance->current_points,
                'description' => $description,
            ]);
        });
    }

    public function redeemPoints(int $userId, int $points, string $rewardName, string $couponCode): RewardRedemption
    {
        return DB::transaction(function () use ($userId, $points, $rewardName, $couponCode) {
            $balance = $this->getBalance($userId);

            if ($balance->current_points < $points) {
                throw new Exception('Insufficient reward points balance.');
            }

            // Decrement points
            $balance->current_points -= $points;
            $balance->save();

            // Record points transaction (redeem)
            RewardTransaction::create([
                'user_id' => $userId,
                'type' => 'redeem',
                'points' => -$points,
                'balance_after' => $balance->current_points,
                'description' => "Redeemed: {$rewardName}",
            ]);

            // Create redemption record
            return RewardRedemption::create([
                'user_id' => $userId,
                'reward_name' => $rewardName,
                'points_used' => $points,
                'coupon_code' => $couponCode,
                'status' => 'completed',
            ]);
        });
    }

    public function expirePoints(int $userId, int $points, string $description): RewardTransaction
    {
        return DB::transaction(function () use ($userId, $points, $description) {
            $balance = $this->getBalance($userId);

            // Adjust points (prevent negative)
            $actualPointsToExpire = min($points, $balance->current_points);

            $balance->current_points -= $actualPointsToExpire;
            $balance->expired_points += $actualPointsToExpire;
            $balance->save();

            // Record transaction
            return RewardTransaction::create([
                'user_id' => $userId,
                'type' => 'expire',
                'points' => -$actualPointsToExpire,
                'balance_after' => $balance->current_points,
                'description' => $description,
            ]);
        });
    }

    public function adjustPoints(int $userId, int $points, string $description, ?int $createdBy = null): RewardTransaction
    {
        return DB::transaction(function () use ($userId, $points, $description, $createdBy) {
            $balance = $this->getBalance($userId);

            if ($balance->current_points + $points < 0) {
                throw new Exception('Adjustment would result in negative point balance.');
            }

            // Update points
            $balance->current_points += $points;
            if ($points > 0) {
                $balance->lifetime_points += $points;
            }
            $balance->save();

            // Record transaction
            return RewardTransaction::create([
                'user_id' => $userId,
                'type' => 'adjustment',
                'points' => $points,
                'balance_after' => $balance->current_points,
                'description' => $description,
                'created_by' => $createdBy,
            ]);
        });
    }

    public function getHistory(int $userId, int $perPage = 15): LengthAwarePaginator
    {
        return RewardTransaction::where('user_id', $userId)
            ->with('order')
            ->orderBy('created_at', 'desc')
            ->paginate($perPage);
    }

    public function findRedemptionById(int $id): ?RewardRedemption
    {
        return RewardRedemption::find($id);
    }
}

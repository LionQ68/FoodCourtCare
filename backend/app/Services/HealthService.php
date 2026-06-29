<?php

namespace App\Services;

use App\Models\User;
use App\Repositories\Contracts\HealthProfileRepositoryInterface;

class HealthService extends BaseService
{
    private HealthProfileRepositoryInterface $healthRepository;

    public function __construct(HealthProfileRepositoryInterface $healthRepository)
    {
        $this->healthRepository = $healthRepository;
    }

    public function getProfile(User $user)
    {
        return $user->healthProfile;
    }

    public function updateOrCreateProfile(User $user, array $data)
    {
        $bmi = $data['weight'] / (($data['height'] / 100) ** 2);
        
        return $user->healthProfile()->updateOrCreate(
            ['user_id' => $user->id],
            array_merge($data, ['bmi' => round($bmi, 2)])
        );
    }

    public function addDisease(User $user, int $diseaseId)
    {
        $user->diseases()->syncWithoutDetaching([$diseaseId]);
    }

    public function removeDisease(User $user, int $diseaseId)
    {
        $user->diseases()->detach($diseaseId);
    }

    public function addAllergy(User $user, int $allergenId)
    {
        $user->allergens()->syncWithoutDetaching([$allergenId]);
    }

    public function removeAllergy(User $user, int $allergenId)
    {
        $user->allergens()->detach($allergenId);
    }
}

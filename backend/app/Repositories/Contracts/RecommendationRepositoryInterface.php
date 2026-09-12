<?php

namespace App\Repositories\Contracts;

use App\Models\User;

interface RecommendationRepositoryInterface extends BaseRepositoryInterface
{
    public function getHealthRecommendations(User $user);

    public function getBMIRecommendations(User $user);

    public function getDiseaseRecommendations(User $user);
}

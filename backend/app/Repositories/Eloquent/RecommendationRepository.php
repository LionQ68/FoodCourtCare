<?php

namespace App\Repositories\Eloquent;

use App\Models\Recommendation;

class RecommendationRepository extends BaseRepository
{
    public function __construct(Recommendation $model)
    {
        parent::__construct($model);
    }
}

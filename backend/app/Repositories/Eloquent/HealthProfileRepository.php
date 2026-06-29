<?php

namespace App\Repositories\Eloquent;

use App\Models\HealthProfile;
use App\Repositories\Contracts\HealthProfileRepositoryInterface;

class HealthProfileRepository extends BaseRepository implements HealthProfileRepositoryInterface
{
    public function __construct(HealthProfile $model)
    {
        parent::__construct($model);
    }
}

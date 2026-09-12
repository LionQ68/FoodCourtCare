<?php

namespace App\Repositories\Eloquent;

use App\Models\MeasurementUnit;
use App\Repositories\Contracts\MeasurementUnitRepositoryInterface;

class MeasurementUnitRepository extends BaseRepository implements MeasurementUnitRepositoryInterface
{
    public function __construct(MeasurementUnit $model)
    {
        parent::__construct($model);
    }
}

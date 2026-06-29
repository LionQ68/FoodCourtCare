<?php

namespace App\Repositories\Eloquent;

use App\Models\Queue;

class QueueRepository extends BaseRepository
{
    public function __construct(Queue $model)
    {
        parent::__construct($model);
    }
}

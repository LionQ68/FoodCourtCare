<?php

namespace App\Repositories\Contracts;

interface PromotionRepositoryInterface extends BaseRepositoryInterface
{
    public function getActivePromotions();
}

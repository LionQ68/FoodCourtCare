<?php

namespace App\Services;

use App\Repositories\Contracts\PromotionRepositoryInterface;

class PromotionService
{
    protected PromotionRepositoryInterface $promotionRepository;

    public function __construct(PromotionRepositoryInterface $promotionRepository)
    {
        $this->promotionRepository = $promotionRepository;
    }

    /**
     * Fetch active promotions for general use.
     */
    public function getActivePromotions()
    {
        return $this->promotionRepository->getActivePromotions();
    }
}

<?php

namespace App\Repositories\Contracts;

use Illuminate\Contracts\Pagination\LengthAwarePaginator;

interface AdminReportRepositoryInterface
{
    public function orders(int $perPage = 15): LengthAwarePaginator;

    public function payments(int $perPage = 15): LengthAwarePaginator;

    public function reviews(int $perPage = 15): LengthAwarePaginator;

    public function statistics(): array;
}

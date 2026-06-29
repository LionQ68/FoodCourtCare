<?php

namespace App\Repositories\Contracts;

use App\Models\User;
use App\Models\Vendor;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

interface VendorReportRepositoryInterface
{
    public function vendorForUser(User $user): Vendor;

    public function dashboard(Vendor $vendor): array;

    public function activeQueues(Vendor $vendor, int $perPage = 15): LengthAwarePaginator;

    public function reviewSummary(Vendor $vendor): array;
}

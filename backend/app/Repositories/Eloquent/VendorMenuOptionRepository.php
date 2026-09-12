<?php

namespace App\Repositories\Eloquent;

use App\Models\VendorMenuOption;
use App\Models\VendorMenuOptionGroup;
use App\Repositories\Contracts\VendorMenuOptionRepositoryInterface;

class VendorMenuOptionRepository extends BaseRepository implements VendorMenuOptionRepositoryInterface
{
    public function __construct(VendorMenuOptionGroup $model)
    {
        parent::__construct($model);
    }

    public function getGroupsForMenu(int $vendorMenuId)
    {
        return $this->model->newQuery()
            ->where('vendor_menu_id', $vendorMenuId)
            ->orderBy('sort_order')
            ->with(['options'])
            ->get();
    }

    public function getGroupWithOptions(int $groupId)
    {
        return $this->model->newQuery()
            ->with(['options'])
            ->findOrFail($groupId);
    }

    public function getOption(int $optionId)
    {
        return VendorMenuOption::query()->findOrFail($optionId);
    }
}

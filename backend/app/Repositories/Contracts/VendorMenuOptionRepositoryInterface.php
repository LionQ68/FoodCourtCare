<?php

namespace App\Repositories\Contracts;

interface VendorMenuOptionRepositoryInterface extends BaseRepositoryInterface
{
    public function getGroupsForMenu(int $vendorMenuId);

    public function getGroupWithOptions(int $groupId);

    public function getOption(int $optionId);
}

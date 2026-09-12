<?php

namespace App\Services;

use App\Repositories\Contracts\VendorMenuOptionRepositoryInterface;

class VendorMenuOptionService extends BaseService
{
    private VendorMenuOptionRepositoryInterface $optionRepository;

    public function __construct(VendorMenuOptionRepositoryInterface $optionRepository)
    {
        $this->optionRepository = $optionRepository;
    }

    /**
     * Get option groups with selections for a menu.
     */
    public function getOptionsForMenu(int $vendorMenuId)
    {
        return $this->optionRepository->getGroupsForMenu($vendorMenuId);
    }

    /**
     * Validate user option selections for a menu item.
     *
     * Selections is a map of [group_id => [option_id, option_id]]
     */
    public function validateSelections(int $vendorMenuId, array $selections): array
    {
        $groups = $this->optionRepository->getGroupsForMenu($vendorMenuId);
        $totalAdjustment = 0.0;
        $validatedOptions = [];

        foreach ($groups as $group) {
            $groupId = $group->id;
            $selectedIdsForGroup = (array) ($selections[$groupId] ?? []);
            $count = count($selectedIdsForGroup);

            // Validate minimum constraint
            if ($count < $group->minimum) {
                throw new \InvalidArgumentException("ตัวเลือกกลุ่ม '{$group->name}' ต้องเลือกอย่างน้อย {$group->minimum} รายการ");
            }

            // Validate maximum constraint
            if ($count > $group->maximum) {
                throw new \InvalidArgumentException("ตัวเลือกกลุ่ม '{$group->name}' สามารถเลือกได้ไม่เกิน {$group->maximum} รายการ");
            }

            // Validate single selection limit
            if ($group->selection_type === 'single' && $count > 1) {
                throw new \InvalidArgumentException("ตัวเลือกกลุ่ม '{$group->name}' สามารถเลือกได้เพียง 1 รายการเท่านั้น");
            }

            // Validate options belong to the group
            foreach ($selectedIdsForGroup as $optionId) {
                $option = $group->options->firstWhere('id', (int) $optionId);
                if (! $option) {
                    throw new \InvalidArgumentException("ตัวเลือก ID {$optionId} ไม่ถูกต้องสำหรับกลุ่ม '{$group->name}'");
                }
                $totalAdjustment += (float) $option->price_adjustment;
                $validatedOptions[] = $option;
            }
        }

        return [
            'valid' => true,
            'price_adjustment' => $totalAdjustment,
            'options' => $validatedOptions,
        ];
    }
}

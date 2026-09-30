<?php

namespace App\Console\Commands;

use App\Models\VendorMenu;
use App\Services\MenuNutritionSnapshotRefreshService;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class RefreshMenuNutritionSnapshots extends Command
{
    protected $signature = 'menus:nutrition-refresh
        {--apply : Create new nutrition snapshots from the current recipes}
        {--yes : Confirm the database update}';

    protected $description = 'Refresh menu nutrition snapshots from current recipes and flexible ingredient nutrient data.';

    public function handle(MenuNutritionSnapshotRefreshService $snapshotRefresh): int
    {
        $targets = VendorMenu::query()
            ->whereHas('food.activeRecipe')
            ->distinct()
            ->count('food_id');

        $this->info("{$targets} menu recipes are eligible for nutrition refresh.");

        if (! $this->option('apply')) {
            $this->warn('No database values were changed. Re-run with --apply --yes to create current snapshots.');

            return self::SUCCESS;
        }

        if (! $this->option('yes')) {
            $this->error('Refresh cancelled. The --yes flag is required.');

            return self::FAILURE;
        }

        $refreshed = DB::transaction(fn () => $snapshotRefresh->refreshAll());

        $this->table(
            ['Food ID', 'Energy', 'Protein', 'Carbohydrate', 'Fat', 'Sugar', 'Sodium', 'Warnings'],
            collect($refreshed)->map(function (array $row) {
                $nutrition = $row['calculation']['nutrition'];

                return [
                    $row['food_id'],
                    $nutrition['calories'],
                    $nutrition['protein'],
                    $nutrition['carbs'],
                    $nutrition['fat'],
                    $nutrition['sugar'],
                    $nutrition['sodium'],
                    count($row['calculation']['warnings'] ?? []),
                ];
            })->all()
        );
        $this->info(count($refreshed).' menu nutrition snapshots were refreshed. Previous versions were retained.');

        return self::SUCCESS;
    }
}

<?php

namespace Database\Seeders;

use App\Models\HealthProfile;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use App\Models\VendorMenu;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use RuntimeException;

class EatingHistorySeeder extends Seeder
{
    private const EMAIL = 'eating@gmail.com';

    private const ORDER_PREFIX = 'EAT7-';

    public function run(): void
    {
        $memberRole = Role::query()->where('slug', 'member')->firstOrFail();
        $menus = VendorMenu::query()
            ->where('is_available', true)
            ->where('status', 'active')
            ->orderBy('id')
            ->limit(3)
            ->get();

        if ($menus->isEmpty()) {
            throw new RuntimeException(
                'EatingHistorySeeder requires at least one active and available vendor menu.'
            );
        }

        DB::transaction(function () use ($memberRole, $menus): void {
            $user = User::query()->updateOrCreate(
                ['email' => self::EMAIL],
                [
                    'role_id' => $memberRole->id,
                    'name' => 'Eating History Tester',
                    'phone' => '0897000007',
                    'is_active' => true,
                    'password' => Hash::make('password'),
                ]
            );
            $user->forceFill(['email_verified_at' => now()])->save();

            HealthProfile::query()->updateOrCreate(
                ['user_id' => $user->id],
                [
                    'age' => 29,
                    'weight' => 54,
                    'height' => 160,
                    'bmi' => 21.09,
                    'gender' => 'female',
                    'activity_level' => 'moderately_active',
                    'notes' => json_encode(
                        ['health_goal' => 'เพื่อสุขภาพที่ดี'],
                        JSON_UNESCAPED_UNICODE
                    ),
                ]
            );

            // Re-running this fixture refreshes only the generated seven-day
            // history. Any orders manually created with this account remain.
            Order::query()
                ->where('user_id', $user->id)
                ->where('order_number', 'like', self::ORDER_PREFIX.'%')
                ->delete();

            $mealDefinitions = [
                [
                    'slot' => 'B',
                    'hour' => 8,
                    'nutrition' => [
                        'calories' => 380,
                        'protein' => 18,
                        'carbs' => 52,
                        'fat' => 11,
                        'sugar' => 8,
                        'sodium' => 480,
                    ],
                ],
                [
                    'slot' => 'L',
                    'hour' => 12,
                    'nutrition' => [
                        'calories' => 620,
                        'protein' => 32,
                        'carbs' => 78,
                        'fat' => 22,
                        'sugar' => 7,
                        'sodium' => 850,
                    ],
                ],
                [
                    'slot' => 'D',
                    'hour' => 18,
                    'nutrition' => [
                        'calories' => 540,
                        'protein' => 29,
                        'carbs' => 60,
                        'fat' => 18,
                        'sugar' => 9,
                        'sodium' => 720,
                    ],
                ],
            ];
            $dailyFactors = [0.85, 0.95, 1.00, 1.10, 0.90, 1.05, 1.15];
            $today = Carbon::today('Asia/Bangkok');

            foreach ($dailyFactors as $index => $factor) {
                $daysAgo = count($dailyFactors) - 1 - $index;
                $date = $today->copy()->subDays($daysAgo);

                foreach ($mealDefinitions as $mealIndex => $definition) {
                    $menu = $menus[$mealIndex % $menus->count()];
                    $completedAt = $date
                        ->copy()
                        ->setTime($definition['hour'], 30)
                        ->utc();
                    $price = (float) $menu->price;
                    $nutrition = collect($definition['nutrition'])
                        ->map(fn (int|float $value, string $key) => in_array($key, ['calories', 'sodium'], true)
                            ? (int) round($value * $factor)
                            : round($value * $factor, 1))
                        ->all();

                    $order = Order::query()->create([
                        'user_id' => $user->id,
                        'vendor_id' => $menu->vendor_id,
                        'order_number' => sprintf(
                            '%s%s-%s',
                            self::ORDER_PREFIX,
                            $date->format('Ymd'),
                            $definition['slot']
                        ),
                        'status' => 'completed',
                        'subtotal' => $price,
                        'tax' => 0,
                        'total' => $price,
                        'notes' => '[seed:eating-history-7-days]',
                        'ordered_at' => $completedAt->copy()->subMinutes(15),
                        'completed_at' => $completedAt,
                    ]);

                    $order->items()->create([
                        'vendor_menu_id' => $menu->id,
                        'quantity' => 1,
                        'unit_price' => $price,
                        'total_price' => $price,
                        'notes' => 'ข้อมูลทดสอบประวัติโภชนาการ',
                        'nutrition_snapshot' => $nutrition,
                    ]);
                }
            }

            $user->diseases()->sync([]);
            $user->allergens()->sync([]);
        });

        $this->command?->info(
            'Created eating@gmail.com with 21 completed meals across 7 analyzable days.'
        );
    }
}

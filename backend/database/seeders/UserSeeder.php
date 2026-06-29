<?php

namespace Database\Seeders;

use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        $adminRole = Role::query()->where('slug', 'admin')->firstOrFail();
        $vendorRole = Role::query()->where('slug', 'vendor')->firstOrFail();
        $memberRole = Role::query()->where('slug', 'member')->firstOrFail();

        User::query()->updateOrCreate(
            ['email' => 'admin@foodcourtcare.test'],
            [
                'role_id' => $adminRole->id,
                'name' => 'FoodCourtCare Admin',
                'phone' => '0800000001',
                'is_active' => true,
                'email_verified_at' => now(),
                'password' => Hash::make('password'),
            ]
        );

        for ($i = 1; $i <= 10; $i++) {
            User::query()->updateOrCreate(
                ['email' => sprintf('vendor%02d@foodcourtcare.test', $i)],
                [
                    'role_id' => $vendorRole->id,
                    'name' => fake()->randomElement(['คุณสมชาย', 'คุณมาลี', 'คุณนิรันดร์', 'คุณอรทัย', 'คุณกิตติ']) . ' เจ้าของร้าน ' . $i,
                    'phone' => '081' . str_pad((string) $i, 7, '0', STR_PAD_LEFT),
                    'is_active' => true,
                    'email_verified_at' => now(),
                    'password' => Hash::make('password'),
                ]
            );
        }

        for ($i = 1; $i <= 50; $i++) {
            User::query()->updateOrCreate(
                ['email' => sprintf('member%02d@foodcourtcare.test', $i)],
                [
                    'role_id' => $memberRole->id,
                    'name' => fake()->name(),
                    'phone' => '089' . str_pad((string) $i, 7, '0', STR_PAD_LEFT),
                    'is_active' => true,
                    'email_verified_at' => now(),
                    'password' => Hash::make('password'),
                ]
            );
        }
    }
}

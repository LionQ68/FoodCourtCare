<?php

namespace Database\Seeders;

use App\Models\Food;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class DatabaseMediaSeeder extends Seeder
{
    private const MENU_IMAGES = [
        'fried_chicken.jpg',
        'iced_tea.jpg',
        'kapow_moo_krob.jpg',
        'khao_man_gai.jpg',
        'larb_moo.jpg',
        'pad_thai.jpg',
        'som_tam_thai.jpg',
        'tom_yum_goong.jpg',
    ];

    private const CATEGORY_DEFAULTS = [
        'healthy-food' => 'som_tam_thai.jpg',
        'made-to-order' => 'kapow_moo_krob.jpg',
        'curry-on-rice' => 'khao_man_gai.jpg',
        'noodles' => 'pad_thai.jpg',
        'snacks' => 'fried_chicken.jpg',
        'drinks-desserts' => 'iced_tea.jpg',
    ];

    public function run(): void
    {
        $this->copyApplicationMedia();

        DB::transaction(function (): void {
            Food::query()->with('category:id,slug')->each(function (Food $food): void {
                $filename = $this->legacyFilename($food->default_image)
                    ?? self::CATEGORY_DEFAULTS[$food->category?->slug ?? '']
                    ?? 'pad_thai.jpg';

                if ($food->default_image === null || $this->isLegacyAsset($food->default_image)) {
                    $food->forceFill(['default_image' => "media/menus/{$filename}"])->save();
                }
            });

            VendorMenu::query()->with('food:id,default_image')->each(function (VendorMenu $menu): void {
                if ($menu->image === null || $this->isLegacyAsset($menu->image)) {
                    $filename = $this->legacyFilename($menu->image);
                    $menu->forceFill([
                        'image' => $filename !== null
                            ? "media/menus/{$filename}"
                            : $menu->food?->default_image,
                    ])->save();
                }
            });

            Vendor::query()->each(function (Vendor $vendor): void {
                if ($this->isLegacyAsset($vendor->logo)) {
                    $vendor->forceFill([
                        'logo' => 'media/vendors/'.$this->legacyFilename($vendor->logo),
                    ])->save();
                }
            });

            User::query()
                ->whereNull('avatar')
                ->orWhere('avatar', '')
                ->orWhere('avatar', 'like', 'assets/images/%')
                ->each(function (User $user): void {
                    $filename = $this->legacyFilename($user->avatar) ?? 'default-user.jpg';
                    $sourceFilename = $filename === 'default-user.jpg' ? 'user_avatar.jpg' : $filename;
                    $this->copy($sourceFilename, "media/avatars/{$filename}");
                    $user->forceFill(['avatar' => "media/avatars/{$filename}"])->save();
                });
        });

        $this->command?->info('Database-backed menu, vendor, and profile media synchronized.');
    }

    private function copyApplicationMedia(): void
    {
        foreach (self::MENU_IMAGES as $filename) {
            $this->copy($filename, "media/menus/{$filename}");
            $this->copy($filename, "media/vendors/{$filename}");
        }

        $this->copy('user_avatar.jpg', 'media/avatars/default-user.jpg');
    }

    private function copy(string $sourceFilename, string $destination): void
    {
        $source = base_path('../foodcourt_care/assets/images/'.$sourceFilename);
        if (! is_file($source)) {
            throw new RuntimeException("Required application image not found: {$source}");
        }

        Storage::disk('public')->put($destination, file_get_contents($source));
    }

    private function isLegacyAsset(?string $path): bool
    {
        if ($path === null) {
            return false;
        }

        return str_starts_with(str_replace('\\', '/', trim($path)), 'assets/images/');
    }

    private function legacyFilename(?string $path): ?string
    {
        return $this->isLegacyAsset($path) ? basename(str_replace('\\', '/', trim($path))) : null;
    }
}

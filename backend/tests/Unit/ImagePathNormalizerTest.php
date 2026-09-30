<?php

namespace Tests\Unit;

use App\Support\ImagePathNormalizer;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class ImagePathNormalizerTest extends TestCase
{
    #[DataProvider('pathProvider')]
    public function test_paths_are_normalized_once(?string $input, ?string $expected): void
    {
        $normalized = ImagePathNormalizer::normalize($input, 'http://localhost');

        $this->assertSame($expected, $normalized);
        $this->assertSame(
            $expected,
            ImagePathNormalizer::normalize($normalized, 'http://localhost')
        );
    }

    public static function pathProvider(): array
    {
        return [
            'valid asset' => ['assets/images/menu.jpg', 'assets/images/menu.jpg'],
            'duplicated asset prefix' => ['assets/assets/images/menu.jpg', 'assets/images/menu.jpg'],
            'web runtime duplicated asset prefix' => [
                'assets/assets/images/assets/images/menu.jpg',
                'assets/images/menu.jpg',
            ],
            'remote http' => ['http://localhost/storage/menus/menu.jpg', 'http://localhost/api/media/menus/menu.jpg'],
            'remote https' => ['https://example.com/storage/menus/menu.jpg', 'https://example.com/storage/menus/menu.jpg'],
            'storage path' => ['storage/menus/menu.jpg', 'http://localhost/api/media/menus/menu.jpg'],
            'public app path' => ['public/payment-qr/default.jpg', 'http://localhost/payment-qr/default.jpg'],
            'default payment qr API' => [
                'public/payment-qr/default_vendor_payment_qr.jpg',
                'http://localhost/api/payment-qr/default',
            ],
            'uploaded relative menu path' => ['menus/menu.jpg', 'http://localhost/api/media/menus/menu.jpg'],
            'uploaded relative ingredient path' => ['ingredients/item.jpg', 'http://localhost/api/media/ingredients/item.jpg'],
            'uploaded relative avatar path' => ['avatars/person.jpg', 'http://localhost/api/media/avatars/person.jpg'],
            'uploaded relative vendor path' => ['vendors/logo.png', 'http://localhost/api/media/vendors/logo.png'],
            'database media path' => ['media/menus/menu.jpg', 'http://localhost/api/media/media/menus/menu.jpg'],
            'legacy bare asset' => ['menu.jpg', 'assets/images/menu.jpg'],
            'empty' => ['', null],
            'whitespace' => ['   ', null],
            'null' => [null, null],
        ];
    }
}

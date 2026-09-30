<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class PublicMediaTest extends TestCase
{
    public function test_public_image_is_served_through_cors_enabled_api_route(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put(
            'vendors/logo.png',
            base64_decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
                true,
            ),
        );

        $this->withHeader('Origin', 'http://localhost:64161')
            ->get('/api/media/vendors/logo.png')
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', '*')
            ->assertHeader('X-Content-Type-Options', 'nosniff');
    }

    public function test_public_media_route_rejects_missing_and_non_image_files(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('vendors/private.txt', 'secret');

        $this->get('/api/media/vendors/missing.png')->assertNotFound();
        $this->get('/api/media/vendors/private.txt')->assertNotFound();
    }
}

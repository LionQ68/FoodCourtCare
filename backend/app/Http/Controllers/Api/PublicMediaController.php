<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class PublicMediaController extends Controller
{
    public function show(string $path): BinaryFileResponse
    {
        $normalized = trim(str_replace('\\', '/', $path), '/');

        abort_if(
            $normalized === ''
            || str_contains($normalized, '..')
            || str_contains($normalized, "\0")
            || preg_match('/\.(?:jpe?g|png|webp|gif)$/i', $normalized) !== 1,
            404
        );

        $disk = Storage::disk('public');
        abort_unless($disk->exists($normalized), 404);

        return response()->file($disk->path($normalized), [
            'Cache-Control' => 'public, max-age=86400',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}

<?php

namespace App\Support;

final class ImagePathNormalizer
{
    public static function normalize(?string $path, string $applicationUrl): ?string
    {
        if ($path === null) {
            return null;
        }

        $normalized = trim(str_replace('\\', '/', $path));
        if ($normalized === '') {
            return null;
        }

        $applicationUrl = rtrim($applicationUrl, '/');

        if (preg_match('#^https?://#i', $normalized) === 1) {
            $legacyStoragePrefix = $applicationUrl.'/storage/';
            if (str_starts_with($normalized, $legacyStoragePrefix)) {
                return $applicationUrl.'/api/media/'.ltrim(substr($normalized, strlen($legacyStoragePrefix)), '/');
            }

            return $normalized;
        }

        $normalized = ltrim($normalized, '/');

        if (str_starts_with($normalized, 'storage/')) {
            return $applicationUrl.'/api/media/'.ltrim(substr($normalized, 8), '/');
        }

        if (str_starts_with($normalized, 'public/')) {
            if ($normalized === 'public/payment-qr/default_vendor_payment_qr.jpg') {
                return $applicationUrl.'/api/payment-qr/default';
            }

            return $applicationUrl.'/'.ltrim(substr($normalized, 7), '/');
        }

        if (self::isPublicStoragePath($normalized)) {
            return $applicationUrl.'/api/media/'.$normalized;
        }

        $segments = array_values(array_filter(explode('/', $normalized), static fn (string $segment): bool => $segment !== ''));
        if ($segments !== [] && strtolower($segments[0]) === 'assets') {
            $prefixLength = 0;
            $hasImagesSegment = false;
            foreach ($segments as $segment) {
                $lower = strtolower($segment);
                if ($lower !== 'assets' && $lower !== 'images') {
                    break;
                }
                $hasImagesSegment = $hasImagesSegment || $lower === 'images';
                $prefixLength++;
            }

            if ($hasImagesSegment && $prefixLength < count($segments)) {
                return 'assets/images/'.implode('/', array_slice($segments, $prefixLength));
            }

            return implode('/', $segments);
        }

        if ($segments !== [] && strtolower($segments[0]) === 'images' && count($segments) > 1) {
            return 'assets/images/'.implode('/', array_slice($segments, 1));
        }

        if (count($segments) === 1) {
            return 'assets/images/'.$segments[0];
        }

        return $normalized;
    }

    private static function isPublicStoragePath(string $path): bool
    {
        foreach (['menus/', 'ingredients/', 'avatars/', 'vendors/', 'media/'] as $prefix) {
            if (str_starts_with($path, $prefix)) {
                return true;
            }
        }

        return false;
    }
}

<?php

namespace App\Services;

use Generator;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class UsdaFoodDataCentralClient
{
    private ?array $catalog = null;

    public function catalog(bool $refresh = false): array
    {
        // Refresh means rebuild once for this process. Rebuilding the 64 MB
        // FNDDS catalog for every ingredient is both slow and memory intensive.
        if ($this->catalog !== null) {
            return $this->catalog;
        }

        $datasets = $this->resolvedDatasets();
        $signature = sha1(json_encode(['compact-v2', array_map(fn (array $dataset) => [
            $dataset['name'],
            $dataset['release'],
            $dataset['path'],
            filesize($dataset['path']),
            filemtime($dataset['path']),
        ], $datasets)], JSON_THROW_ON_ERROR));
        $cachePath = config('usda.catalog_cache_path');

        if (! $refresh && is_string($cachePath) && Storage::disk('local')->exists($cachePath)) {
            $cached = json_decode(Storage::disk('local')->get($cachePath), true, 512, JSON_THROW_ON_ERROR);
            if (($cached['signature'] ?? null) === $signature && is_array($cached['foods'] ?? null)) {
                return $this->catalog = $cached['foods'];
            }
        }

        $foods = [];
        foreach ($datasets as $dataset) {
            foreach ($this->streamObjects($dataset['path']) as $food) {
                if (! isset($food['fdcId'], $food['description'])) {
                    continue;
                }

                $fdcId = (string) $food['fdcId'];
                $foods[$fdcId] = [
                    'fdc_id' => $fdcId,
                    'name' => trim((string) $food['description']),
                    'data_type' => (string) ($food['dataType'] ?? $dataset['name']),
                    'release' => $dataset['release'],
                    'publication_date' => $food['publicationDate'] ?? null,
                    'source_url' => $this->foodUrl($fdcId),
                    'nutrients' => collect($this->selectedNutrients($food))
                        ->map(fn (array $nutrient) => $nutrient['value'])
                        ->all(),
                ];
            }
        }

        $foods = array_values($foods);
        if (is_string($cachePath)) {
            Storage::disk('local')->put($cachePath, json_encode([
                'signature' => $signature,
                'generated_at' => now()->toIso8601String(),
                'foods' => $foods,
            ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
        }

        return $this->catalog = $foods;
    }

    public function selectedNutrients(array $food): array
    {
        $byId = collect($food['foodNutrients'] ?? [])
            ->filter(fn ($row) => is_array($row) && isset($row['nutrient']['id']))
            ->keyBy(fn ($row) => (int) $row['nutrient']['id']);
        $selected = [];

        foreach (config('thaifcd.nutrients', []) as $definition) {
            $source = null;
            foreach (config("usda.nutrient_ids.{$definition['code']}", []) as $id) {
                if ($byId->has((int) $id)) {
                    $source = $byId->get((int) $id);
                    break;
                }
            }

            $amount = $source['amount'] ?? null;
            $selected[$definition['code']] = [
                'code' => $definition['code'],
                'name' => $definition['name'],
                'name_th' => $definition['name_th'],
                'unit' => $definition['unit'],
                'value' => is_numeric($amount) ? (float) $amount : null,
                'source_tag' => isset($source['nutrient']['id']) ? (string) $source['nutrient']['id'] : null,
                'source_name' => $source['nutrient']['name'] ?? null,
                'source_unit' => $source['nutrient']['unitName'] ?? null,
                'derivation' => $source['foodNutrientDerivation']['description'] ?? null,
                'status' => is_numeric($amount) ? 'available' : 'not_analysed',
            ];
        }

        return $selected;
    }

    /**
     * Expand the compact catalog payload only for the selected USDA record.
     */
    public function expandNutrients(array $values): array
    {
        return collect(config('thaifcd.nutrients', []))->mapWithKeys(function (array $definition) use ($values) {
            $value = $values[$definition['code']] ?? null;
            $sourceId = config("usda.nutrient_ids.{$definition['code']}.0");

            return [$definition['code'] => [
                'code' => $definition['code'],
                'name' => $definition['name'],
                'name_th' => $definition['name_th'],
                'unit' => $definition['unit'],
                'value' => is_numeric($value) ? (float) $value : null,
                'source_tag' => $sourceId === null ? null : (string) $sourceId,
                'source_name' => null,
                'source_unit' => $definition['unit'],
                'derivation' => null,
                'status' => is_numeric($value) ? 'available' : 'not_analysed',
            ]];
        })->all();
    }

    public function foodUrl(string $fdcId): string
    {
        return "https://fdc.nal.usda.gov/food-details/{$fdcId}/nutrients";
    }

    private function resolvedDatasets(): array
    {
        return collect(config('usda.datasets', []))->map(function (array $dataset) {
            $path = (string) ($dataset['json_path'] ?? '');
            if (! preg_match('/^(?:[A-Za-z]:[\\\\\/]|\/)/', $path)) {
                $path = storage_path('app/private/'.ltrim(str_replace('\\', '/', $path), '/'));
            }
            if (! is_file($path)) {
                throw new RuntimeException("USDA dataset is missing: {$path}. Download the official archive listed in config/usda.php first.");
            }

            return [...$dataset, 'path' => $path];
        })->all();
    }

    /**
     * Stream top-level array objects without loading the 54 MB SR Legacy JSON
     * tree into memory. The official downloads contain one named root array.
     */
    private function streamObjects(string $path): Generator
    {
        $handle = fopen($path, 'rb');
        if ($handle === false) {
            throw new RuntimeException("Unable to open USDA dataset: {$path}");
        }

        $arrayStarted = false;
        $depth = 0;
        $inString = false;
        $escaped = false;
        $object = '';

        try {
            while (! feof($handle)) {
                $chunk = fread($handle, 1024 * 1024);
                if ($chunk === false) {
                    throw new RuntimeException("Unable to read USDA dataset: {$path}");
                }

                $length = strlen($chunk);
                for ($index = 0; $index < $length; $index++) {
                    $character = $chunk[$index];
                    if (! $arrayStarted) {
                        if ($character === '[') {
                            $arrayStarted = true;
                        }

                        continue;
                    }

                    if ($depth === 0) {
                        if ($character !== '{') {
                            continue;
                        }
                        $depth = 1;
                        $object = '{';
                        $inString = false;
                        $escaped = false;

                        continue;
                    }

                    $object .= $character;
                    if ($inString) {
                        if ($escaped) {
                            $escaped = false;
                        } elseif ($character === '\\') {
                            $escaped = true;
                        } elseif ($character === '"') {
                            $inString = false;
                        }

                        continue;
                    }

                    if ($character === '"') {
                        $inString = true;
                    } elseif ($character === '{') {
                        $depth++;
                    } elseif ($character === '}') {
                        $depth--;
                        if ($depth === 0) {
                            yield json_decode($object, true, 512, JSON_THROW_ON_ERROR);
                            $object = '';
                        }
                    }
                }
            }
        } finally {
            fclose($handle);
        }
    }
}

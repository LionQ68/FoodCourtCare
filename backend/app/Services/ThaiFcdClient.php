<?php

namespace App\Services;

use DOMDocument;
use DOMElement;
use DOMXPath;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class ThaiFcdClient
{
    private const CACHE_DIRECTORY = 'thaifcd/cache';

    public function search(string $term, bool $refresh = false): array
    {
        $term = trim($term);
        if ($term === '') {
            return [];
        }

        $cachePath = self::CACHE_DIRECTORY.'/search/'.sha1(mb_strtolower($term)).'.json';
        if (! $refresh && Storage::disk('local')->exists($cachePath)) {
            return json_decode(Storage::disk('local')->get($cachePath), true, 512, JSON_THROW_ON_ERROR);
        }

        $response = $this->request()->get($this->baseUrl().'/appassistant/get_json_food_name/', [
            'dbcode' => config('thaifcd.database_code', 'STD'),
            'term' => $term,
        ]);

        $body = preg_replace('/^\xEF\xBB\xBF/', '', $response->body()) ?? $response->body();
        $results = json_decode($body, true);
        if (! is_array($results)) {
            throw new RuntimeException("ThaiFCD returned invalid search data for '{$term}'.");
        }

        $results = collect($results)
            ->filter(fn ($row) => is_array($row) && isset($row['id'], $row['name']))
            ->map(fn ($row) => [
                'food_id' => (string) $row['id'],
                'name' => trim((string) $row['name']),
                'dbcode' => (string) ($row['dbcode'] ?? config('thaifcd.database_code', 'STD')),
            ])
            ->values()
            ->all();

        Storage::disk('local')->put($cachePath, json_encode($results, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));

        return $results;
    }

    public function catalog(bool $refresh = false): array
    {
        $cachePath = self::CACHE_DIRECTORY.'/catalog.json';
        if (! $refresh && Storage::disk('local')->exists($cachePath)) {
            return json_decode(Storage::disk('local')->get($cachePath), true, 512, JSON_THROW_ON_ERROR);
        }

        $response = $this->request()->get($this->baseUrl().'/appassistant/get_json_food_name/', [
            'dbcode' => config('thaifcd.database_code', 'STD'),
            'term' => '',
        ]);
        $body = preg_replace('/^\xEF\xBB\xBF/', '', $response->body()) ?? $response->body();
        $rows = json_decode($body, true);
        if (! is_array($rows)) {
            throw new RuntimeException('ThaiFCD returned invalid catalog data.');
        }

        $catalog = collect($rows)
            ->filter(fn ($row) => is_array($row) && isset($row['id'], $row['name']))
            ->map(fn ($row) => [
                'food_id' => (string) $row['id'],
                'name' => trim((string) $row['name']),
                'dbcode' => (string) ($row['dbcode'] ?? config('thaifcd.database_code', 'STD')),
            ])
            ->filter(fn ($row) => $row['name'] !== '' && $row['name'] !== '-')
            ->values()
            ->all();
        Storage::disk('local')->put($cachePath, json_encode($catalog, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));

        return $catalog;
    }

    public function food(string $foodId, bool $refresh = false): array
    {
        $cachePath = self::CACHE_DIRECTORY.'/foods/'.$foodId.'.html';
        if (! $refresh && Storage::disk('local')->exists($cachePath)) {
            $html = Storage::disk('local')->get($cachePath);
        } else {
            $response = $this->request()->get($this->foodUrl($foodId));
            $html = $response->body();
            Storage::disk('local')->put($cachePath, $html);
        }

        return $this->parseFoodHtml($html, $foodId);
    }

    public function parseFoodHtml(string $html, string $foodId = ''): array
    {
        $previous = libxml_use_internal_errors(true);
        $document = new DOMDocument;
        $loaded = $document->loadHTML('<?xml encoding="UTF-8">'.$html, LIBXML_NOERROR | LIBXML_NOWARNING);
        libxml_clear_errors();
        libxml_use_internal_errors($previous);

        if (! $loaded) {
            throw new RuntimeException("Unable to parse ThaiFCD food {$foodId}.");
        }

        $xpath = new DOMXPath($document);
        $metadata = [];
        foreach ($xpath->query('//table[1]//tr') ?: [] as $row) {
            if (! $row instanceof DOMElement) {
                continue;
            }
            $cells = $xpath->query('./td', $row);
            if (! $cells || $cells->length < 2) {
                continue;
            }
            $label = rtrim($this->cleanText($cells->item(0)?->textContent ?? ''), ':');
            $value = $this->cleanText($cells->item(1)?->textContent ?? '');
            $metadata[mb_strtolower($label)] = $value;
        }

        $nutrients = [];
        foreach ($xpath->query('//table[2]//tbody/tr') ?: [] as $row) {
            if (! $row instanceof DOMElement) {
                continue;
            }
            $cells = $xpath->query('./td', $row);
            if (! $cells || $cells->length < 5) {
                continue;
            }

            $tag = strtoupper($this->cleanText($cells->item(1)?->textContent ?? ''));
            if ($tag === '') {
                continue;
            }
            $rawValue = $this->cleanText($cells->item(4)?->textContent ?? '');
            $nutrients[$tag] = [
                'tag' => $tag,
                'name' => $this->cleanText($cells->item(0)?->textContent ?? ''),
                'detail' => $this->cleanText($cells->item(2)?->textContent ?? ''),
                'unit' => $this->cleanText($cells->item(3)?->textContent ?? ''),
                'value' => $this->numericValue($rawValue),
                'raw_value' => $rawValue,
                'derivation' => $cells->length > 5
                    ? $this->cleanText($cells->item(5)?->textContent ?? '')
                    : null,
                'last_updated' => $cells->length > 11
                    ? ($this->cleanText($cells->item(11)?->textContent ?? '') ?: null)
                    : null,
            ];
        }

        return [
            'food_id' => $foodId,
            'food_code' => $metadata['food code'] ?? null,
            'name_th' => $metadata['thai name'] ?? null,
            'name' => $metadata['english name'] ?? null,
            'scientific_name' => $metadata['scientific name'] ?? null,
            'source_url' => $this->foodUrl($foodId),
            'nutrients' => $nutrients,
        ];
    }

    public function selectedNutrients(array $food): array
    {
        $available = $food['nutrients'] ?? [];
        $selected = [];

        foreach (config('thaifcd.nutrients', []) as $definition) {
            $source = null;
            foreach ($definition['source_tags'] as $tag) {
                if (array_key_exists($tag, $available)) {
                    $source = $available[$tag];
                    break;
                }
            }

            $selected[$definition['code']] = [
                'code' => $definition['code'],
                'name' => $definition['name'],
                'name_th' => $definition['name_th'],
                'unit' => $definition['unit'],
                'value' => $source['value'] ?? null,
                'source_tag' => $source['tag'] ?? $definition['source_tags'][0],
                'source_unit' => $source['unit'] ?? null,
                'derivation' => $source['derivation'] ?? null,
                'last_updated' => $source['last_updated'] ?? null,
                'status' => $source === null || $source['value'] === null ? 'not_analysed' : 'available',
            ];
        }

        return $selected;
    }

    public function foodUrl(string $foodId): string
    {
        return $this->baseUrl().'/foodsearch/food_name_result_std_excel/?'.http_build_query([
            'dbcode' => config('thaifcd.database_code', 'STD'),
            'food_id' => $foodId,
        ]);
    }

    private function request(): PendingRequest
    {
        return Http::accept('text/html,application/json')
            ->withUserAgent('FoodCourtCare ThaiFCD reference importer/1.0')
            ->connectTimeout(10)
            ->timeout(45)
            ->retry(3, 500, throw: true);
    }

    private function baseUrl(): string
    {
        return rtrim((string) config('thaifcd.base_url'), '/');
    }

    private function cleanText(string $value): string
    {
        return trim((string) preg_replace('/\s+/u', ' ', html_entity_decode($value, ENT_QUOTES | ENT_HTML5, 'UTF-8')));
    }

    private function numericValue(string $value): ?float
    {
        $normalized = str_replace([',', '−'], ['', '-'], trim($value));
        if ($normalized === '' || $normalized === '-' || ! is_numeric($normalized)) {
            return null;
        }

        return (float) $normalized;
    }
}

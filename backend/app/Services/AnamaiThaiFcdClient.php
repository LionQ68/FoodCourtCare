<?php

namespace App\Services;

use DOMDocument;
use DOMElement;
use DOMXPath;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class AnamaiThaiFcdClient
{
    private const CACHE_DIRECTORY = 'thaifcd_anamai/cache';

    public function search(string $term, bool $refresh = false): array
    {
        $term = trim($term);
        if ($term === '') {
            return [];
        }

        $cachePath = self::CACHE_DIRECTORY.'/search/'.sha1(mb_strtolower($term)).'.html';
        if (! $refresh && Storage::disk('local')->exists($cachePath)) {
            $html = Storage::disk('local')->get($cachePath);
        } else {
            $html = $this->request()->get($this->baseUrl().'/search.php', [
                'keyword' => $term,
            ])->body();
            Storage::disk('local')->put($cachePath, $html);
        }

        return $this->parseSearchHtml($html);
    }

    public function catalog(bool $refresh = false): array
    {
        $cachePath = self::CACHE_DIRECTORY.'/catalog.html';
        if (! $refresh && Storage::disk('local')->exists($cachePath)) {
            $html = Storage::disk('local')->get($cachePath);
        } else {
            $html = $this->request()->get($this->baseUrl().'/search.php')->body();
            Storage::disk('local')->put($cachePath, $html);
        }

        return $this->parseSearchHtml($html);
    }

    public function food(string $foodId, bool $refresh = false): array
    {
        $cachePath = self::CACHE_DIRECTORY.'/foods/'.$foodId.'.html';
        if (! $refresh && Storage::disk('local')->exists($cachePath)) {
            $html = Storage::disk('local')->get($cachePath);
        } else {
            $html = $this->request()->get($this->foodUrl($foodId))->body();
            Storage::disk('local')->put($cachePath, $html);
        }

        return $this->parseFoodHtml($html, $foodId);
    }

    public function parseSearchHtml(string $html): array
    {
        [$document, $xpath] = $this->document($html, 'search results');
        $results = [];

        foreach ($xpath->query('//table[contains(concat(" ", normalize-space(@class), " "), " mydatatable ")]//tbody/tr') ?: [] as $row) {
            if (! $row instanceof DOMElement) {
                continue;
            }

            $cells = $xpath->query('./td', $row);
            if (! $cells || $cells->length < 4) {
                continue;
            }

            $link = $xpath->query('.//a[contains(@href, "view.php")]', $row)?->item(0);
            if (! $link instanceof DOMElement) {
                continue;
            }

            $href = html_entity_decode($link->getAttribute('href'), ENT_QUOTES | ENT_HTML5, 'UTF-8');
            parse_str((string) parse_url($href, PHP_URL_QUERY), $query);
            $foodId = trim((string) ($query['fID'] ?? ''));
            if ($foodId === '') {
                continue;
            }

            $results[$foodId] = [
                'food_id' => $foodId,
                'name' => $this->cleanText($cells->item(0)?->textContent ?? ''),
                'food_group' => $this->cleanText($cells->item(1)?->textContent ?? ''),
                'data_type' => $this->cleanText($cells->item(2)?->textContent ?? ''),
                'energy_kcal' => $this->numericValue($cells->item(3)?->textContent ?? ''),
                'source_url' => $this->foodUrl($foodId),
            ];
        }

        return array_values($results);
    }

    public function parseFoodHtml(string $html, string $foodId = ''): array
    {
        [, $xpath] = $this->document($html, "food {$foodId}");
        $title = $this->cleanText($xpath->query('//table//h3')?->item(0)?->textContent ?? '');
        [$nameTh, $name] = $this->splitName($title);
        $nutrients = [];

        foreach ($xpath->query('//table[@id="view-table"]//tbody/tr[td[@id]]') ?: [] as $row) {
            if (! $row instanceof DOMElement) {
                continue;
            }

            $cells = $xpath->query('./td', $row);
            if (! $cells || $cells->length < 3) {
                continue;
            }

            $valueCell = $xpath->query('./td[@id]', $row)?->item(0);
            if (! $valueCell instanceof DOMElement) {
                continue;
            }

            $code = trim($valueCell->getAttribute('id'));
            $rawValue = $this->cleanText($valueCell->textContent);
            $nutrients[$code] = [
                'code' => $code,
                'name' => $this->cleanText($cells->item(0)?->textContent ?? ''),
                'unit' => $this->cleanText($cells->item(2)?->textContent ?? ''),
                'value' => $this->numericValue($rawValue),
                'raw_value' => $rawValue,
            ];
        }

        return [
            'food_id' => $foodId,
            'name_th' => $nameTh,
            'name' => $name,
            'source_url' => $this->foodUrl($foodId),
            'nutrients' => $nutrients,
        ];
    }

    public function selectedNutrients(array $food): array
    {
        $available = $food['nutrients'] ?? [];
        $sourceCodes = [
            'energy' => ['energy'],
            'protein' => ['protein'],
            'carbohydrate' => ['carbohydrate'],
            'fat' => ['fat'],
            'sugar' => ['sugar'],
            'sodium' => ['sodium'],
            'calcium' => ['calcium'],
            'phosphorus' => ['phosphorus'],
            'magnesium' => ['magnesium'],
            'potassium' => ['potassium'],
            'iron' => ['iron'],
            'zinc' => ['zinc'],
            'copper' => ['copper'],
            'selenium' => ['selenium'],
            'vitamin_a' => ['vitamin_A', 'vitamin_a'],
            'vitamin_d' => ['vitamin_D', 'vitamin_d'],
            'vitamin_b1' => ['thiamin'],
            'vitamin_b2' => ['riboflavin'],
            'niacin' => ['niacin'],
            'vitamin_c' => ['vitamin_C', 'vitamin_c'],
            'dietary_fiber' => ['fibre', 'fiber'],
            'saturated_fat' => ['sfa'],
            'trans_fat' => ['trans_fat'],
            'cholesterol' => ['cholesterol'],
            'folate' => ['folate'],
            'vitamin_b12' => ['vitamin_B12', 'vitamin_b12'],
        ];
        $selected = [];

        foreach (config('thaifcd.nutrients', []) as $definition) {
            $source = null;
            foreach ($sourceCodes[$definition['code']] ?? [] as $code) {
                if (array_key_exists($code, $available)) {
                    $source = $available[$code];
                    break;
                }
            }
            $isTrace = $source !== null && mb_strtolower(trim((string) ($source['raw_value'] ?? ''))) === 'tr';

            $selected[$definition['code']] = [
                'code' => $definition['code'],
                'name' => $definition['name'],
                'name_th' => $definition['name_th'],
                'unit' => $definition['unit'],
                'value' => $source['value'] ?? null,
                'source_tag' => $source['code'] ?? ($sourceCodes[$definition['code']][0] ?? null),
                'source_unit' => $source['unit'] ?? null,
                'status' => $isTrace ? 'trace' : (($source['value'] ?? null) === null ? 'not_analysed' : 'available'),
            ];
        }

        return $selected;
    }

    public function foodUrl(string $foodId): string
    {
        return $this->baseUrl().'/view.php?'.http_build_query(['fID' => $foodId]);
    }

    private function document(string $html, string $label): array
    {
        $previous = libxml_use_internal_errors(true);
        $document = new DOMDocument;
        $loaded = $document->loadHTML('<?xml encoding="UTF-8">'.$html, LIBXML_NOERROR | LIBXML_NOWARNING);
        libxml_clear_errors();
        libxml_use_internal_errors($previous);

        if (! $loaded) {
            throw new RuntimeException("Unable to parse Anamai ThaiFCD {$label}.");
        }

        return [$document, new DOMXPath($document)];
    }

    private function splitName(string $title): array
    {
        if (preg_match('/^(.*?)\s*\(([^()]*)\)\s*$/u', $title, $matches) === 1) {
            return [trim($matches[1]), trim($matches[2]) ?: null];
        }

        return [$title ?: null, null];
    }

    private function request(): PendingRequest
    {
        return Http::accept('text/html')
            ->withUserAgent('FoodCourtCare Anamai ThaiFCD reference auditor/1.0')
            ->connectTimeout(10)
            ->timeout(45)
            ->retry(3, 500, throw: true);
    }

    private function baseUrl(): string
    {
        return rtrim((string) config('thaifcd.anamai_base_url'), '/');
    }

    private function cleanText(string $value): string
    {
        return trim((string) preg_replace('/\s+/u', ' ', html_entity_decode($value, ENT_QUOTES | ENT_HTML5, 'UTF-8')));
    }

    private function numericValue(string $value): ?float
    {
        $normalized = str_replace([',', '−'], ['', '-'], trim($value));
        if ($normalized === '' || $normalized === '-' || mb_strtolower($normalized) === 'tr' || ! is_numeric($normalized)) {
            return null;
        }

        return (float) $normalized;
    }
}

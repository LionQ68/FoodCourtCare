<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Services\AnamaiThaiFcdClient;
use App\Services\ThaiFcdClient;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class PrepareReviewedThaiSourceImport extends Command
{
    protected $signature = 'ingredients:thai-sources-prepare-reviewed
        {--refresh-existing : Rebuild rows that already have a primary reference}';

    protected $description = 'Build an importable dry-run report from manually reviewed ThaiFCD candidates.';

    public function handle(ThaiFcdClient $inmu, AnamaiThaiFcdClient $anamai): int
    {
        $rows = [];
        foreach ($this->decisions() as $ingredientId => $decision) {
            $ingredient = Ingredient::query()->findOrFail($ingredientId);
            if (($decision['status'] ?? null) === 'matched'
                && ! $this->option('refresh-existing')
                && $ingredient->primarySourceReference()->exists()) {
                continue;
            }

            if (($decision['status'] ?? null) !== 'matched') {
                $rows[] = $this->rejectedRow($ingredient, $decision);
                continue;
            }

            $client = $decision['provider'] === 'INMU' ? $inmu : $anamai;
            $food = $client->food($decision['food_id']);
            $nutrients = $this->normaliseSourceGaps($client->selectedNutrients($food));
            $actualName = trim((string) ($food['name'] ?? ''));
            $actualNameTh = trim((string) ($food['name_th'] ?? ''));
            if ($actualNameTh === '') {
                throw new RuntimeException("ThaiFCD record {$decision['food_id']} has no Thai name.");
            }

            $rows[] = [
                'ingredient_id' => $ingredient->id,
                'original_name' => $ingredient->name,
                'original_name_th' => $ingredient->name_th,
                'legacy_source' => $ingredient->nutrition_source,
                'legacy_verification_status' => 'reviewed_candidate',
                'legacy_values' => [
                    'energy' => $ingredient->calories_100g,
                    'protein' => $ingredient->protein_100g,
                    'carbohydrate' => $ingredient->carbs_100g,
                    'fat' => $ingredient->fat_100g,
                    'sugar' => $ingredient->sugar_100g,
                    'sodium' => $ingredient->sodium_100g,
                ],
                'status' => 'matched',
                'selected_source' => 'ThaiFCD',
                'source_record_id' => $decision['provider'].':'.$decision['food_id'],
                'source_data_type' => 'ThaiFCD '.$decision['provider'],
                'source_release' => 'accessed 2026-09-27',
                'match_method' => 'manually_reviewed_type_and_preparation',
                'match_score' => $decision['score'],
                'proposed_name' => $actualName !== '' ? $actualName : $decision['fallback_name'],
                'proposed_name_th' => $actualNameTh,
                'source_url' => $food['source_url'],
                'nutrients' => $nutrients,
                'legacy_comparison' => null,
                'reason' => $decision['reason'],
            ];
        }

        $counts = collect($rows)->countBy('status')->all();
        $stamp = now()->format('Ymd_His');
        $jsonPath = "nutrition_reference/reports/thai_sources_reviewed_{$stamp}.json";
        $csvPath = "nutrition_reference/reports/thai_sources_reviewed_{$stamp}.csv";
        Storage::disk('local')->put($jsonPath, json_encode([
            'generated_at' => now()->toIso8601String(),
            'mode' => 'dry_run',
            'review_policy' => 'English food identity, preparation state, and Thai name must agree. Thai-only exact matches with an English identity conflict are rejected.',
            'counts' => $counts,
            'rows' => $rows,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
        Storage::disk('local')->put($csvPath, $this->csv($rows));

        $this->table(['Status', 'Count'], collect($counts)->map(fn ($count, $status) => [$status, $count])->values()->all());
        $this->info("JSON report: storage/app/private/{$jsonPath}");
        $this->info("CSV report:  storage/app/private/{$csvPath}");
        $this->warn('Dry run only. Apply matched rows with ingredients:nutrition-reference-apply after review.');

        return self::SUCCESS;
    }

    /**
     * Some source pages use zero as a placeholder for unanalysed energy.
     * If the reported macronutrients necessarily provide energy, zero cannot
     * be a real measured value and must remain explicitly unanalysed.
     */
    private function normaliseSourceGaps(array $nutrients): array
    {
        $energy = data_get($nutrients, 'energy.value');
        $protein = (float) (data_get($nutrients, 'protein.value') ?? 0);
        $carbohydrate = (float) (data_get($nutrients, 'carbohydrate.value') ?? 0);
        $fat = (float) (data_get($nutrients, 'fat.value') ?? 0);
        $estimatedEnergy = ($protein * 4) + ($carbohydrate * 4) + ($fat * 9);

        if (is_numeric($energy) && (float) $energy <= 0 && $estimatedEnergy >= 5) {
            $nutrients['energy']['value'] = null;
            $nutrients['energy']['status'] = 'not_analysed';
        }

        return $nutrients;
    }

    private function rejectedRow(Ingredient $ingredient, array $decision): array
    {
        return [
            'ingredient_id' => $ingredient->id,
            'original_name' => $ingredient->name,
            'original_name_th' => $ingredient->name_th,
            'status' => 'rejected',
            'selected_source' => 'ThaiFCD',
            'source_record_id' => ($decision['provider'] ?? 'UNKNOWN').':'.($decision['food_id'] ?? ''),
            'source_data_type' => 'ThaiFCD '.($decision['provider'] ?? ''),
            'source_release' => 'accessed 2026-09-27',
            'match_method' => 'manual_rejection',
            'match_score' => $decision['score'] ?? 0,
            'proposed_name' => null,
            'proposed_name_th' => null,
            'source_url' => $decision['source_url'] ?? null,
            'nutrients' => [],
            'reason' => $decision['reason'],
        ];
    }

    private function decisions(): array
    {
        return [
            6 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '138', 'score' => 1.0, 'fallback_name' => 'Rice, polished, Jasmine variety, raw', 'reason' => 'Replaced the regional cooked-name candidate with the exact polished jasmine rice, raw record.'],
            18 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '1384', 'score' => 0.96, 'fallback_name' => 'Butter, pure creamery, unsalted', 'reason' => 'The generic cooking butter is mapped to the unsalted pure-creamery record; sweet baked goods and savoury recipes add salt separately.'],
            23 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '04015', 'score' => 0.96, 'fallback_name' => 'Holy basil, white variety, leaves', 'reason' => 'The Thai identity ใบกะเพรา is a raw holy-basil leaf; the fried-leaf candidate was rejected.'],
            31 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '982', 'score' => 1.0, 'fallback_name' => 'Pork, belly, deep-fried', 'reason' => 'Crispy pork is specifically deep-fried pork belly.'],
            32 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '06050', 'score' => 1.0, 'fallback_name' => 'Pork, meat, raw', 'reason' => 'Sliced pork is raw pork meat before recipe cooking, not ham or fermented pork.'],
            34 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '10007', 'score' => 1.0, 'fallback_name' => 'Thai red curry paste', 'reason' => 'Exact Thai red-curry paste identity; sour-curry paste candidates were rejected.'],
            35 => ['status' => 'rejected', 'provider' => 'INMU', 'food_id' => '302', 'score' => 0.0, 'source_url' => 'https://inmu.mahidol.ac.th/thaifcd/foodsearch/food_name_result_std_excel/?dbcode=STD&food_id=302', 'reason' => 'Tom yum paste is not the same product as fried chilli paste (nam prik pao).'],
            37 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '04256', 'score' => 1.0, 'fallback_name' => 'Kaffir lime leaves, fresh', 'reason' => 'Exact fresh kaffir-lime leaf identity; fried leaves were rejected.'],
            39 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '232', 'score' => 1.0, 'fallback_name' => 'Galanga', 'reason' => 'Exact ingredient identity.'],
            45 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '936', 'score' => 1.0, 'fallback_name' => 'Beef, meat, raw', 'reason' => 'Generic beef is mapped to raw beef meat before recipe cooking, not salted or grilled beef.'],
            50 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '1298', 'score' => 1.0, 'fallback_name' => 'Egg tofu, tube-packed', 'reason' => 'Exact egg-tofu product identity.'],
            56 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '1276', 'score' => 1.0, 'fallback_name' => 'Egg, duck, salted', 'reason' => 'Exact Thai salted-egg identity; unrelated salted-food candidates were rejected.'],
            58 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '01003', 'score' => 1.0, 'fallback_name' => 'Rice noodles, big-sized strip, fresh', 'reason' => 'Exact fresh wide-rice-noodle identity.'],
            62 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '295', 'score' => 1.0, 'fallback_name' => 'Thai green curry paste', 'reason' => 'Exact green-curry paste identity.'],
            64 => ['status' => 'rejected', 'provider' => 'INMU', 'food_id' => '1392', 'score' => 0.0, 'source_url' => 'https://inmu.mahidol.ac.th/thaifcd/foodsearch/food_name_result_std_excel/?dbcode=STD&food_id=1392', 'reason' => 'The source record is sugar-cane paste, not palm sugar.'],
            65 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '04164', 'score' => 1.0, 'fallback_name' => 'Tamarind, ripe pulp', 'reason' => 'The Thai source name มะขามเปียก is the exact ripe tamarind material used to prepare tamarind paste.'],
            66 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '573', 'score' => 1.0, 'fallback_name' => 'Thai eggplant, raw', 'reason' => 'Exact raw มะเขือเปราะ identity; other eggplant varieties and pickled records were rejected.'],
            71 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '10008', 'score' => 1.0, 'fallback_name' => 'Massaman curry paste', 'reason' => 'Exact Massaman curry-paste identity.'],
            74 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '10071', 'score' => 1.0, 'fallback_name' => 'Kaeng Som Curry Paste / Thai Sour Curry Paste', 'reason' => 'Exact product and preparation identity.'],
            75 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '01046', 'score' => 0.94, 'fallback_name' => 'Noodles, wheat, fresh', 'reason' => 'Fresh yellow egg noodles belong to the fresh wheat-noodle record; rice-noodle candidates were rejected.'],
            76 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '200', 'score' => 1.0, 'fallback_name' => 'Noodles, rice, vermicelli, dried', 'reason' => 'Exact standard dried rice-vermicelli identity; brown-rice and seasoned instant products were rejected.'],
            77 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '01002', 'score' => 1.0, 'fallback_name' => 'Rice noodles, small-sized strip, fresh', 'reason' => 'Exact fresh thin-rice-noodle identity.'],
            78 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '166', 'score' => 1.0, 'fallback_name' => 'Noodles, rice, fermented (kanom-jeen)', 'reason' => 'Exact fermented rice-noodle identity.'],
            80 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '1016', 'score' => 1.0, 'fallback_name' => 'Pork, red roasted, cooked', 'reason' => 'Exact cooked red-roast pork identity; raw ham was rejected.'],
            82 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '1004', 'score' => 1.0, 'fallback_name' => 'Pork meat ball, blanched', 'reason' => 'Exact pork-ball identity in its normal ready-to-use blanched state.'],
            83 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '06052', 'score' => 1.0, 'fallback_name' => 'Pork blood, cooked', 'reason' => 'Exact cooked pork-blood identity used for blood jelly.'],
            85 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '04039', 'score' => 1.0, 'fallback_name' => 'Red cotton tree flowers, dried', 'reason' => 'Exact dried red-cotton-tree flower identity used in northern Thai cooking.'],
            87 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '413', 'score' => 1.0, 'fallback_name' => 'Chinese chive leaves, raw', 'reason' => 'Exact raw Chinese-chive leaf identity; flower and dumpling records were rejected.'],
            94 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '192', 'score' => 1.0, 'fallback_name' => 'Spring roll wrapper, fresh', 'reason' => 'Exact fresh spring-roll wrapper identity; completed spring rolls were rejected.'],
            96 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '304', 'score' => 1.0, 'fallback_name' => 'Satay peanut sauce', 'reason' => 'Exact Thai satay-sauce identity.'],
            97 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '287', 'score' => 1.0, 'fallback_name' => 'Sauce, chilli, sweet', 'reason' => 'Thai sweet chilli sauce is the same product class as nam chim kai.'],
            100 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '195', 'score' => 0.96, 'fallback_name' => 'Batter, wheat flour mixed, for coating before frying', 'reason' => 'The source is the prepared wheat-flour coating mix used for frying, unlike plain coconut, rice, or tapioca flour.'],
            106 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '14081', 'score' => 1.0, 'fallback_name' => 'Matcha powder, 100%', 'reason' => 'Exact 100-percent powdered green-tea product; green fruit and curry-powder candidates were rejected.'],
            112 => ['status' => 'rejected', 'provider' => 'INMU', 'food_id' => '1409', 'score' => 0.0, 'source_url' => 'https://inmu.mahidol.ac.th/thaifcd/foodsearch/food_name_result_std_excel/?dbcode=STD&food_id=1409', 'reason' => 'The source record is a grass-jelly drink, not plain grass jelly.'],
            127 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '04062', 'score' => 1.0, 'fallback_name' => 'Japanese cucumber', 'reason' => 'Exact ingredient identity.'],
            136 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '11186', 'score' => 1.0, 'fallback_name' => 'Sausage, northern style', 'reason' => 'Exact northern Thai sausage identity.'],
            139 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '04175', 'score' => 1.0, 'fallback_name' => 'Pea eggplant (Solanum)', 'reason' => 'Exact Thai ingredient identity.'],
            140 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '252', 'score' => 1.0, 'fallback_name' => 'Thai sweet basil, leaves', 'reason' => 'Exact Thai sweet-basil leaf identity.'],
            141 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '248', 'score' => 1.0, 'fallback_name' => 'Lemon basil, leaves', 'reason' => 'Exact lemon-basil leaf identity; basil seeds were rejected.'],
            144 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '10002', 'score' => 1.0, 'fallback_name' => 'Shrimp paste, fermented, first-class quality', 'reason' => 'Exact fermented shrimp-paste identity; vegetarian shrimp was rejected.'],
            145 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '1232', 'score' => 1.0, 'fallback_name' => 'Fermented fish sauce for papaya salad', 'reason' => 'Exact liquid fermented-fish sauce identity; complete papaya-salad dishes were rejected.'],
            147 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '1063', 'score' => 1.0, 'fallback_name' => 'Asian sea bass, raw', 'reason' => 'Exact fresh Asian sea-bass identity.'],
            152 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '590', 'score' => 1.0, 'fallback_name' => 'Papaya, raw', 'reason' => 'Exact raw green-papaya identity.'],
            155 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '10034', 'score' => 1.0, 'fallback_name' => 'Toasted rice powder', 'reason' => 'Exact Thai ingredient identity.'],
            158 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '231', 'score' => 1.0, 'fallback_name' => 'Turmeric', 'reason' => 'Exact fresh turmeric ingredient identity.'],
            159 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '10046', 'score' => 1.0, 'fallback_name' => 'Seafood dipping sauce', 'reason' => 'Spelling-only variation; exact Thai product identity.'],
            161 => ['status' => 'matched', 'provider' => 'INMU', 'food_id' => '288', 'score' => 1.0, 'fallback_name' => 'Sauce, suki', 'reason' => 'Exact product identity.'],
            168 => ['status' => 'matched', 'provider' => 'ANAMAI', 'food_id' => '10038', 'score' => 1.0, 'fallback_name' => 'Green-cap seasoning sauce', 'reason' => 'Exact Thai product identity.'],
        ];
    }

    private function csv(array $rows): string
    {
        $stream = fopen('php://temp', 'r+');
        fputcsv($stream, ['ingredient_id', 'original_name', 'original_name_th', 'status', 'source_record_id', 'proposed_name', 'proposed_name_th', 'reason', 'source_url']);
        foreach ($rows as $row) {
            fputcsv($stream, [
                $row['ingredient_id'], $row['original_name'], $row['original_name_th'], $row['status'],
                $row['source_record_id'], $row['proposed_name'], $row['proposed_name_th'], $row['reason'], $row['source_url'],
            ]);
        }
        rewind($stream);
        $csv = stream_get_contents($stream);
        fclose($stream);

        return "\xEF\xBB\xBF".$csv;
    }
}

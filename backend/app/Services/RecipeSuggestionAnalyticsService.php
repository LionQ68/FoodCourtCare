<?php

namespace App\Services;

use App\Models\RecipeSuggestionEvent;
use App\Support\MenuNameNormalizer;
use Illuminate\Support\Str;

class RecipeSuggestionAnalyticsService
{
    public function recordSuggestion(int $vendorId, string $menuName, array $result): string
    {
        $sessionId = (string) Str::uuid();
        RecipeSuggestionEvent::query()->create([
            'session_id' => $sessionId,
            'vendor_id' => $vendorId,
            'menu_name' => $menuName,
            'normalized_menu_name' => MenuNameNormalizer::learningKey($menuName),
            'event_type' => 'suggested',
            'decision' => $result['decision'] ?? null,
            'semantic_signals' => $result['semantic_signals'] ?? [],
            'metadata' => [
                'candidate_count' => count($result['similar_menus'] ?? []),
                'source' => $result['source'] ?? null,
            ],
        ]);

        return $sessionId;
    }

    public function recordFeedback(
        int $vendorId,
        string $sessionId,
        string $eventType,
        ?string $candidateKey = null
    ): void {
        $origin = RecipeSuggestionEvent::query()
            ->where('vendor_id', $vendorId)
            ->where('session_id', $sessionId)
            ->where('event_type', 'suggested')
            ->firstOrFail();

        RecipeSuggestionEvent::query()->create([
            'session_id' => $sessionId,
            'vendor_id' => $vendorId,
            'menu_name' => $origin->menu_name,
            'normalized_menu_name' => $origin->normalized_menu_name,
            'event_type' => $eventType,
            'decision' => $origin->decision,
            'candidate_key' => $candidateKey,
            'semantic_signals' => $origin->semantic_signals,
        ]);
    }

    public function recordSaved(int $vendorId, string $sessionId, string $candidateKey): void
    {
        $exists = RecipeSuggestionEvent::query()
            ->where('vendor_id', $vendorId)
            ->where('session_id', $sessionId)
            ->where('event_type', 'suggested')
            ->exists();
        if (! $exists) {
            return;
        }

        $this->recordFeedback($vendorId, $sessionId, 'saved', $candidateKey);
    }

    public function summary(int $days = 30): array
    {
        $since = now()->subDays($days);
        $base = RecipeSuggestionEvent::query()->where('created_at', '>=', $since);
        $counts = (clone $base)
            ->selectRaw('event_type, COUNT(*) AS total')
            ->groupBy('event_type')
            ->pluck('total', 'event_type');
        $suggestions = (int) ($counts['suggested'] ?? 0);
        $selected = (int) ($counts['candidate_selected'] ?? 0);
        $saved = (int) ($counts['saved'] ?? 0);

        return [
            'period_days' => $days,
            'suggestions' => $suggestions,
            'candidate_selected' => $selected,
            'no_similar_menu' => (int) ($counts['no_similar'] ?? 0),
            'saved' => $saved,
            'selection_rate' => $suggestions > 0 ? round(($selected / $suggestions) * 100, 1) : 0,
            'save_rate' => $suggestions > 0 ? round(($saved / $suggestions) * 100, 1) : 0,
            'top_unmatched_names' => (clone $base)
                ->where(function ($query) {
                    $query->where('event_type', 'no_similar')
                        ->orWhere(function ($query) {
                            $query->where('event_type', 'suggested')
                                ->where('decision', 'no_match');
                        });
                })
                ->selectRaw('menu_name, COUNT(*) AS total')
                ->groupBy('menu_name')
                ->orderByDesc('total')
                ->limit(10)
                ->get()
                ->map(fn ($row) => ['menu_name' => $row->menu_name, 'total' => (int) $row->total])
                ->all(),
            'top_selected_candidates' => (clone $base)
                ->where('event_type', 'candidate_selected')
                ->whereNotNull('candidate_key')
                ->selectRaw('candidate_key, COUNT(*) AS total')
                ->groupBy('candidate_key')
                ->orderByDesc('total')
                ->limit(10)
                ->get()
                ->map(fn ($row) => ['candidate_key' => $row->candidate_key, 'total' => (int) $row->total])
                ->all(),
        ];
    }
}

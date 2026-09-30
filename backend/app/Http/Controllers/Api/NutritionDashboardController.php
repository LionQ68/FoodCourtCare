<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DailyWaterIntake;
use App\Services\NutritionService;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class NutritionDashboardController extends Controller
{
    protected NutritionService $nutritionService;

    public function __construct(NutritionService $nutritionService)
    {
        $this->nutritionService = $nutritionService;
    }

    public function index(Request $request)
    {
        $validated = $request->validate([
            'days' => ['sometimes', 'integer', 'in:7,14'],
        ]);
        $data = $this->nutritionService->getNutritionData(
            $request->user(),
            historyDays: (int) ($validated['days'] ?? 7)
        );

        return response()->json([
            'success' => true,
            'today' => $data['today'],
            'goal' => $data['goal'],
            'remaining' => $data['remaining'],
            'water' => $data['water'],
            'nutrition_score' => $data['nutrition_score'],
            'recommendations' => $data['recommendations'],
            'meals' => $data['meals'],
            'demographics' => $data['demographics'],
            'profile_context' => $data['profile_context'],
            'history_period_days' => $data['history_period_days'],
            'nutrition_history' => $data['nutrition_history'],
            'history_summary' => $data['history_summary'],
            'health_insights' => $data['health_insights'],
            'risk_assessment' => $data['risk_assessment'],
            'warnings' => $data['warnings'],
            'nutrients' => $data['nutrients'],
            'energy_calculation' => $data['energy_calculation'],
            'reference_sources' => $data['reference_sources'],
        ]);
    }

    public function updateWater(Request $request)
    {
        $intake = DailyWaterIntake::firstOrCreate(
            ['user_id' => $request->user()->id, 'date' => Carbon::today()],
            ['current' => 0, 'goal' => 8]
        );
        $intake->increment('current');

        return response()->json([
            'success' => true,
            'water' => [
                'current' => $intake->current,
                'goal' => $intake->goal,
            ],
        ]);
    }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/dashboard/presentation/providers/nutrition_dashboard_provider.dart';
import '../../features/dashboard/presentation/widgets/recommended_intake_card.dart';
import '../../features/dashboard/presentation/widgets/meal_timeline_card.dart';
import '../../features/dashboard/presentation/widgets/recommendation_card.dart';
import '../../features/dashboard/presentation/widgets/nutrition_loading_skeleton.dart';
import '../../features/dashboard/presentation/widgets/nutrition_error_card.dart';
import '../../features/dashboard/presentation/widgets/nutrition_history_card.dart';
import '../../features/dashboard/presentation/widgets/health_pattern_insights_card.dart';
import '../../theme/app_theme.dart';

class NutritionDashboardPage extends ConsumerWidget {
  const NutritionDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(nutritionDashboardProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'แดชบอร์ดสุขภาพ',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: AppTheme.textDarkGray,
          ),
        ),
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(nutritionDashboardProvider.notifier).refresh(),
          child: state.when(
            loading: () => const NutritionLoadingSkeleton(),
            error: (err, stack) => NutritionErrorCard(
              errorMessage: err.toString().replaceAll('Exception: ', ''),
              onRetry: () =>
                  ref.read(nutritionDashboardProvider.notifier).refresh(),
            ),
            data: (data) {
              final double width = MediaQuery.of(context).size.width;

              if (width > 900) {
                // Two-column layout for Tablet/Web
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RecommendedIntakeCard(
                              demographics: data.demographics,
                              today: data.today,
                              goal: data.goal,
                              profileContext: data.profileContext,
                              nutrients: data.nutrients,
                              energyCalculation: data.energyCalculation,
                            ),
                            const SizedBox(height: 20),
                            MealTimelineCard(meals: data.meals),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      // Right Column
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NutritionHistoryCard(
                              selectedDays: data.historyPeriodDays,
                              summary: data.historySummary,
                              history: data.nutritionHistory,
                              goal: data.goal,
                              onPeriodChanged: (days) => ref
                                  .read(
                                    nutritionDashboardPeriodProvider.notifier,
                                  )
                                  .select(days),
                            ),
                            const SizedBox(height: 20),
                            HealthPatternInsightsCard(
                              assessment: data.riskAssessment,
                              insights: data.healthInsights,
                            ),
                            const SizedBox(height: 20),
                            RecommendationCard(
                              recommendations: data.recommendations,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              } else {
                // Single column layout for Mobile
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RecommendedIntakeCard(
                        demographics: data.demographics,
                        today: data.today,
                        goal: data.goal,
                        profileContext: data.profileContext,
                        nutrients: data.nutrients,
                        energyCalculation: data.energyCalculation,
                      ),
                      const SizedBox(height: 16),
                      NutritionHistoryCard(
                        selectedDays: data.historyPeriodDays,
                        summary: data.historySummary,
                        history: data.nutritionHistory,
                        goal: data.goal,
                        onPeriodChanged: (days) => ref
                            .read(nutritionDashboardPeriodProvider.notifier)
                            .select(days),
                      ),
                      const SizedBox(height: 16),
                      HealthPatternInsightsCard(
                        assessment: data.riskAssessment,
                        insights: data.healthInsights,
                      ),
                      const SizedBox(height: 16),
                      RecommendationCard(recommendations: data.recommendations),
                      const SizedBox(height: 16),
                      MealTimelineCard(meals: data.meals),
                      const SizedBox(height: 20),
                    ],
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }
}

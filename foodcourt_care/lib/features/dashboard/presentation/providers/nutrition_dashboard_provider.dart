import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/nutrition_dashboard_data.dart';
import '../../domain/repositories/nutrition_dashboard_repository.dart';
import '../../data/repositories/nutrition_dashboard_repository_impl.dart';

final nutritionDashboardRepositoryProvider =
    Provider<NutritionDashboardRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return NutritionDashboardRepositoryImpl(apiClient);
    });

class NutritionDashboardPeriodNotifier extends Notifier<int> {
  @override
  int build() => 7;

  void select(int days) {
    if (const [7, 14].contains(days)) {
      state = days;
    }
  }
}

final nutritionDashboardPeriodProvider =
    NotifierProvider<NutritionDashboardPeriodNotifier, int>(
      NutritionDashboardPeriodNotifier.new,
    );

class NutritionDashboardNotifier
    extends Notifier<AsyncValue<NutritionDashboardData>> {
  @override
  AsyncValue<NutritionDashboardData> build() {
    final days = ref.watch(nutritionDashboardPeriodProvider);
    fetchDashboard(days: days);
    return const AsyncValue.loading();
  }

  Future<void> fetchDashboard({int? days}) async {
    final repo = ref.read(nutritionDashboardRepositoryProvider);
    try {
      final data = await repo.getNutritionDashboard(
        days: days ?? ref.read(nutritionDashboardPeriodProvider),
      );
      state = AsyncValue.data(data);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addWater() async {
    final repo = ref.read(nutritionDashboardRepositoryProvider);
    final currentData = state.value;

    // Optimistic update
    if (currentData != null) {
      final updatedWater = WaterIntake(
        current: currentData.water.current + 1,
        goal: currentData.water.goal,
      );
      state = AsyncValue.data(currentData.copyWith(water: updatedWater));
    }

    try {
      final updatedWater = await repo.addWaterIntake();
      // Fetch or update state with correct water intake from server
      if (state.hasValue) {
        state = AsyncValue.data(state.value!.copyWith(water: updatedWater));
      }
    } catch (e) {
      // Revert on error or refresh
      fetchDashboard();
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await fetchDashboard();
  }
}

final nutritionDashboardProvider =
    NotifierProvider<
      NutritionDashboardNotifier,
      AsyncValue<NutritionDashboardData>
    >(() {
      return NutritionDashboardNotifier();
    });

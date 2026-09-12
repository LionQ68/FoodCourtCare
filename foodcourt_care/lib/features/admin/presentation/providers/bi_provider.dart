import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/repositories/bi_repository.dart';
import '../../infrastructure/repositories/bi_repository_impl.dart';

final biRepositoryProvider = Provider<BiRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return BiRepositoryImpl(apiClient);
});

class BiState {
  final AsyncValue<Map<String, dynamic>> dashboard;
  final AsyncValue<Map<String, dynamic>> sales;
  final AsyncValue<Map<String, dynamic>> vendor;
  final AsyncValue<Map<String, dynamic>> inventory;
  final AsyncValue<Map<String, dynamic>> crm;
  final AsyncValue<Map<String, dynamic>> reviews;
  final AsyncValue<Map<String, dynamic>> recommendations;
  final AsyncValue<Map<String, dynamic>> kitchen;

  const BiState({
    this.dashboard = const AsyncValue.loading(),
    this.sales = const AsyncValue.loading(),
    this.vendor = const AsyncValue.loading(),
    this.inventory = const AsyncValue.loading(),
    this.crm = const AsyncValue.loading(),
    this.reviews = const AsyncValue.loading(),
    this.recommendations = const AsyncValue.loading(),
    this.kitchen = const AsyncValue.loading(),
  });

  BiState copyWith({
    AsyncValue<Map<String, dynamic>>? dashboard,
    AsyncValue<Map<String, dynamic>>? sales,
    AsyncValue<Map<String, dynamic>>? vendor,
    AsyncValue<Map<String, dynamic>>? inventory,
    AsyncValue<Map<String, dynamic>>? crm,
    AsyncValue<Map<String, dynamic>>? reviews,
    AsyncValue<Map<String, dynamic>>? recommendations,
    AsyncValue<Map<String, dynamic>>? kitchen,
  }) {
    return BiState(
      dashboard: dashboard ?? this.dashboard,
      sales: sales ?? this.sales,
      vendor: vendor ?? this.vendor,
      inventory: inventory ?? this.inventory,
      crm: crm ?? this.crm,
      reviews: reviews ?? this.reviews,
      recommendations: recommendations ?? this.recommendations,
      kitchen: kitchen ?? this.kitchen,
    );
  }
}

class BiNotifier extends Notifier<BiState> {
  @override
  BiState build() {
    return const BiState();
  }

  Future<void> fetchAll() async {
    fetchDashboard();
    fetchSales();
    fetchVendor(1); // default vendor id
    fetchInventory();
    fetchCRM();
    fetchReviews();
    fetchRecommendations();
    fetchKitchen();
  }

  Future<void> fetchDashboard() async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getDashboardOverview();
      state = state.copyWith(dashboard: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(dashboard: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchSales({String? start, String? end}) async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getSalesAnalytics(start: start, end: end);
      state = state.copyWith(sales: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(sales: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchVendor(int vendorId, {String? start, String? end}) async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getVendorAnalytics(vendorId, start: start, end: end);
      state = state.copyWith(vendor: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(vendor: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchInventory() async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getInventoryAnalytics();
      state = state.copyWith(inventory: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(inventory: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchCRM() async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getCRMAnalytics();
      state = state.copyWith(crm: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(crm: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchReviews() async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getReviewAnalytics();
      state = state.copyWith(reviews: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(reviews: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchRecommendations() async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getRecommendationAnalytics();
      state = state.copyWith(recommendations: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(recommendations: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchKitchen({String? start, String? end}) async {
    final repo = ref.read(biRepositoryProvider);
    try {
      final data = await repo.getKitchenAnalytics(start: start, end: end);
      state = state.copyWith(kitchen: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(kitchen: AsyncValue.error(e, stack));
    }
  }
}

final biProvider = NotifierProvider<BiNotifier, BiState>(() {
  return BiNotifier();
});

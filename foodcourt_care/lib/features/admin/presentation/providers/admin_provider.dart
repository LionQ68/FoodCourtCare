import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../domain/models/admin_review.dart';
import '../../infrastructure/repositories/admin_repository_impl.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AdminRepositoryImpl(apiClient);
});

class AdminState {
  final AsyncValue<Map<String, dynamic>> stats;
  final AsyncValue<List<Map<String, dynamic>>> users;
  final AsyncValue<List<Map<String, dynamic>>> vendors;
  final AsyncValue<List<Map<String, dynamic>>> deletedVendors;
  final AsyncValue<List<Map<String, dynamic>>> orders;
  final AsyncValue<List<Map<String, dynamic>>> kitchenTickets;
  final AsyncValue<AdminReviews> reviews;
  final bool isLoading;
  final String? errorMessage;

  const AdminState({
    this.stats = const AsyncValue.loading(),
    this.users = const AsyncValue.loading(),
    this.vendors = const AsyncValue.loading(),
    this.deletedVendors = const AsyncValue.loading(),
    this.orders = const AsyncValue.loading(),
    this.kitchenTickets = const AsyncValue.loading(),
    this.reviews = const AsyncValue.loading(),
    this.isLoading = false,
    this.errorMessage,
  });

  AdminState copyWith({
    AsyncValue<Map<String, dynamic>>? stats,
    AsyncValue<List<Map<String, dynamic>>>? users,
    AsyncValue<List<Map<String, dynamic>>>? vendors,
    AsyncValue<List<Map<String, dynamic>>>? deletedVendors,
    AsyncValue<List<Map<String, dynamic>>>? orders,
    AsyncValue<List<Map<String, dynamic>>>? kitchenTickets,
    AsyncValue<AdminReviews>? reviews,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AdminState(
      stats: stats ?? this.stats,
      users: users ?? this.users,
      vendors: vendors ?? this.vendors,
      deletedVendors: deletedVendors ?? this.deletedVendors,
      orders: orders ?? this.orders,
      kitchenTickets: kitchenTickets ?? this.kitchenTickets,
      reviews: reviews ?? this.reviews,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class AdminNotifier extends Notifier<AdminState> {
  @override
  AdminState build() {
    return const AdminState();
  }

  Future<void> fetchAll() async {
    fetchStats();
    fetchUsers();
    fetchVendors();
    fetchOrders();
    fetchKitchenTickets();
  }

  Future<void> fetchStats({
    String approvalType = 'all',
    int approvalPage = 1,
    int approvalPerPage = 10,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      final data = await repo.getDashboardStats(
        approvalType: approvalType,
        approvalPage: approvalPage,
        approvalPerPage: approvalPerPage,
      );
      state = state.copyWith(stats: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(stats: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchUsers() async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      final list = await repo.getUsers();
      state = state.copyWith(users: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(users: AsyncValue.error(e, stack));
    }
  }

  Future<bool> saveUser(int id, Map<String, dynamic> data) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.updateUser(id, data);
      await fetchUsers();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> removeUser(int id) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.deleteUser(id);
      await fetchUsers();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchVendors() async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      final list = await repo.getVendors();
      state = state.copyWith(vendors: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(vendors: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchDeletedVendors() async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      final list = await repo.getDeletedVendors();
      state = state.copyWith(deletedVendors: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(deletedVendors: AsyncValue.error(e, stack));
    }
  }

  Future<bool> saveVendor(int id, Map<String, dynamic> data) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.updateVendor(id, data);
      await Future.wait([fetchVendors(), fetchStats()]);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> saveVendorStatus(
    int id,
    String status, {
    String? rejectionNote,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.updateVendorStatus(id, status, rejectionNote: rejectionNote);
      await Future.wait([fetchVendors(), fetchStats()]);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> removeVendor(int id) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.deleteVendor(id);
      await Future.wait([fetchVendors(), fetchDeletedVendors(), fetchStats()]);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> restoreVendor(int id) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.restoreVendor(id);
      await Future.wait([fetchVendors(), fetchDeletedVendors(), fetchStats()]);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchOrders() async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      final list = await repo.getAdminOrders();
      state = state.copyWith(orders: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(orders: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchKitchenTickets() async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      final list = await repo.getKitchenTickets();
      state = state.copyWith(kitchenTickets: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(kitchenTickets: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchReviews() async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(reviews: const AsyncValue.loading());
    try {
      final data = await repo.getReviews();
      state = state.copyWith(reviews: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(reviews: AsyncValue.error(e, stack));
    }
  }

  Future<bool> moderateReview(int id, String status, {String? note}) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.moderateReview(id, status, note: note);
      await fetchReviews();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteReview(int id) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.deleteReview(id);
      await fetchReviews();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> restoreReview(int id) async {
    final repo = ref.read(adminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.restoreReview(id);
      await fetchReviews();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final adminProvider = NotifierProvider<AdminNotifier, AdminState>(() {
  return AdminNotifier();
});

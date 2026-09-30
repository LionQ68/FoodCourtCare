import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/order_model.dart';
import '../../domain/repositories/order_repository.dart';
import '../../infrastructure/repositories/order_repository_impl.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OrderRepositoryImpl(apiClient);
});

class OrdersState {
  final AsyncValue<List<OrderModel>> activeOrders;
  final AsyncValue<List<OrderModel>> historyOrders;
  final AsyncValue<OrderModel?> selectedOrder;
  final AsyncValue<List<Map<String, dynamic>>> timeline;
  final bool isLoading;
  final String? errorMessage;

  const OrdersState({
    this.activeOrders = const AsyncValue.loading(),
    this.historyOrders = const AsyncValue.loading(),
    this.selectedOrder = const AsyncValue.data(null),
    this.timeline = const AsyncValue.loading(),
    this.isLoading = false,
    this.errorMessage,
  });

  OrdersState copyWith({
    AsyncValue<List<OrderModel>>? activeOrders,
    AsyncValue<List<OrderModel>>? historyOrders,
    AsyncValue<OrderModel?>? selectedOrder,
    AsyncValue<List<Map<String, dynamic>>>? timeline,
    bool? isLoading,
    String? errorMessage,
  }) {
    return OrdersState(
      activeOrders: activeOrders ?? this.activeOrders,
      historyOrders: historyOrders ?? this.historyOrders,
      selectedOrder: selectedOrder ?? this.selectedOrder,
      timeline: timeline ?? this.timeline,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class OrdersNotifier extends Notifier<OrdersState> {
  @override
  OrdersState build() {
    Future.microtask(() {
      fetchActiveOrders();
      fetchHistoryOrders();
    });
    return const OrdersState();
  }

  Future<void> fetchActiveOrders() async {
    final repository = ref.read(orderRepositoryProvider);
    try {
      final list = await repository.getOrders();
      state = state.copyWith(activeOrders: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(activeOrders: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchHistoryOrders() async {
    final repository = ref.read(orderRepositoryProvider);
    try {
      final list = await repository.getHistory();
      state = state.copyWith(historyOrders: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(historyOrders: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchOrderDetail(int id) async {
    final repository = ref.read(orderRepositoryProvider);
    state = state.copyWith(
      selectedOrder: const AsyncValue.loading(),
      timeline: const AsyncValue.loading(),
    );
    try {
      final order = await repository.getOrderDetail(id);
      final list = await repository.getOrderTimeline(id);
      state = state.copyWith(
        selectedOrder: AsyncValue.data(order),
        timeline: AsyncValue.data(list),
      );
    } catch (e, stack) {
      state = state.copyWith(
        selectedOrder: AsyncValue.error(e, stack),
        timeline: AsyncValue.error(e, stack),
      );
    }
  }

  Future<void> pollOrderDetail(int id) async {
    final repository = ref.read(orderRepositoryProvider);
    try {
      final order = await repository.getOrderDetail(id);
      final list = await repository.getOrderTimeline(id);
      state = state.copyWith(
        selectedOrder: AsyncValue.data(order),
        timeline: AsyncValue.data(list),
      );
    } catch (_) {
      // Keep previous state silently on transient network errors
    }
  }

  Future<bool> cancel(int id) async {
    final repository = ref.read(orderRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repository.cancelOrder(id);
      await fetchActiveOrders();
      await fetchOrderDetail(id);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> reorderOrder(int id) async {
    final repository = ref.read(orderRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repository.reorder(id);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> saveReview({
    required int orderId,
    required int rating,
    String? comment,
    int? reviewId,
  }) async {
    final repository = ref.read(orderRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      if (reviewId == null) {
        await repository.createReview(orderId, rating, comment);
      } else {
        await repository.updateReview(reviewId, rating, comment);
      }
      await Future.wait([fetchOrderDetail(orderId), fetchHistoryOrders()]);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteReview({
    required int orderId,
    required int reviewId,
  }) async {
    final repository = ref.read(orderRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repository.deleteReview(reviewId);
      await Future.wait([fetchOrderDetail(orderId), fetchHistoryOrders()]);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final ordersProvider = NotifierProvider<OrdersNotifier, OrdersState>(() {
  return OrdersNotifier();
});

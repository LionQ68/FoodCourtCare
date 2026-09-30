import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import 'checkout_provider.dart';

class PaymentState {
  final Map<String, dynamic>? paymentIntent;
  final String status; // initial, pending, paid, failed, cancelled
  final String method; // promptpay, card
  final bool isLoading;
  final String? error;

  const PaymentState({
    this.paymentIntent,
    this.status = 'initial',
    this.method = 'counter',
    this.isLoading = false,
    this.error,
  });

  PaymentState copyWith({
    Map<String, dynamic>? paymentIntent,
    String? status,
    String? method,
    bool? isLoading,
    String? error,
    bool clearPayment = false,
  }) {
    return PaymentState(
      paymentIntent: clearPayment
          ? null
          : (paymentIntent ?? this.paymentIntent),
      status: status ?? this.status,
      method: method ?? this.method,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PaymentNotifier extends Notifier<PaymentState> {
  Timer? _pollingTimer;
  int _generation = 0;

  @override
  PaymentState build() {
    _generation++;
    ref.onDispose(() {
      _generation++;
      _pollingTimer?.cancel();
    });
    return const PaymentState();
  }

  void selectMethod(String newMethod) {
    state = state.copyWith(method: newMethod);
  }

  Future<bool> initiatePayment(String checkoutSessionUuid) async {
    state = state.copyWith(isLoading: true, status: 'pending', error: null);
    final repo = ref.read(checkoutRepositoryProvider);
    try {
      final intent = await repo.createPaymentIntent(
        checkoutSessionUuid,
        provider: state.method,
      );
      state = state.copyWith(
        paymentIntent: intent,
        status: intent['status'] as String? ?? 'pending',
        isLoading: false,
      );

      final paymentId = intent['id'] as int? ?? 0;
      if (state.method == 'promptpay') {
        startPolling(paymentId);
      }
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        status: 'failed',
        error: e.toString(),
      );
      return false;
    }
  }

  void startPolling(int paymentId) {
    _pollingTimer?.cancel();
    final repo = ref.read(checkoutRepositoryProvider);
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      try {
        final data = await repo.pollPaymentStatus(paymentId);
        final currentStatus = data['status'] as String? ?? 'pending';
        state = state.copyWith(status: currentStatus);

        if (currentStatus == 'paid' ||
            currentStatus == 'failed' ||
            currentStatus == 'cancelled') {
          timer.cancel();
          if (currentStatus == 'paid') _refreshCartAfterPayment();
        }
      } catch (err) {
        timer.cancel();
        state = state.copyWith(error: err.toString());
      }
    });
  }

  Future<bool> confirmMockPayment() async {
    final intent = state.paymentIntent;
    if (intent == null) return false;
    final paymentId = intent['id'] as int? ?? 0;

    state = state.copyWith(isLoading: true, error: null);
    final repo = ref.read(checkoutRepositoryProvider);
    try {
      await repo.confirmPaymentMock(paymentId);
      // Immediately verify status after mock callback
      final verifyData = await repo.pollPaymentStatus(paymentId);
      final finalStatus = verifyData['status'] as String? ?? 'paid';

      state = state.copyWith(status: finalStatus, isLoading: false);
      _pollingTimer?.cancel();
      if (finalStatus == 'paid') _refreshCartAfterPayment();
      return finalStatus == 'paid';
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> uploadSlip(
    int paymentId,
    List<int> bytes,
    String filename,
  ) async {
    final generation = _generation;
    state = state.copyWith(isLoading: true, error: null);
    final repo = ref.read(checkoutRepositoryProvider);
    try {
      final updated = await repo.uploadPaymentSlip(paymentId, bytes, filename);
      if (generation != _generation) return false;
      final currentIntent = Map<String, dynamic>.from(
        state.paymentIntent ?? const <String, dynamic>{},
      );
      final payments = (currentIntent['payments'] as List? ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .map((item) => item['id'] == paymentId ? updated : item)
          .toList();
      currentIntent['payments'] = payments;
      final allPaid =
          payments.isNotEmpty &&
          payments.every((item) => item['status'] == 'paid');
      currentIntent['status'] = allPaid ? 'paid' : 'pending';
      if (allPaid) {
        currentIntent['order_ids'] = payments
            .expand((item) => item['order_ids'] as List? ?? const [])
            .toList();
        currentIntent['order_id'] = payments
            .map((item) => item['order_id'])
            .firstWhere((id) => id != null, orElse: () => 0);
        _refreshCartAfterPayment();
      }

      state = state.copyWith(
        paymentIntent: currentIntent,
        status: allPaid ? 'paid' : 'pending',
        isLoading: false,
      );
      _pollingTimer?.cancel();
      if (!allPaid) {
        _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
          if (generation == _generation) refreshTransferPayments();
        });
      }
      return updated['status'] == 'paid' ||
          updated['review']?['status'] == 'pending';
    } catch (e) {
      if (generation != _generation) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  void reset() {
    _generation++;
    _pollingTimer?.cancel();
    state = const PaymentState();
  }

  Future<void> refreshTransferPayments() async {
    final generation = _generation;
    final intent = state.paymentIntent;
    if (intent == null || state.isLoading) return;
    state = state.copyWith(isLoading: true);
    try {
      final repo = ref.read(checkoutRepositoryProvider);
      final payments = <Map<String, dynamic>>[];
      for (final item in intent['payments'] as List? ?? []) {
        payments.add(await repo.pollPaymentStatus(item['id'] as int));
      }
      if (generation != _generation ||
          !identical(state.paymentIntent, intent)) {
        return;
      }
      final allPaid =
          payments.isNotEmpty && payments.every((p) => p['status'] == 'paid');
      final updated = Map<String, dynamic>.from(intent)
        ..['payments'] = payments
        ..['status'] = allPaid ? 'paid' : 'pending';
      if (allPaid) {
        updated['order_id'] = payments.first['order_id'];
        updated['order_ids'] = payments
            .expand((item) => item['order_ids'] as List? ?? const [])
            .toList();
      }
      if (allPaid) {
        _pollingTimer?.cancel();
        _refreshCartAfterPayment();
      }
      state = state.copyWith(
        paymentIntent: updated,
        status: allPaid ? 'paid' : 'pending',
        isLoading: false,
      );
    } catch (e) {
      if (generation == _generation && identical(state.paymentIntent, intent)) {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
    }
  }

  void _refreshCartAfterPayment() {
    ref.invalidate(cartProvider);
  }
}

final paymentProvider = NotifierProvider<PaymentNotifier, PaymentState>(() {
  return PaymentNotifier();
});

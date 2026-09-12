import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/checkout_session.dart';
import '../../domain/repositories/checkout_repository.dart';
import '../../infrastructure/repositories/checkout_repository_impl.dart';

final checkoutRepositoryProvider = Provider<CheckoutRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CheckoutRepositoryImpl(apiClient);
});

class CheckoutState {
  final CheckoutSession? activeSession;
  final Map<String, dynamic>? paymentIntent;
  final String? paymentStatus; // pending, paid, failed, refunded
  final bool isLoading;
  final String? errorMessage;

  const CheckoutState({
    this.activeSession,
    this.paymentIntent,
    this.paymentStatus,
    this.isLoading = false,
    this.errorMessage,
  });

  CheckoutState copyWith({
    CheckoutSession? activeSession,
    Map<String, dynamic>? paymentIntent,
    String? paymentStatus,
    bool? isLoading,
    String? errorMessage,
    bool clearActiveSession = false,
    bool clearPayment = false,
  }) {
    return CheckoutState(
      activeSession: clearActiveSession ? null : (activeSession ?? this.activeSession),
      paymentIntent: clearPayment ? null : (paymentIntent ?? this.paymentIntent),
      paymentStatus: clearPayment ? null : (paymentStatus ?? this.paymentStatus),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class CheckoutNotifier extends Notifier<CheckoutState> {
  Timer? _pollingTimer;

  @override
  CheckoutState build() {
    ref.onDispose(() {
      _pollingTimer?.cancel();
    });
    return const CheckoutState();
  }

  Future<bool> startCheckout() async {
    final repository = ref.read(checkoutRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final session = await repository.createSession();
      state = state.copyWith(activeSession: session, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> cancelCheckout() async {
    if (state.activeSession == null) return;
    final repository = ref.read(checkoutRepositoryProvider);
    state = state.copyWith(isLoading: true);
    try {
      await repository.cancelSession(state.activeSession!.uuid);
      state = state.copyWith(clearActiveSession: true, clearPayment: true, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> initiatePayment() async {
    if (state.activeSession == null) return false;
    final repository = ref.read(checkoutRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final intent = await repository.createPaymentIntent(state.activeSession!.uuid);
      state = state.copyWith(
        paymentIntent: intent,
        paymentStatus: intent['status'] as String? ?? 'pending',
      );

      final paymentId = intent['id'] as int? ?? 0;

      // In developer mockup/demo mode: trigger mock confirm immediately so polling works instantly!
      await repository.confirmPaymentMock(paymentId);

      // Start Polling status
      final completer = Completer<bool>();
      _pollingTimer?.cancel();
      _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
        try {
          final statusData = await repository.pollPaymentStatus(paymentId);
          final currentStatus = statusData['status'] as String? ?? 'pending';
          
          state = state.copyWith(paymentStatus: currentStatus);

          if (currentStatus == 'paid') {
            timer.cancel();
            state = state.copyWith(isLoading: false);
            completer.complete(true);
          } else if (currentStatus == 'failed' || currentStatus == 'cancelled') {
            timer.cancel();
            state = state.copyWith(isLoading: false, errorMessage: 'การชำระเงินล้มเหลวหรือถูกยกเลิก');
            completer.complete(false);
          }
        } catch (err) {
          timer.cancel();
          state = state.copyWith(isLoading: false, errorMessage: err.toString());
          completer.complete(false);
        }
      });

      return completer.future;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  void clearSession() {
    _pollingTimer?.cancel();
    state = const CheckoutState();
  }
}

final checkoutProvider = NotifierProvider<CheckoutNotifier, CheckoutState>(() {
  return CheckoutNotifier();
});

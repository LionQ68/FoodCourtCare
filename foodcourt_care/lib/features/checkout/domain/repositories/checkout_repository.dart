import '../models/checkout_session.dart';

abstract class CheckoutRepository {
  Future<CheckoutSession> createSession();
  Future<CheckoutSession> getSession(String uuid);
  Future<void> cancelSession(String uuid);
  Future<Map<String, dynamic>> createPaymentIntent(
    String uuid, {
    String provider = 'bank_transfer',
  });
  Future<Map<String, dynamic>> pollPaymentStatus(int paymentId);
  Future<void> confirmPaymentMock(int paymentId);
  Future<Map<String, dynamic>> uploadPaymentSlip(
    int paymentId,
    List<int> bytes,
    String filename,
  );
}

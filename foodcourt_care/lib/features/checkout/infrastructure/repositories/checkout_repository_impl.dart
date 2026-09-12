import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/checkout_session.dart';
import '../../domain/repositories/checkout_repository.dart';

class CheckoutRepositoryImpl implements CheckoutRepository {
  final ApiClient _apiClient;

  CheckoutRepositoryImpl(this._apiClient);

  @override
  Future<CheckoutSession> createSession() async {
    try {
      final response = await _apiClient.dio.post('/checkout');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return CheckoutSession.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception('Failed to initialize checkout session');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<CheckoutSession> getSession(String uuid) async {
    try {
      final response = await _apiClient.dio.get('/checkout/$uuid');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return CheckoutSession.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception('Failed to load checkout details');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> cancelSession(String uuid) async {
    try {
      await _apiClient.dio.delete('/checkout/$uuid');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> createPaymentIntent(
    String uuid, {
    String provider = 'bank_transfer',
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/payments/create',
        data: {'checkout_session_uuid': uuid, 'provider': provider},
      );
      final data = response.data as Map<String, dynamic>;
      // This will return the created Payment model snapshot. E.g.:
      // { "success": true, "data": { "id": 1, "status": "pending", "amount": 140.00 } }
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      throw Exception(data['message'] ?? 'Failed to initiate payment intent');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> pollPaymentStatus(int paymentId) async {
    try {
      final response = await _apiClient.dio.get('/payments/$paymentId');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      throw Exception('Failed to fetch payment status');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> confirmPaymentMock(int paymentId) async {
    try {
      await _apiClient.dio.post(
        '/payments/callback',
        data: {'payment_id': paymentId, 'status': 'paid'},
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> uploadPaymentSlip(
    int paymentId,
    List<int> bytes,
    String filename,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '/payments/$paymentId/slip',
        data: FormData.fromMap({
          'slip': MultipartFile.fromBytes(bytes, filename: filename),
        }),
        options: Options(contentType: 'multipart/form-data'),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['data'] is Map) {
        return Map<String, dynamic>.from(data['data'] as Map);
      }
      throw Exception(data['message'] ?? 'ไม่สามารถตรวจสอบสลิปได้');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

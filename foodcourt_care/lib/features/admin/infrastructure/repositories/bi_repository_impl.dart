import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/repositories/bi_repository.dart';

class BiRepositoryImpl implements BiRepository {
  final ApiClient _apiClient;

  BiRepositoryImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> getDashboardOverview() async {
    try {
      final response = await _apiClient.dio.get('/analytics/dashboard');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getSalesAnalytics({String? start, String? end}) async {
    try {
      final response = await _apiClient.dio.get('/analytics/sales', queryParameters: {
        'start_date': ?start,
        'end_date': ?end,
      });
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getVendorAnalytics(int vendorId, {String? start, String? end}) async {
    try {
      final response = await _apiClient.dio.get('/analytics/vendors', queryParameters: {
        'vendor_id': vendorId,
        'start_date': ?start,
        'end_date': ?end,
      });
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getInventoryAnalytics() async {
    try {
      final response = await _apiClient.dio.get('/analytics/inventory');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getCRMAnalytics() async {
    try {
      final response = await _apiClient.dio.get('/analytics/crm');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getReviewAnalytics() async {
    try {
      final response = await _apiClient.dio.get('/analytics/reviews');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getRecommendationAnalytics() async {
    try {
      final response = await _apiClient.dio.get('/analytics/recommendations');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getKitchenAnalytics({String? start, String? end}) async {
    try {
      final response = await _apiClient.dio.get('/analytics/kitchen', queryParameters: {
        'start_date': ?start,
        'end_date': ?end,
      });
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

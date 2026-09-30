import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../domain/models/admin_review.dart';

class AdminRepositoryImpl implements AdminRepository {
  final ApiClient _apiClient;

  AdminRepositoryImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> getDashboardStats({
    String approvalType = 'all',
    int approvalPage = 1,
    int approvalPerPage = 10,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/admin/dashboard',
        queryParameters: {
          'approval_type': approvalType,
          'approval_page': approvalPage,
          'approval_per_page': approvalPerPage,
        },
      );
      // Already returns direct JSON from AdminController@dashboard
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getUsers() async {
    try {
      final response = await _apiClient.dio.get('/admin/users');
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('data')) {
        final list = data['data'] as List;
        return list.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> updateUser(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _apiClient.dio.put('/admin/users/$id', data: data);
      final resData = response.data as Map<String, dynamic>;
      if (resData.containsKey('data')) {
        return resData['data'] as Map<String, dynamic>;
      }
      return resData;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteUser(int id) async {
    try {
      await _apiClient.dio.delete('/admin/users/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getVendors() async {
    try {
      final response = await _apiClient.dio.get('/admin/vendors');
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('data')) {
        final list = data['data'] as List;
        return list.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getDeletedVendors() async {
    try {
      final response = await _apiClient.dio.get('/admin/vendors/trash');
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('data')) {
        final list = data['data'] as List;
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> updateVendor(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _apiClient.dio.put(
        '/admin/vendors/$id',
        data: data,
      );
      final resData = response.data as Map<String, dynamic>;
      if (resData.containsKey('data')) {
        return resData['data'] as Map<String, dynamic>;
      }
      return resData;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> updateVendorStatus(
    int id,
    String status, {
    String? rejectionNote,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '/admin/vendors/$id/status',
        data: {'status': status, 'rejection_note': rejectionNote},
      );
      final resData = response.data as Map<String, dynamic>;
      if (resData.containsKey('data')) {
        return resData['data'] as Map<String, dynamic>;
      }
      return resData;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteVendor(int id) async {
    try {
      await _apiClient.dio.delete('/admin/vendors/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> restoreVendor(int id) async {
    try {
      await _apiClient.dio.patch('/admin/vendors/$id/restore');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getAdminOrders() async {
    try {
      final response = await _apiClient.dio.get('/admin/orders');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        final list = data['data'] as List;
        return list.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getKitchenTickets() async {
    try {
      final response = await _apiClient.dio.get('/admin/kitchen/tickets');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        final list = data['data'] as List;
        return list.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<AdminReviews> getReviews() async {
    try {
      final response = await _apiClient.dio.get('/admin/reviews');
      return AdminReviews.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> moderateReview(int id, String status, {String? note}) async {
    try {
      await _apiClient.dio.patch(
        '/admin/reviews/$id/moderation',
        data: {'status': status, 'note': note},
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteReview(int id) async {
    try {
      await _apiClient.dio.delete('/admin/reviews/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> restoreReview(int id) async {
    try {
      await _apiClient.dio.patch('/admin/reviews/$id/restore');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

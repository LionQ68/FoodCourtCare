import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/repositories/vendor_admin_repository.dart';
import '../../domain/models/vendor_profile.dart';
import '../../domain/models/vendor.dart';

List<Map<String, dynamic>> mergeVendorOrderLists(
  List<Map<String, dynamic>> active,
  List<Map<String, dynamic>> history,
) {
  final seen = <String>{};
  return [...active, ...history].where((order) {
    final id = order['id']?.toString();
    return id == null || seen.add(id);
  }).toList();
}

class VendorAdminRepositoryImpl implements VendorAdminRepository {
  final ApiClient _apiClient;

  VendorAdminRepositoryImpl(this._apiClient);

  List<Map<String, dynamic>> _parseList(dynamic data) {
    if (data == null) return [];
    if (data is List) {
      return data.map((e) => e as Map<String, dynamic>).toList();
    }
    if (data is Map) {
      if (data['data'] != null) {
        return _parseList(data['data']);
      }
    }
    return [];
  }

  Map<String, dynamic> _parseObject(dynamic data) {
    if (data is Map<String, dynamic>) {
      final nested = data['data'];
      return nested is Map<String, dynamic> ? nested : data;
    }
    throw Exception('Invalid API response');
  }

  @override
  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final response = await _apiClient.dio.get('/vendor/analytics');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
        return data;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getLiveOrders() async {
    try {
      final responses = await Future.wait([
        _apiClient.dio.get('/vendor/orders'),
        _apiClient.dio.get('/vendor/orders/history'),
      ]);
      return mergeVendorOrderLists(
        _parseList(responses[0].data),
        _parseList(responses[1].data),
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getKitchenTickets() async {
    try {
      final response = await _apiClient.dio.get('/vendor/kitchen');
      return _parseList(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> updateOrderStatus(int orderId, String action) async {
    try {
      await _apiClient.dio.patch('/vendor/orders/$orderId/$action');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> getOrderPaymentProof(int orderId) async {
    try {
      final response = await _apiClient.dio.get(
        '/vendor/orders/$orderId/payment-proof',
      );
      return _parseObject(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<int>> getOrderPaymentSlip(int orderId) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        '/vendor/orders/$orderId/payment-slip',
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data ?? const [];
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> approveCounterPayment(int orderId) async {
    try {
      await _apiClient.dio.patch('/vendor/orders/$orderId/approve-payment');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<VendorReviews> getReviews() async {
    try {
      final response = await _apiClient.dio.get('/vendor/reviews');
      return VendorReviews.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> saveReviewResponse(int reviewId, String response) async {
    try {
      await _apiClient.dio.put(
        '/vendor/reviews/$reviewId/response',
        data: {'vendor_reply': response},
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteReviewResponse(int reviewId) async {
    try {
      await _apiClient.dio.delete('/vendor/reviews/$reviewId/response');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getMenus() async {
    try {
      final response = await _apiClient.dio.get('/vendor/menus');
      return _parseList(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getDeletedMenus() async {
    try {
      final response = await _apiClient.dio.get('/vendor/menus/trash');
      return _parseList(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> createMenu(Map<String, dynamic> data) async {
    try {
      dynamic requestData = data;
      final hasFile = data.values.any((v) => v is MultipartFile);
      if (hasFile) {
        requestData = FormData.fromMap({
          for (final entry in data.entries)
            entry.key: entry.value is bool
                ? (entry.value == true ? 1 : 0)
                : entry.value,
        });
      }

      final response = await _apiClient.dio.post(
        '/vendor/menus',
        data: requestData,
      );
      return _parseObject(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> updateMenu(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      dynamic requestData = data;
      final hasFile = data.values.any((v) => v is MultipartFile);
      if (hasFile) {
        // Spoof PUT method because PHP's multipart/form-data doesn't support PUT
        requestData = FormData.fromMap({
          for (final entry in data.entries)
            entry.key: entry.value is bool
                ? (entry.value == true ? 1 : 0)
                : entry.value,
          '_method': 'PUT',
        });
      }

      final response = hasFile
          ? await _apiClient.dio.post('/vendor/menus/$id', data: requestData)
          : await _apiClient.dio.put('/vendor/menus/$id', data: requestData);

      return _parseObject(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteMenu(int id) async {
    try {
      await _apiClient.dio.delete('/vendor/menus/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> restoreMenu(int id) async {
    try {
      await _apiClient.dio.patch('/vendor/menus/$id/restore');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getOptionGroups() async {
    try {
      final response = await _apiClient.dio.get('/vendor/option-groups');
      return _parseList(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> createOptionGroup(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '/vendor/option-groups',
        data: data,
      );
      final resData = response.data as Map<String, dynamic>;
      if (resData['success'] == true && resData['data'] != null) {
        return resData['data'] as Map<String, dynamic>;
      }
      throw Exception('Failed to create option group');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> updateOptionGroup(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _apiClient.dio.put(
        '/vendor/option-groups/$id',
        data: data,
      );
      final resData = response.data as Map<String, dynamic>;
      if (resData['success'] == true && resData['data'] != null) {
        return resData['data'] as Map<String, dynamic>;
      }
      throw Exception('Failed to update option group');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteOptionGroup(int id) async {
    try {
      await _apiClient.dio.delete('/vendor/option-groups/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> createOption(Map<String, dynamic> data) async {
    try {
      final response = await _apiClient.dio.post('/vendor/options', data: data);
      final resData = response.data as Map<String, dynamic>;
      if (resData['success'] == true && resData['data'] != null) {
        return resData['data'] as Map<String, dynamic>;
      }
      throw Exception('Failed to create option');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> updateOption(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _apiClient.dio.put(
        '/vendor/options/$id',
        data: data,
      );
      final resData = response.data as Map<String, dynamic>;
      if (resData['success'] == true && resData['data'] != null) {
        return resData['data'] as Map<String, dynamic>;
      }
      throw Exception('Failed to update option');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteOption(int id) async {
    try {
      await _apiClient.dio.delete('/vendor/options/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<VendorProfile> getProfile() async {
    try {
      final response = await _apiClient.dio.get('/vendor/profile');
      final resData = response.data as Map<String, dynamic>;
      if (resData['success'] == true && resData['data'] != null) {
        return VendorProfile.fromJson(resData['data'] as Map<String, dynamic>);
      }
      throw Exception('Profile data is missing');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<VendorProfile> updateProfile(Map<String, dynamic> data) async {
    try {
      dynamic requestData = data;
      final hasFile = data.values.any((v) => v is MultipartFile);
      if (hasFile) {
        final payload = Map<String, dynamic>.from(data)..['_method'] = 'PUT';
        requestData = FormData.fromMap(payload);
      }

      final response = hasFile
          ? await _apiClient.dio.post(
              '/vendor/profile',
              data: requestData,
              options: Options(extra: {'max_retries': 0}),
            )
          : await _apiClient.dio.put('/vendor/profile', data: requestData);

      final resData = response.data as Map<String, dynamic>;
      if (resData['success'] == true && resData['data'] != null) {
        return VendorProfile.fromJson(resData['data'] as Map<String, dynamic>);
      }
      throw Exception('Failed to update vendor profile');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> searchIngredients(String query) async {
    try {
      final response = await _apiClient.dio.get(
        '/vendor/ingredients/search',
        queryParameters: {'q': query},
      );
      return _parseList(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> previewRecipeNutrition(
    Map<String, dynamic> recipe,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '/vendor/recipes/preview-nutrition',
        data: recipe,
      );
      final resData = response.data as Map<String, dynamic>;
      if (resData['success'] == true && resData['data'] != null) {
        return resData['data'] as Map<String, dynamic>;
      }
      throw Exception('Failed to preview recipe nutrition');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>> suggestRecipeIngredients(
    Map<String, dynamic> request,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '/vendor/recipes/suggest-ingredients',
        data: request,
      );
      return _parseObject(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> recordRecipeSuggestionFeedback(
    Map<String, dynamic> request,
  ) async {
    try {
      await _apiClient.dio.post(
        '/vendor/recipes/suggestion-feedback',
        data: request,
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getRecipesForFood(int foodId) async {
    try {
      final response = await _apiClient.dio.get(
        '/vendor/recipes',
        queryParameters: {'food_id': foodId},
      );
      return _parseList(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

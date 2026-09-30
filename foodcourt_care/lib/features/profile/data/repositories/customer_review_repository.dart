import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../domain/models/customer_review.dart';

class CustomerReviewRepository {
  final ApiClient _apiClient;

  CustomerReviewRepository(this._apiClient);

  Future<List<CustomerReview>> getReviews() async {
    try {
      final response = await _apiClient.dio.get(
        '/reviews',
        queryParameters: {'per_page': 50},
      );
      final payload = Map<String, dynamic>.from(response.data as Map);
      final rows = payload['data'] as List? ?? const [];
      return rows
          .whereType<Map>()
          .map((row) => CustomerReview.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    } on DioException catch (error) {
      throw Exception(_apiClient.handleDioError(error));
    }
  }

  Future<void> updateReview({
    required int reviewId,
    required int rating,
    String? comment,
  }) async {
    try {
      await _apiClient.dio.put(
        '/reviews/$reviewId',
        data: {'rating': rating, 'comment': comment},
      );
    } on DioException catch (error) {
      throw Exception(_apiClient.handleDioError(error));
    }
  }

  Future<void> deleteReview(int reviewId) async {
    try {
      await _apiClient.dio.delete('/reviews/$reviewId');
    } on DioException catch (error) {
      throw Exception(_apiClient.handleDioError(error));
    }
  }
}

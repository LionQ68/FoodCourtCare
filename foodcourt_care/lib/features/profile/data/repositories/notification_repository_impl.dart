import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../../../features/notifications/domain/models/notification_model.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final ApiClient _apiClient;

  NotificationRepositoryImpl(this._apiClient);

  @override
  Future<List<NotificationModel>> getNotifications() async {
    try {
      final response = await _apiClient.dio.get('/notifications');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        final list = data['data'] as List;
        return list.map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
      }
      throw Exception('Failed to load notifications');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> markAsRead(int id) async {
    try {
      await _apiClient.dio.put('/notifications/$id/read');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

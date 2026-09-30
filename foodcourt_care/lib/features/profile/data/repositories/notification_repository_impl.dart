import '../../../../core/api/api_client.dart';
import '../../../notifications/domain/models/notification_model.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final ApiClient _apiClient;
  NotificationRepositoryImpl(this._apiClient);

  @override
  Future<NotificationPage> getPage({int page = 1, bool unread = false}) async {
    final response = await _apiClient.dio.get(
      '/notifications',
      queryParameters: {'page': page, 'unread': unread ? 1 : 0},
    );
    final json = Map<String, dynamic>.from(response.data);
    final items = (json['data'] as List)
        .map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return NotificationPage(
      items,
      json['links']?['next'] != null,
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<int> unreadCount() async {
    final response = await _apiClient.dio.get('/notifications/unread-count');
    return (response.data['unread_count'] as num).toInt();
  }

  @override
  Future<void> markAsRead(int id) async {
    await _apiClient.dio.put('/notifications/$id/read');
  }

  @override
  Future<void> markAllRead() async {
    await _apiClient.dio.put('/notifications/read-all');
  }
}

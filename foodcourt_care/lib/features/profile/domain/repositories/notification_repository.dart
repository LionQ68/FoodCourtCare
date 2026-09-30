import '../../../notifications/domain/models/notification_model.dart';

class NotificationPage {
  final List<NotificationModel> items;
  final bool hasMore;
  final int unreadCount;

  const NotificationPage(this.items, this.hasMore, {this.unreadCount = 0});
}

abstract class NotificationRepository {
  Future<NotificationPage> getPage({int page = 1, bool unread = false});
  Future<int> unreadCount();
  Future<void> markAsRead(int id);
  Future<void> markAllRead();
}

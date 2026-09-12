import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../features/notifications/domain/models/notification_model.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../data/repositories/notification_repository_impl.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return NotificationRepositoryImpl(apiClient);
});

class NotificationNotifier extends Notifier<AsyncValue<List<NotificationModel>>> {
  @override
  AsyncValue<List<NotificationModel>> build() {
    Future.microtask(() {
      fetchNotifications();
    });
    return const AsyncValue.loading();
  }

  Future<void> fetchNotifications() async {
    final repository = ref.read(notificationRepositoryProvider);
    try {
      final list = await repository.getNotifications();
      state = AsyncValue.data(list);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> markRead(int id) async {
    final repository = ref.read(notificationRepositoryProvider);
    final currentList = state.value;
    if (currentList == null) return;

    // Optimistic UI update
    final updatedList = currentList.map((item) {
      if (item.id == id) {
        return NotificationModel(
          id: item.id,
          title: item.title,
          body: item.body,
          type: item.type,
          isRead: true,
          createdAt: item.createdAt,
        );
      }
      return item;
    }).toList();

    state = AsyncValue.data(updatedList);

    try {
      await repository.markAsRead(id);
    } catch (_) {
      // Revert if error (reload)
      await fetchNotifications();
    }
  }
}

final notificationsProvider = NotifierProvider<NotificationNotifier, AsyncValue<List<NotificationModel>>>(() {
  return NotificationNotifier();
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifsAsync = ref.watch(notificationsProvider);
  return notifsAsync.maybeWhen(
    data: (list) => list.where((item) => !item.isRead).length,
    orElse: () => 0,
  );
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/domain/models/notification_model.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../data/repositories/notification_repository_impl.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepositoryImpl(ref.watch(apiClientProvider)),
);

class UnreadNotificationsCountNotifier extends Notifier<AsyncValue<int>> {
  int _generation = 0;

  @override
  AsyncValue<int> build() {
    final user = ref.watch(authProvider);
    final generation = ++_generation;
    ref.onDispose(() => _generation++);
    if (user == null) return const AsyncData(0);
    Future.microtask(() {
      if (generation == _generation) refresh();
    });
    return const AsyncLoading();
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    try {
      final count = await ref
          .read(notificationRepositoryProvider)
          .unreadCount();
      if (generation == _generation) state = AsyncData(count);
    } catch (error, stackTrace) {
      if (generation == _generation) state = AsyncError(error, stackTrace);
    }
  }

  void setCount(int count) {
    _generation++;
    state = AsyncData(count < 0 ? 0 : count);
  }
}

final unreadNotificationsCountProvider =
    NotifierProvider<UnreadNotificationsCountNotifier, AsyncValue<int>>(
      UnreadNotificationsCountNotifier.new,
    );

class NotificationNotifier
    extends Notifier<AsyncValue<List<NotificationModel>>> {
  int _generation = 0;
  int _page = 1;
  bool unreadOnly = false;
  bool hasMore = false;
  bool _loadingMore = false;

  @override
  AsyncValue<List<NotificationModel>> build() {
    final user = ref.watch(authProvider);
    final generation = ++_generation;
    ref.onDispose(() {
      _generation++;
    });
    unreadOnly = false;
    hasMore = false;
    if (user == null) return const AsyncData([]);
    Future.microtask(() {
      if (generation == _generation) fetchNotifications();
    });
    return const AsyncLoading();
  }

  Future<void> fetchNotifications({bool? unread}) async {
    if (unread != null) unreadOnly = unread;
    final generation = ++_generation;
    _loadingMore = false;
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(notificationRepositoryProvider)
          .getPage(unread: unreadOnly);
      if (generation != _generation) return;
      _page = 1;
      hasMore = result.hasMore;
      state = AsyncData(result.items);
      ref
          .read(unreadNotificationsCountProvider.notifier)
          .setCount(result.unreadCount);
    } catch (e, s) {
      if (generation == _generation) state = AsyncError(e, s);
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || _loadingMore) return;
    _loadingMore = true;
    final generation = _generation;
    try {
      final result = await ref
          .read(notificationRepositoryProvider)
          .getPage(page: _page + 1, unread: unreadOnly);
      if (generation != _generation) return;
      _page++;
      hasMore = result.hasMore;
      ref
          .read(unreadNotificationsCountProvider.notifier)
          .setCount(result.unreadCount);
      final items = {
        for (final item in [...?state.value, ...result.items]) item.id: item,
      };
      state = AsyncData(items.values.toList());
    } finally {
      if (generation == _generation) _loadingMore = false;
    }
  }

  Future<bool> markRead(int id) async {
    final generation = _generation;
    await ref.read(notificationRepositoryProvider).markAsRead(id);
    if (generation != _generation) return false;
    await fetchNotifications();
    return generation + 1 == _generation;
  }

  Future<void> markAllRead() async {
    final generation = _generation;
    await ref.read(notificationRepositoryProvider).markAllRead();
    if (generation == _generation) {
      ref.read(unreadNotificationsCountProvider.notifier).setCount(0);
      await fetchNotifications();
    }
  }
}

final notificationsProvider =
    NotifierProvider<NotificationNotifier, AsyncValue<List<NotificationModel>>>(
      NotificationNotifier.new,
    );

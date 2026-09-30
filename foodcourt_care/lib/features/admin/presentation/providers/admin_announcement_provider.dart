import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/admin_announcement.dart';

class AdminAnnouncementNotifier extends AsyncNotifier<List<AdminAnnouncement>> {
  @override
  Future<List<AdminAnnouncement>> build() => _fetch();

  Future<List<AdminAnnouncement>> _fetch() async {
    final response = await ref
        .read(apiClientProvider)
        .dio
        .get(
          '/admin/announcements',
          // Use 1 for compatibility with Laravel query-string validation.
          queryParameters: {'include_deleted': 1, 'per_page': 50},
        );
    final body = Map<String, dynamic>.from(response.data as Map);
    final data = body['data'] as List? ?? const [];
    return data
        .map(
          (item) => AdminAnnouncement.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> save({
    int? id,
    required String targetRole,
    required String title,
    required String message,
  }) async {
    final api = ref.read(apiClientProvider).dio;
    final payload = {
      'target_role': targetRole,
      'title': title.trim(),
      'message': message.trim(),
    };
    if (id == null) {
      await api.post('/admin/announcements', data: payload);
    } else {
      await api.put('/admin/announcements/$id', data: payload);
    }
    state = AsyncData(await _fetch());
  }

  Future<void> delete(int id) async {
    await ref.read(apiClientProvider).dio.delete('/admin/announcements/$id');
    state = AsyncData(await _fetch());
  }

  Future<void> restore(int id) async {
    await ref
        .read(apiClientProvider)
        .dio
        .patch('/admin/announcements/$id/restore');
    state = AsyncData(await _fetch());
  }

  String errorMessage(Object error) {
    if (error is DioException) {
      return ref.read(apiClientProvider).handleDioError(error);
    }
    return 'ดำเนินการไม่สำเร็จ กรุณาลองใหม่อีกครั้ง';
  }
}

final adminAnnouncementProvider =
    AsyncNotifierProvider<AdminAnnouncementNotifier, List<AdminAnnouncement>>(
      AdminAnnouncementNotifier.new,
    );

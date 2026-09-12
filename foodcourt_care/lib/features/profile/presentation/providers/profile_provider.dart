import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/api/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../data/repositories/profile_repository_impl.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ProfileRepositoryImpl(apiClient);
});

class ProfileState {
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  const ProfileState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  ProfileState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }
}

class ProfileNotifier extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    return const ProfileState();
  }

  Future<bool> updateProfile({
    required String name,
    required String phone,
    String? avatar,
    MultipartFile? avatarFile,
    String? password,
  }) async {
    state = state.copyWith(isLoading: true);
    final repository = ref.read(profileRepositoryProvider);
    final user = ref.read(authProvider);
    if (user == null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'กรุณาเข้าสู่ระบบก่อนทำรายการ',
      );
      return false;
    }

    try {
      await repository.updateProfile(
        name: name,
        phone: phone,
        avatar: avatar,
        avatarFile: avatarFile,
        password: password,
      );

      // Refresh user auth state
      await ref.read(authProvider.notifier).refreshProfile();
      // Phone remains locally cached for the existing profile UI. Avatar is
      // intentionally read only from the refreshed database-backed user.
      final avatarBox = Hive.box('user_avatar_box');
      await avatarBox.put('phone_${user.id}', phone);

      state = state.copyWith(
        isLoading: false,
        successMessage: 'แก้ไขข้อมูลโปรไฟล์เรียบร้อยแล้ว',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(errorMessage: null, successMessage: null);
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(() {
  return ProfileNotifier();
});

// Helper provider to resolve active user avatar
final userAvatarProvider = Provider<String?>((ref) {
  final user = ref.watch(authProvider);
  return user?.profilePhoto;
});

// Helper provider to resolve user phone
final userPhoneProvider = Provider<String>((ref) {
  final user = ref.watch(authProvider);
  if (user == null) return '';
  final box = Hive.box('user_avatar_box');
  return box.get('phone_${user.id}') as String? ?? '';
});

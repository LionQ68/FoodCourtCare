import 'package:dio/dio.dart';

abstract class ProfileRepository {
  Future<void> updateProfile({
    required String name,
    required String phone,
    String? avatar,
    MultipartFile? avatarFile,
    String? password,
  });
}

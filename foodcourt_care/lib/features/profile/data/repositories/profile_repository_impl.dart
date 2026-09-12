import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ApiClient _apiClient;

  ProfileRepositoryImpl(this._apiClient);

  @override
  Future<void> updateProfile({
    required String name,
    required String phone,
    String? avatar,
    MultipartFile? avatarFile,
    String? password,
  }) async {
    try {
      final Map<String, dynamic> map = {
        'name': name,
        'phone': phone,
        '_method': 'PUT',
      };
      if (avatar != null && avatar.trim().isNotEmpty) {
        map['avatar'] = avatar;
      }
      if (avatarFile != null) {
        map['avatar_file'] = avatarFile;
      }
      if (password != null && password.isNotEmpty) {
        map['password'] = password;
      }
      final formData = FormData.fromMap(map);
      await _apiClient.dio.post('/users/profile', data: formData);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

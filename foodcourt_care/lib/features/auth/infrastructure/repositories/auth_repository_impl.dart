import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/user.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;

  AuthRepositoryImpl(this._apiClient);

  @override
  Future<String> login(String email, String password) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );
      
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data.containsKey('access_token')) {
        return data['access_token'] as String;
      }
      throw Exception('เข้าสู่ระบบไม่สำเร็จ');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<String> register(String name, String email, String password) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
        },
      );
      
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data.containsKey('access_token')) {
        return data['access_token'] as String;
      }
      throw Exception('สมัครสมาชิกไม่สำเร็จ');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<User> getProfile() async {
    try {
      final response = await _apiClient.dio.get('/auth/me');
      final rawData = response.data as Map<String, dynamic>;
      
      final userJson = rawData.containsKey('data') 
          ? rawData['data'] as Map<String, dynamic> 
          : rawData;
          
      return User.fromJson(userJson);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _apiClient.dio.post('/auth/logout');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AuthRepositoryImpl(apiClient);
});

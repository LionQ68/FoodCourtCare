import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/secure_storage_service.dart';
import '../domain/models/user.dart';
import '../domain/repositories/auth_repository.dart';
import '../../auth/infrastructure/repositories/auth_repository_impl.dart';

class AuthService {
  final AuthRepository _authRepository;
  final SecureStorageService _secureStorage;

  AuthService(this._authRepository, this._secureStorage);

  Future<User> login(String email, String password) async {
    final token = await _authRepository.login(email, password);
    await _secureStorage.saveToken(token);
    await _secureStorage.saveCredentials(email, password);
    return await _authRepository.getProfile();
  }

  Future<User> register(String name, String email, String password) async {
    final token = await _authRepository.register(name, email, password);
    await _secureStorage.saveToken(token);
    await _secureStorage.saveCredentials(email, password);
    return await _authRepository.getProfile();
  }

  Future<User?> checkAuth() async {
    final hasToken = await _secureStorage.hasToken();
    if (!hasToken) return null;
    try {
      return await _authRepository.getProfile();
    } catch (e) {
      // Try to re-login automatically if token expired/failed
      try {
        final credentials = await _secureStorage.getCredentials();
        if (credentials != null) {
          final token = await _authRepository.login(credentials['email']!, credentials['password']!);
          await _secureStorage.saveToken(token);
          return await _authRepository.getProfile();
        }
      } catch (_) {
        // Fall through to delete token on failure
      }
      await _secureStorage.deleteToken();
      await _secureStorage.deleteCredentials();
      return null;
    }
  }

  Future<void> logout() async {
    try {
      await _authRepository.logout();
    } finally {
      await _secureStorage.deleteToken();
      await _secureStorage.deleteCredentials();
    }
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return AuthService(repository, secureStorage);
});

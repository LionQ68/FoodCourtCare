import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../notifications/presentation/web_push.dart';
import '../../application/auth_service.dart';
import '../../application/session_lifecycle_service.dart';
import '../../domain/models/user.dart';

class AuthNotifier extends Notifier<User?> {
  @override
  User? build() {
    return null;
  }

  void setUser(User? user) {
    if (state?.id != user?.id) {
      SessionLifecycleService.resetUserSession(ref);
    }
    state = user;
  }

  Future<bool> checkAuth() async {
    final service = ref.read(authServiceProvider);
    final user = await service.checkAuth();
    if (state?.id != user?.id) {
      SessionLifecycleService.resetUserSession(ref);
    }
    state = user;
    return user != null;
  }

  Future<bool> login(String email, String password) async {
    SessionLifecycleService.resetUserSession(ref);
    final service = ref.read(authServiceProvider);
    try {
      final user = await service.login(email, password);
      state = user;
      return true;
    } catch (e) {
      state = null;
      SessionLifecycleService.resetUserSession(ref);
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    SessionLifecycleService.resetUserSession(ref);
    final service = ref.read(authServiceProvider);
    try {
      final user = await service.register(name, email, password);
      state = user;
      return true;
    } catch (e) {
      state = null;
      SessionLifecycleService.resetUserSession(ref);
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await disableWebPush();
    } catch (_) {}
    final service = ref.read(authServiceProvider);
    try {
      await service.logout();
    } finally {
      SessionLifecycleService.resetUserSession(ref);
      state = null;
    }
  }

  Future<void> refreshProfile() async {
    await checkAuth();
  }
}

final authProvider = NotifierProvider<AuthNotifier, User?>(() {
  return AuthNotifier();
});

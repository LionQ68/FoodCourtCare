import '../models/user.dart';

abstract class AuthRepository {
  Future<String> login(String email, String password);
  Future<String> register(String name, String email, String password);
  Future<User> getProfile();
  Future<void> logout();
}

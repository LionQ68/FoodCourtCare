import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/core/api/secure_storage_service.dart';
import 'package:foodcourt_care/main.dart';

class FakeSecureStorage extends SecureStorageService {
  String? _token;

  @override
  Future<void> saveToken(String token) async {
    _token = token;
  }

  @override
  Future<String?> getToken() async {
    return _token;
  }

  @override
  Future<void> deleteToken() async {
    _token = null;
  }

  @override
  Future<bool> hasToken() async {
    return _token != null && _token!.isNotEmpty;
  }
}

void main() {
  testWidgets('App boots and redirects to Login Page smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame, overriding secure storage to avoid native channels.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(FakeSecureStorage()),
        ],
        child: const FoodCourtCareApp(),
      ),
    );

    // Initial frame
    await tester.pump();
    
    // Advance time to pass the SplashPage branding delay (1500ms)
    await tester.pump(const Duration(milliseconds: 1600));
    
    // Render the redirected page frame
    await tester.pump();

    // Verify that the login page widgets are displayed.
    expect(find.text('ยินดีต้อนรับ'), findsOneWidget);
    expect(find.text('เข้าสู่ระบบ'), findsOneWidget);
  });
}

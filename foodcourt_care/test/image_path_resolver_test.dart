import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/core/utils/image_path_resolver.dart';

void main() {
  const apiBaseUrl = 'http://127.0.0.1:8000/api';

  final cases = <String?, String?>{
    'assets/images/menu.jpg': 'assets/images/menu.jpg',
    'assets/assets/images/menu.jpg': 'assets/images/menu.jpg',
    'assets/assets/images/assets/images/menu.jpg': 'assets/images/menu.jpg',
    'http://127.0.0.1:8000/storage/menus/menu.jpg':
        'http://127.0.0.1:8000/api/media/menus/menu.jpg',
    'http://localhost/storage/menus/menu.jpg':
        'http://localhost/storage/menus/menu.jpg',
    'https://example.com/storage/menus/menu.jpg':
        'https://example.com/storage/menus/menu.jpg',
    'storage/menus/menu.jpg': 'http://127.0.0.1:8000/api/media/menus/menu.jpg',
    'public/payment-qr/default.jpg':
        'http://127.0.0.1:8000/payment-qr/default.jpg',
    'public/payment-qr/default_vendor_payment_qr.jpg':
        'http://127.0.0.1:8000/api/payment-qr/default',
    'menus/menu.jpg': 'http://127.0.0.1:8000/api/media/menus/menu.jpg',
    'ingredients/item.jpg':
        'http://127.0.0.1:8000/api/media/ingredients/item.jpg',
    'avatars/person.jpg': 'http://127.0.0.1:8000/api/media/avatars/person.jpg',
    'vendors/logo.png': 'http://127.0.0.1:8000/api/media/vendors/logo.png',
    'media/menus/menu.jpg':
        'http://127.0.0.1:8000/api/media/media/menus/menu.jpg',
    'menu.jpg': 'assets/images/menu.jpg',
    '': null,
    '   ': null,
    null: null,
  };

  test('image paths are pure and idempotent', () {
    for (final entry in cases.entries) {
      final normalized = ImagePathResolver.resolve(
        entry.key,
        apiBaseUrl: apiBaseUrl,
      );
      expect(normalized, entry.value, reason: 'input: ${entry.key}');
      expect(
        ImagePathResolver.resolve(normalized, apiBaseUrl: apiBaseUrl),
        entry.value,
        reason: 'idempotence: ${entry.key}',
      );
    }
  });
}

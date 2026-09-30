import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/profile/domain/repositories/favorite_vendor_repository.dart';
import 'package:foodcourt_care/features/profile/presentation/providers/favorite_vendor_provider.dart';
import 'package:foodcourt_care/features/vendor/domain/models/vendor.dart';

class FakeFavoriteVendorRepository implements FavoriteVendorRepository {
  final Map<String, String> _favorites = {};
  final List<Vendor> _vendors = [];

  @override
  Future<Map<String, String>> getFavoriteVendors() async =>
      Map.from(_favorites);

  @override
  Future<List<Vendor>> getFavoriteVendorDetails() async =>
      List.from(_vendors);

  @override
  Future<String> addFavoriteVendor(String vendorId) async {
    const fakeId = 'fav_99';
    _favorites[vendorId] = fakeId;
    return fakeId;
  }

  @override
  Future<void> removeFavoriteVendor(String favoriteIdOrVendorId) async {
    _favorites.removeWhere(
      (key, value) =>
          key == favoriteIdOrVendorId || value == favoriteIdOrVendorId,
    );
  }
}

void main() {
  test('parses vendor from favorite vendor JSON payload correctly', () {
    final json = {
      'id': 1,
      'user_id': 10,
      'vendor_id': 5,
      'vendor': {
        'id': 5,
        'shop_name': 'ร้านส้มตำแซ่บเวอร์',
        'slug': 'somtum-zab',
        'location': 'ศูนย์อาหาร ชั้น 1 ซุ้ม 5',
        'logo': 'http://example.com/logo.jpg',
        'is_open': true,
        'is_active': true,
        'rating': 4.75,
        'reviews_count': 23,
      },
    };

    final vendor = Vendor.fromJson(json['vendor'] as Map<String, dynamic>);
    expect(vendor.id, 5);
    expect(vendor.name, 'ร้านส้มตำแซ่บเวอร์');
    expect(vendor.location, 'ศูนย์อาหาร ชั้น 1 ซุ้ม 5');
    expect(vendor.isOpen, isTrue);
    expect(vendor.rating, 4.75);
    expect(vendor.reviewsCount, 23);
  });

  test('FavoriteVendorsNotifier performs optimistic toggle', () async {
    final fakeRepo = FakeFavoriteVendorRepository();
    final container = ProviderContainer(
      overrides: [
        favoriteVendorRepositoryProvider.overrideWithValue(fakeRepo),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(favoriteVendorsProvider.notifier);

    // Initial state is empty
    expect(container.read(favoriteVendorsProvider).contains('5'), isFalse);

    // Toggle ON
    await notifier.toggleFavoriteVendor('5');
    expect(container.read(favoriteVendorsProvider).contains('5'), isTrue);
    expect(notifier.isFavorite('5'), isTrue);

    // Toggle OFF
    await notifier.toggleFavoriteVendor('5');
    expect(container.read(favoriteVendorsProvider).contains('5'), isFalse);
    expect(notifier.isFavorite('5'), isFalse);
  });
}

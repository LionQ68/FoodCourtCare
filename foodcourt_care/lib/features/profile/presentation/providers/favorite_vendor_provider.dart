import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../vendor/domain/models/vendor.dart';
import '../../data/repositories/favorite_vendor_repository_impl.dart';
import '../../domain/repositories/favorite_vendor_repository.dart';

final favoriteVendorRepositoryProvider = Provider<FavoriteVendorRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return FavoriteVendorRepositoryImpl(apiClient);
});

class FavoriteVendorsNotifier extends Notifier<Set<String>> {
  Map<String, String> _favoritesMap = {};

  @override
  Set<String> build() {
    final user = ref.watch(authProvider);
    if (user != null) {
      Future.microtask(() => loadFavorites());
    } else {
      _favoritesMap = {};
    }
    return {};
  }

  Future<void> loadFavorites() async {
    final repository = ref.read(favoriteVendorRepositoryProvider);
    try {
      final map = await repository.getFavoriteVendors();
      _favoritesMap = map;
      state = map.keys.toSet();
    } catch (_) {
      // Fail silently or fallback
    }
  }

  Future<void> toggleFavoriteVendor(String vendorId) async {
    final repository = ref.read(favoriteVendorRepositoryProvider);

    if (state.contains(vendorId)) {
      final recordId = _favoritesMap[vendorId] ?? vendorId;

      // Optimistic UI update: remove heart immediately
      state = Set.from(state)..remove(vendorId);

      try {
        await repository.removeFavoriteVendor(recordId);
        _favoritesMap.remove(vendorId);
        ref.invalidate(favoriteVendorDetailsProvider);
      } catch (_) {
        // Rollback state if server request fails
        state = Set.from(state)..add(vendorId);
        rethrow;
      }
    } else {
      // Optimistic UI update: add heart immediately
      state = Set.from(state)..add(vendorId);

      try {
        final recordId = await repository.addFavoriteVendor(vendorId);
        _favoritesMap[vendorId] = recordId;
        ref.invalidate(favoriteVendorDetailsProvider);
      } catch (_) {
        // Rollback state if server request fails
        state = Set.from(state)..remove(vendorId);
        rethrow;
      }
    }
  }

  bool isFavorite(String vendorId) => state.contains(vendorId);
}

final favoriteVendorsProvider =
    NotifierProvider<FavoriteVendorsNotifier, Set<String>>(() {
  return FavoriteVendorsNotifier();
});

final favoriteVendorDetailsProvider =
    FutureProvider.autoDispose<List<Vendor>>((ref) async {
  final repository = ref.watch(favoriteVendorRepositoryProvider);
  // Watch favoriteVendorsProvider to re-fetch when favorite vendors change
  ref.watch(favoriteVendorsProvider);
  return await repository.getFavoriteVendorDetails();
});

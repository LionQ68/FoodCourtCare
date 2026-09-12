import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/repositories/favorite_repository.dart';
import '../../data/repositories/favorite_repository_impl.dart';
import '../../../../core/api/api_client.dart';

final favoriteRepositoryProvider = Provider<FavoriteRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return FavoriteRepositoryImpl(apiClient);
});

class FavoritesNotifier extends Notifier<Set<String>> {
  Map<String, String> _favoritesMap = {};

  @override
  Set<String> build() {
    // Watch auth state. When user logs in, load their favorites.
    final user = ref.watch(authProvider);
    if (user != null) {
      Future.microtask(() => loadFavorites());
    } else {
      _favoritesMap = {};
    }
    return {};
  }

  Future<void> loadFavorites() async {
    final repository = ref.read(favoriteRepositoryProvider);
    try {
      final map = await repository.getFavorites();
      _favoritesMap = map;
      state = map.keys.toSet();
    } catch (_) {
      // Fail silently or fallback
    }
  }

  Future<void> toggleFavorite(String id) async {
    final repository = ref.read(favoriteRepositoryProvider);
    
    if (state.contains(id)) {
      final recordId = _favoritesMap[id];
      if (recordId == null) return;
      
      // Optimistic UI update: remove heart immediately
      state = Set.from(state)..remove(id);
      
      try {
        await repository.removeFavorite(recordId);
        _favoritesMap.remove(id);
        ref.invalidate(favoriteDetailsProvider);
      } catch (_) {
        // Rollback state if server request fails
        state = Set.from(state)..add(id);
      }
    } else {
      // Optimistic UI update: add heart immediately
      state = Set.from(state)..add(id);
      
      try {
        final recordId = await repository.addFavorite(id);
        _favoritesMap[id] = recordId;
        ref.invalidate(favoriteDetailsProvider);
      } catch (_) {
        // Rollback state if server request fails
        state = Set.from(state)..remove(id);
      }
    }
  }

  bool isFavorite(String id) => state.contains(id);
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(() {
  return FavoritesNotifier();
});

final favoriteDetailsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(favoriteRepositoryProvider);
  // Watch favoritesProvider keys list. This triggers automatic refetch when an item is toggled!
  ref.watch(favoritesProvider);
  return await repository.getFavoriteDetails();
});

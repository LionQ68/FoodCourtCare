import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/repositories/favorite_repository.dart';
import '../infrastructure/repositories/favorite_repository_impl.dart';

class FavoriteService {
  final FavoriteRepository _repository;

  FavoriteService(this._repository);

  Future<Map<String, String>> getFavorites() => _repository.getFavorites();
  Future<String> addFavorite(String menuId) => _repository.addFavorite(menuId);
  Future<void> removeFavorite(String favoriteRecordId) => _repository.removeFavorite(favoriteRecordId);
}

final favoriteServiceProvider = Provider<FavoriteService>((ref) {
  final repository = ref.watch(favoriteRepositoryProvider);
  return FavoriteService(repository);
});

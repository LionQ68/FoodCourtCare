abstract class FavoriteRepository {
  Future<Map<String, String>> getFavorites();
  Future<List<Map<String, dynamic>>> getFavoriteDetails();
  Future<String> addFavorite(String menuId);
  Future<void> removeFavorite(String favoriteRecordId);
}

abstract class FavoriteRepository {
  Future<Map<String, String>> getFavorites(); // Map of menu_id -> favorite_record_id
  Future<String> addFavorite(String menuId);  // Returns favorite_record_id
  Future<void> removeFavorite(String favoriteRecordId);
}

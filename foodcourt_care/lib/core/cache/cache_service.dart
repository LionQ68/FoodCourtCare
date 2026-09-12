import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CacheService {
  static const String boxName = 'foodcourt_cache';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(boxName);
    await Hive.openBox('user_avatar_box');
    await Hive.openBox('user_coupons_box');
    await Hive.openBox('user_settings_box');
    await Hive.openBox('user_health_profile_box');
  }

  bool get isInitialized => Hive.isBoxOpen(boxName);

  Box get _box => Hive.box(boxName);

  Future<void> put(String key, dynamic value) async {
    if (!isInitialized) return;
    await _box.put(key, value);
  }

  dynamic get(String key) {
    if (!isInitialized) return null;
    return _box.get(key);
  }

  bool has(String key) {
    if (!isInitialized) return false;
    return _box.containsKey(key);
  }

  Future<void> delete(String key) async {
    if (!isInitialized) return;
    await _box.delete(key);
  }

  Future<void> clear() async {
    if (!isInitialized) return;
    await _box.clear();
  }
}

final cacheServiceProvider = Provider<CacheService>((ref) {
  return CacheService();
});

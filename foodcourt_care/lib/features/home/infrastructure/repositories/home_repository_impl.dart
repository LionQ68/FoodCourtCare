import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../menu/domain/models/category.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../../../menu/application/menu_service.dart';
import '../../../menu/application/recommendation_service.dart';
import '../../domain/models/promotion_banner.dart';
import '../../domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  final MenuService _menuService;
  final RecommendationService _recommendationService;

  HomeRepositoryImpl({
    required MenuService menuService,
    required RecommendationService recommendationService,
  })  : _menuService = menuService,
        _recommendationService = recommendationService;

  @override
  Future<List<FoodCategory>> getCategories() async {
    final categories = await _menuService.getCategories();
    return [
      const FoodCategory(id: 'all', name: 'ทั้งหมด'),
      ...categories,
    ];
  }

  @override
  Future<List<VendorMenu>> getRecommendations() async {
    try {
      final list = await _recommendationService.getDiseaseRecommendations();
      final hasSpecificDisease = list.any((item) =>
          item.recommendationReason != null &&
          !item.recommendationReason!.contains('โรคประจำตัว'));

      if (hasSpecificDisease) {
        return list;
      }
    } catch (_) {
      // Fallback silently to generic recommendations
    }
    try {
      return await _recommendationService.getRecommendations();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<VendorMenu>> getAllMenus() async {
    // Fetch first two pages to get a good sample across all vendors
    final page1 = await _menuService.getMenus(page: 1);
    final page2 = await _menuService.getMenus(page: 2);
    final combined = [...page1, ...page2];
    // Deduplicate by id
    final seen = <String>{};
    return combined.where((m) => seen.add(m.id)).toList();
  }

  @override
  Future<List<PromotionBanner>> getPromotions() async {
    // Return curated high-quality mock banners with image backdrops
    return const [
      PromotionBanner(
        id: '1',
        title: 'เมนูสุขภาพทางเลือกใหม่',
        description: 'คัดสรรวัตถุดิบสดใหม่เพื่อสุขภาพที่ดีกว่าสำหรับคุณ',
        imageUrl: 'assets/images/banner1.jpg',
        promoCode: null,
        gradientColors: [Color(0xFF10B981), Color(0xFF047857)],
      ),
      PromotionBanner(
        id: '2',
        title: 'ก๋วยเตี๋ยวรสเด็ดสูตรโบราณ',
        description: 'สัมผัสความอร่อยระดับตำนาน ด้วยน้ำซุปเข้มข้นกลมกล่อม',
        imageUrl: 'assets/images/banner2.jpg',
        promoCode: null,
        gradientColors: [Color(0xFFFF8A00), Color(0xFFEA580C)],
      ),
      PromotionBanner(
        id: '3',
        title: 'ของหวานดับร้อนชื่นใจ',
        description: 'เติมความสดชื่นด้วยบิงซูผลไม้สดรสชาติดี หวานน้อยกลมกล่อม',
        imageUrl: 'assets/images/banner3.jpg',
        promoCode: null,
        gradientColors: [Color(0xFFEC4899), Color(0xFFDB2777)],
      ),
    ];
  }
}

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  final menuService = ref.watch(menuServiceProvider);
  final recommendationService = ref.watch(recommendationServiceProvider);

  return HomeRepositoryImpl(
    menuService: menuService,
    recommendationService: recommendationService,
  );
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/category.dart';
import '../../domain/models/menu_item.dart';

// List of all dummy categories
final categoriesProvider = Provider<List<FoodCategory>>((ref) {
  return const [
    FoodCategory(id: 'all', name: 'ทั้งหมด'),
    FoodCategory(id: 'fried', name: 'ทอด'),
    FoodCategory(id: 'boiled', name: 'ต้ม'),
    FoodCategory(id: 'noodle', name: 'ก๋วยเตี๋ยว'),
    FoodCategory(id: 'stir_fry', name: 'ผัด'),
    FoodCategory(id: 'dessert', name: 'ของหวาน'),
    FoodCategory(id: 'drink', name: 'เครื่องดื่ม'),
  ];
});

// Active selected category notifier
class SelectedCategoryIdNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void selectCategory(String id) => state = id;
}

final selectedCategoryIdProvider = NotifierProvider<SelectedCategoryIdNotifier, String>(() {
  return SelectedCategoryIdNotifier();
});

// Active search query notifier
class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(() {
  return SearchQueryNotifier();
});

// All menu items provider
final allMenuItemsProvider = Provider<List<MenuItem>>((ref) {
  return const [
    MenuItem(
      id: '1',
      name: 'ปีกไก่ทอดน้ำปลา',
      imagePath: 'assets/images/fried_chicken.jpg',
      cookingTime: '10 นาที',
      price: 65,
      rating: 4.8,
      categoryId: 'fried',
      vendorName: 'ร้านไก่ทอดป้าชู',
      calories: 340,
      isRush: true,
    ),
    MenuItem(
      id: '2',
      name: 'กะเพราหมูสับไข่ดาว',
      imagePath: 'assets/images/pad_thai.jpg',
      cookingTime: '8 นาที',
      price: 60,
      rating: 4.9,
      categoryId: 'stir_fry',
      vendorName: 'กะเพราแท้ครัวคุณยาย',
      calories: 520,
      isRecommended: true,
      isRush: true,
    ),
    MenuItem(
      id: '3',
      name: 'ต้มยำกุ้งน้ำข้น',
      imagePath: 'assets/images/pad_thai.jpg',
      cookingTime: '15 นาที',
      price: 120,
      rating: 4.7,
      categoryId: 'boiled',
      vendorName: 'ต้มยำรสเด็ด',
      calories: 290,
      isRecommended: true,
    ),
    MenuItem(
      id: '4',
      name: 'ผัดไทยกุ้งสด',
      imagePath: 'assets/images/pad_thai.jpg',
      cookingTime: '12 นาที',
      price: 75,
      rating: 4.8,
      categoryId: 'stir_fry',
      vendorName: 'ผัดไทยร้อยปี',
      calories: 450,
      isRecommended: true,
    ),
    MenuItem(
      id: '5',
      name: 'เส้นเล็กต้มยำหมูบะช่อ',
      imagePath: 'assets/images/pad_thai.jpg',
      cookingTime: '5 นาที',
      price: 55,
      rating: 4.6,
      categoryId: 'noodle',
      vendorName: 'เตี๋ยวหมูโบราณ',
      calories: 380,
      isRush: true,
    ),
    MenuItem(
      id: '6',
      name: 'ชานมเย็นไข่มุก',
      imagePath: 'assets/images/iced_tea.jpg',
      cookingTime: '3 นาที',
      price: 45,
      rating: 4.5,
      categoryId: 'drink',
      vendorName: 'ชาตราสยาม',
      calories: 280,
      isRush: true,
    ),
    MenuItem(
      id: '7',
      name: 'ข้าวเหนียวมะม่วง',
      imagePath: 'assets/images/pad_thai.jpg',
      cookingTime: '7 นาที',
      price: 80,
      rating: 4.9,
      categoryId: 'dessert',
      vendorName: 'หวานเย็นคาเฟ่',
      calories: 420,
      isRecommended: true,
    ),
    MenuItem(
      id: '8',
      name: 'กล้วยทอดร้อนๆ',
      imagePath: 'assets/images/fried_chicken.jpg',
      cookingTime: '4 นาที',
      price: 35,
      rating: 4.4,
      categoryId: 'fried',
      vendorName: 'กล้วยทอดสะพานลอย',
      calories: 240,
      isRush: true,
    ),
  ];
});

// Filtered menu items provider
final filteredMenuItemsProvider = Provider<List<MenuItem>>((ref) {
  final allItems = ref.watch(allMenuItemsProvider);
  final selectedCatId = ref.watch(selectedCategoryIdProvider);
  final query = ref.watch(searchQueryProvider).toLowerCase();

  return allItems.where((item) {
    final matchesCategory = selectedCatId == 'all' || item.categoryId == selectedCatId;
    final matchesSearch = query.isEmpty ||
        item.name.toLowerCase().contains(query) ||
        item.vendorName.toLowerCase().contains(query);
    return matchesCategory && matchesSearch;
  }).toList();
});

// Rush menu items
final rushMenuItemsProvider = Provider<List<MenuItem>>((ref) {
  final allItems = ref.watch(allMenuItemsProvider);
  return allItems.where((item) => item.isRush).toList();
});

// Recommended menu items
final recommendedMenuItemsProvider = Provider<List<MenuItem>>((ref) {
  final allItems = ref.watch(allMenuItemsProvider);
  return allItems.where((item) => item.isRecommended).toList();
});

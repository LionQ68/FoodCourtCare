import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/cache/cache_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../menu/presentation/providers/menu_provider.dart';
import '../widgets/food_card.dart';
import '../widgets/home_skeleton.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<String> _recentSearches = [];

  final List<String> _popularKeywords = [
    'กะเพรา',
    'ต้มยำ',
    'สลัด',
    'อกไก่',
    'ชาเขียว',
    'บิงซู',
    'คลีน',
    'ก๋วยเตี๋ยว',
  ];

  @override
  void initState() {
    super.initState();
    _loadSearchHistory();
    
    // Synchronize text field with current search query state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchController.text = ref.read(searchQueryProvider);
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _loadSearchHistory() {
    final cache = ref.read(cacheServiceProvider);
    if (cache.has('search_history')) {
      final list = cache.get('search_history') as List<dynamic>? ?? [];
      setState(() {
        _recentSearches = list.map((e) => e.toString()).toList();
      });
    }
  }

  Future<void> _saveSearchQuery(String query) async {
    if (query.trim().isEmpty) return;
    
    final cleanedQuery = query.trim();
    if (_recentSearches.contains(cleanedQuery)) {
      _recentSearches.remove(cleanedQuery);
    }
    _recentSearches.insert(0, cleanedQuery);
    
    // Keep max 8 history items
    if (_recentSearches.length > 8) {
      _recentSearches = _recentSearches.sublist(0, 8);
    }
    
    setState(() {});
    
    final cache = ref.read(cacheServiceProvider);
    await cache.put('search_history', _recentSearches);
  }

  Future<void> _deleteHistoryItem(String query) async {
    _recentSearches.remove(query);
    setState(() {});
    final cache = ref.read(cacheServiceProvider);
    await cache.put('search_history', _recentSearches);
  }

  Future<void> _clearAllHistory() async {
    _recentSearches.clear();
    setState(() {});
    final cache = ref.read(cacheServiceProvider);
    await cache.delete('search_history');
  }

  void _onKeywordTap(String keyword) {
    _searchController.text = keyword;
    ref.read(searchQueryProvider.notifier).setQuery(keyword);
    _saveSearchQuery(keyword);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final searchResultsAsync = ref.watch(filteredMenuItemsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDarkGray, size: 20),
          onPressed: () {
            ref.read(searchQueryProvider.notifier).setQuery('');
            context.pop();
          },
        ),
        title: Container(
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: _searchController,
            focusNode: _focusNode,
            onChanged: (value) {
              ref.read(searchQueryProvider.notifier).setQuery(value);
            },
            onSubmitted: (value) {
              _saveSearchQuery(value);
            },
            style: const TextStyle(
              fontSize: 15,
              color: AppTheme.textDarkGray,
            ),
            decoration: InputDecoration(
              hintText: 'ค้นหาเมนูอาหารเพื่อสุขภาพ...',
              hintStyle: const TextStyle(
                color: AppTheme.textLightGray,
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppTheme.primaryColor,
                size: 20,
              ),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.cancel_rounded, color: AppTheme.textLightGray, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        ref.read(searchQueryProvider.notifier).setQuery('');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: query.isEmpty
            ? _buildSearchHistoryAndPopular()
            : searchResultsAsync.when(
                data: (results) {
                  if (results.isEmpty) {
                    return _buildNoResultsState(query);
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(16.0),
                    physics: const BouncingScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: FoodCard.standardHeight,
                    ),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      return FoodCard(
                        key: ValueKey('search_card_${item.id}'),
                        item: item,
                        onTap: () => context.push('/menu/${item.id}'),
                      );
                    },
                  );
                },
                loading: () => GridView.builder(
                  padding: const EdgeInsets.all(16.0),
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: FoodCard.standardHeight,
                  ),
                  itemCount: 4,
                  itemBuilder: (context, index) => const FoodSkeleton(),
                ),
                error: (err, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      'เกิดข้อผิดพลาด: $err',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildSearchHistoryAndPopular() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Popular Searches
          const Text(
            'ค้นหายอดนิยม',
            style: TextStyle(
              color: AppTheme.textDarkGray,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _popularKeywords.map((keyword) {
              return GestureDetector(
                onTap: () => _onKeywordTap(keyword),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
                  ),
                  child: Text(
                    keyword,
                    style: const TextStyle(
                      color: AppTheme.textDarkGray,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),

          // Recent Searches Header
          if (_recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ค้นหาล่าสุด',
                  style: TextStyle(
                    color: AppTheme.textDarkGray,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: _clearAllHistory,
                  child: const Text(
                    'ล้างทั้งหมด',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentSearches.length,
              itemBuilder: (context, index) {
                final item = _recentSearches[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_rounded, color: AppTheme.textLightGray, size: 20),
                  title: Text(
                    item,
                    style: const TextStyle(
                      color: AppTheme.textDarkGray,
                      fontSize: 14,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppTheme.textLightGray, size: 16),
                    onPressed: () => _deleteHistoryItem(item),
                  ),
                  onTap: () => _onKeywordTap(item),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoResultsState(String query) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 56,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'ไม่พบเมนูอาหารสำหรับ "$query"',
              style: const TextStyle(
                color: AppTheme.textDarkGray,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'กรุณาตรวจสอบการสะกดคำ หรือเปลี่ยนคีย์เวิร์ดการค้นหา',
              style: TextStyle(
                color: AppTheme.textMediumGray,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

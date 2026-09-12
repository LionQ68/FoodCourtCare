import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../../../menu/domain/models/home_recommendation_groups.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../../../menu/presentation/providers/recommendations_provider.dart';
import 'recommendation_menu_card.dart';

class RecommendationSection extends ConsumerWidget {
  const RecommendationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(homeRecommendationGroupsProvider);

    return groupsAsync.when(
      data: (groups) => _buildGroupedLayout(context, ref, groups),
      loading: () => _buildLoadingState(),
      error: (err, stack) => _buildErrorState(context, ref, err),
    );
  }

  Widget _buildGroupedLayout(
    BuildContext context,
    WidgetRef ref,
    HomeRecommendationGroups groups,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Primary Section: เมนูอาหารที่เหมาะกับคุณ
        _buildSectionHeader('เมนูอาหารที่เหมาะกับคุณ'),
        const SizedBox(height: 8),
        if (groups.meals.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Center(
              child: Text(
                'ยังไม่พบเมนูอาหารที่เหมาะกับข้อมูลสุขภาพของคุณในขณะนี้',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
          )
        else
          _buildHorizontalList(groups.meals, keyPrefix: 'meal'),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Text(
        title,
        style: const TextStyle(
          color: AppTheme.textDarkGray,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildHorizontalList(
    List<VendorMenu> items, {
    required String keyPrefix,
  }) {
    return SizedBox(
      height: RecommendationMenuCard.listHeight,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = items[index];
          return RecommendationMenuCard(
            key: ValueKey('rec_${keyPrefix}_${item.id}'),
            item: item,
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('เมนูอาหารที่เหมาะกับคุณ'),
        const SizedBox(height: 8),
        SizedBox(
          height: RecommendationMenuCard.listHeight,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            scrollDirection: Axis.horizontal,
            itemCount: 3,
            separatorBuilder: (context, index) => const SizedBox(width: 14),
            itemBuilder: (context, index) => _buildSkeletonCard(),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, Object err) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Center(
        child: Column(
          children: [
            Text(
              'โหลดข้อมูลแนะนำล้มเหลว: ${err.toString().replaceAll("Exception: ", "")}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => ref.invalidate(homeRecommendationGroupsProvider),
              child: const Text('ลองใหม่', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 110,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 10, width: 85, color: Colors.grey[200]),
                const SizedBox(height: 8),
                Container(height: 14, width: 140, color: Colors.grey[200]),
                const SizedBox(height: 12),
                Container(height: 10, width: 110, color: Colors.grey[200]),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(height: 16, width: 45, color: Colors.grey[200]),
                    Container(height: 24, width: 70, color: Colors.grey[200]),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

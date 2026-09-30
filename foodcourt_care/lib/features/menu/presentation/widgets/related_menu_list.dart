import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../home/presentation/widgets/recommendation_menu_card.dart';
import '../../../home/presentation/widgets/home_skeleton.dart';
import '../providers/recommendations_provider.dart';

class RelatedMenuList extends ConsumerWidget {
  final String excludeMenuId;

  const RelatedMenuList({super.key, required this.excludeMenuId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recommendationsAsync = ref.watch(homeRecommendationGroupsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'เมนูอื่นๆ แนะนำสำหรับคุณ',
            style: TextStyle(
              color: AppTheme.textDarkGray,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: RecommendationMenuCard.listHeight,
          child: recommendationsAsync.when(
            data: (groups) {
              final filtered = groups.meals
                  .where((item) => item.id != excludeMenuId)
                  .toList();
              if (filtered.isEmpty) {
                return const Center(
                  child: Text(
                    'ไม่มีเมนูแนะนำอื่นๆ ในขณะนี้',
                    style: TextStyle(
                      color: AppTheme.textMediumGray,
                      fontSize: 13,
                    ),
                  ),
                );
              }

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 4.0,
                ),
                physics: const BouncingScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (context, index) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  return RecommendationMenuCard(
                    key: ValueKey('related_food_${item.id}'),
                    item: item,
                    onTap: () {
                      // Navigate to new detail page and force clean loading
                      context.pushReplacement('/menu/${item.id}');
                    },
                  );
                },
              );
            },
            loading: () => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 4.0,
              ),
              itemCount: 3,
              separatorBuilder: (context, index) => const SizedBox(width: 14),
              itemBuilder: (context, index) => const FoodSkeleton(),
            ),
            error: (err, stack) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

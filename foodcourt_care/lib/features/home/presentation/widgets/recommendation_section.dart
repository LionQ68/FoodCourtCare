import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../widgets/menu_card.dart';
import '../../../../widgets/section_title.dart';
import '../../../menu/presentation/providers/menu_provider.dart';

class RecommendationSection extends ConsumerWidget {
  const RecommendationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recommendedItems = ref.watch(recommendedMenuItemsProvider);

    if (recommendedItems.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: SectionTitle(
            title: 'แนะนำสำหรับคุณ',
            onSeeAllTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('กำลังเปิดดูรายการแนะนำทั้งหมด...'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 224, // Prevents card shadow clipping
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            scrollDirection: Axis.horizontal,
            itemCount: recommendedItems.length,
            separatorBuilder: (context, index) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = recommendedItems[index];
              return MenuCard(
                key: ValueKey('recommended_${item.id}'),
                item: item,
                layout: MenuCardLayout.horizontal,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('เลือกเมนู: ${item.name}'),
                      duration: const Duration(milliseconds: 500),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

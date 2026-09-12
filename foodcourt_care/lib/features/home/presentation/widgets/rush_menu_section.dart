import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../widgets/menu_card.dart';
import '../../../../widgets/section_title.dart';
import '../../../menu/presentation/providers/menu_provider.dart';

class RushMenuSection extends ConsumerWidget {
  const RushMenuSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rushItemsAsync = ref.watch(rushMenuItemsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: SectionTitle(
            title: 'เมนูเร่งรีบ',
            onSeeAllTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('กำลังเปิดดูรายการเมนูเร่งรีบทั้งหมด...'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 232, // Prevents card shadow clipping
          child: rushItemsAsync.when(
            data: (rushItems) {
              if (rushItems.isEmpty) {
                return const Center(
                  child: Text(
                    'ไม่มีเมนูเร่งรีบในขณะนี้',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                scrollDirection: Axis.horizontal,
                itemCount: rushItems.length,
                separatorBuilder: (context, index) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final item = rushItems[index];
                  return MenuCard(
                    key: ValueKey('rush_${item.id}'),
                    item: item,
                    layout: MenuCardLayout.horizontal,
                  );
                },
              );
            },
            loading: () => ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (context, index) => const SizedBox(width: 14),
              itemBuilder: (context, index) => _buildSkeletonCard(),
            ),
            error: (err, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'โหลดข้อมูลล้มเหลว: ${err.toString().replaceAll("Exception: ", "")}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => ref.invalidate(rushMenuItemsProvider),
                      child: const Text('ลองใหม่', style: TextStyle(fontSize: 12)),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 10, width: 85, color: Colors.grey[200]),
                const SizedBox(height: 8),
                Container(height: 14, width: 140, color: Colors.grey[200]),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(height: 16, width: 45, color: Colors.grey[200]),
                    Container(height: 12, width: 60, color: Colors.grey[200]),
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

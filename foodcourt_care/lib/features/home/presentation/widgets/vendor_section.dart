import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../widgets/menu_card.dart';
import '../../../../widgets/section_title.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../../../menu/presentation/providers/menu_provider.dart';

class VendorSection extends ConsumerWidget {
  const VendorSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredItemsAsync = ref.watch(filteredMenuItemsProvider);

    return filteredItemsAsync.when(
      data: (filteredItems) {
        if (filteredItems.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 16.0),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.search_off,
                    size: 48,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'ไม่พบเมนูที่คุณกำลังค้นหา',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Group filtered items by vendor name
        final Map<String, List<VendorMenu>> groupedByVendor = {};
        final Map<String, String> vendorIds = {};

        for (final item in filteredItems) {
          groupedByVendor.putIfAbsent(item.vendorName, () => []).add(item);
          vendorIds[item.vendorName] = item.vendorId;
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: groupedByVendor.length,
          itemBuilder: (context, index) {
            final vendorName = groupedByVendor.keys.elementAt(index);
            final vendorItems = groupedByVendor[vendorName]!;
            final vendorId = vendorIds[vendorName]!;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: SectionTitle(
                    title: vendorName,
                    onSeeAllTap: () => context.push('/vendor/$vendorId'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 232, // Prevents card shadow clipping
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                    scrollDirection: Axis.horizontal,
                    itemCount: vendorItems.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 14),
                    itemBuilder: (context, index) {
                      final item = vendorItems[index];
                      return MenuCard(
                        key: ValueKey('vendor_section_${vendorId}_${item.id}'),
                        item: item,
                        layout: MenuCardLayout.horizontal,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        );
      },
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(height: 16, width: 120, color: Colors.grey[200]),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 232,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (context, index) => const SizedBox(width: 14),
              itemBuilder: (context, index) => _buildSkeletonCard(),
            ),
          ),
        ],
      ),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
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
                onPressed: () => ref.invalidate(filteredMenuItemsProvider),
                child: const Text('ลองใหม่', style: TextStyle(fontSize: 12)),
              )
            ],
          ),
        ),
      ),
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

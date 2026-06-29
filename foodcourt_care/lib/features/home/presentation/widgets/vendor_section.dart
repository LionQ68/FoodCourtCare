import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../widgets/menu_card.dart';
import '../../../../widgets/section_title.dart';
import '../../../menu/presentation/providers/menu_provider.dart';

class VendorSection extends ConsumerWidget {
  const VendorSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredItems = ref.watch(filteredMenuItemsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: SectionTitle(
            title: 'ร้านอาหารทั้งหมด',
            onSeeAllTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('กำลังเปิดดูร้านอาหารและเมนูทั้งหมด...'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        if (filteredItems.isEmpty)
          const Padding(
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
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            itemCount: filteredItems.length,
            separatorBuilder: (context, index) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final item = filteredItems[index];
              return MenuCard(
                key: ValueKey('vendor_list_${item.id}'),
                item: item,
                layout: MenuCardLayout.vertical,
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
      ],
    );
  }
}

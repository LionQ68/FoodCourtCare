import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../vendor/presentation/providers/vendor_provider.dart';

class VendorCardWidget extends ConsumerWidget {
  final String vendorId;
  final String vendorName;

  const VendorCardWidget({
    super.key,
    required this.vendorId,
    required this.vendorName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendorsAsync = ref.watch(allVendorsProvider);
    final parsedId = int.tryParse(vendorId) ?? 0;

    return vendorsAsync.when(
      data: (vendors) {
        final vendor = vendors.firstWhere(
          (v) => v.id == parsedId,
          orElse: () => vendors.first,
        );

        final isOpen = vendor.isOpen;
        final rating = vendor.rating > 0 ? vendor.rating.toStringAsFixed(1) : '4.5';
        final logo = vendor.logo;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'จำหน่ายโดยร้านค้า',
                style: TextStyle(
                  color: AppTheme.textMediumGray,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  // Logo
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 48,
                      width: 48,
                      color: const Color(0xFFF3F4F6),
                      child: logo != null && logo.isNotEmpty
                          ? (logo.startsWith('assets/')
                              ? Image.asset(logo, fit: BoxFit.cover)
                              : Image.network(logo, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.storefront_rounded)))
                          : const Icon(Icons.storefront_rounded, color: AppTheme.textMediumGray),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name and Rating
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vendor.name,
                          style: const TextStyle(
                            color: AppTheme.textDarkGray,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                            const SizedBox(width: 2),
                            Text(
                              rating,
                              style: const TextStyle(
                                color: AppTheme.textDarkGray,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.access_time_rounded, color: AppTheme.textMediumGray, size: 14),
                            const SizedBox(width: 4),
                            const Text(
                              '10-15 นาที',
                              style: TextStyle(
                                color: AppTheme.textMediumGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Action buttons
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOpen ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          isOpen ? 'เปิดบริการ' : 'ปิดร้าน',
                          style: TextStyle(
                            color: isOpen ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => context.push('/vendor/$vendorId'),
                        child: const Text(
                          'ดูร้านค้า >',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 80),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

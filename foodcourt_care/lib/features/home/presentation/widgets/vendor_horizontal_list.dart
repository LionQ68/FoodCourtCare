import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/section_title.dart';
import '../../../vendor/presentation/providers/vendor_provider.dart';

class VendorHorizontalList extends ConsumerWidget {
  const VendorHorizontalList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendorsAsync = ref.watch(allVendorsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: SectionTitle(
            title: 'ร้านค้าในฟู้ดคอร์ต',
            onSeeAllTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('กำลังเปิดดูร้านค้าทั้งหมด...'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: vendorsAsync.when(
            data: (vendors) {
              if (vendors.isEmpty) {
                return const Center(
                  child: Text(
                    'ไม่มีข้อมูลร้านค้าในขณะนี้',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                scrollDirection: Axis.horizontal,
                itemCount: vendors.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final vendor = vendors[index];
                  return Semantics(
                    button: true,
                    label: 'ไปที่ร้านค้า ${vendor.name} เรตติ้ง ${vendor.rating.toStringAsFixed(1)} ดาว',
                    child: InkWell(
                      onTap: () => context.push('/vendor/${vendor.id}'),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 140,
                        padding: const EdgeInsets.all(10.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                              child: ClipOval(
                                child: _buildLogoImage(vendor.logo, vendor.name),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              vendor.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                                const SizedBox(width: 2),
                                Text(
                                  vendor.rating > 0 ? vendor.rating.toStringAsFixed(1) : '4.5',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textMediumGray,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _buildSkeletonCard(),
            ),
            error: (err, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  'โหลดล้มเหลว: ${err.toString().replaceAll("Exception: ", "")}',
                  style: const TextStyle(color: Colors.red, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoImage(String? logo, String name) {
    if (logo != null && logo.isNotEmpty) {
      if (logo.startsWith('http://') || logo.startsWith('https://')) {
        return Semantics(
          label: 'รูปโลโก้ร้าน $name',
          image: true,
          child: CachedNetworkImage(
            imageUrl: logo,
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            memCacheHeight: 150,
            placeholder: (context, url) => Container(
              color: Colors.grey[100],
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
              ),
            ),
            errorWidget: (context, url, error) => _buildFallback(name),
          ),
        );
      }
      return Semantics(
        label: 'รูปโลโก้ร้าน $name',
        image: true,
        child: Image.asset(
          logo,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallback(name),
        ),
      );
    }
    return _buildFallback(name);
  }

  Widget _buildFallback(String name) {
    final String fallbackAsset = name.contains('ก๋วยเตี๋ยว')
        ? 'assets/images/iced_tea.jpg'
        : 'assets/images/fried_chicken.jpg';
    return Semantics(
      label: 'รูปโลโก้ร้าน $name',
      image: true,
      child: Image.asset(
        fallbackAsset,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      width: 140,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 10, width: 80, color: Colors.grey[200]),
          const SizedBox(height: 6),
          Container(height: 8, width: 40, color: Colors.grey[200]),
        ],
      ),
    );
  }
}

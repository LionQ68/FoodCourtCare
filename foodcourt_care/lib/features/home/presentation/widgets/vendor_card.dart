import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../../vendor/domain/models/vendor.dart';
import 'home_skeleton.dart';

class VendorCard extends StatelessWidget {
  final Vendor vendor;
  final VoidCallback onTap;

  const VendorCard({
    super.key,
    required this.vendor,
    required this.onTap,
  });

  String _getWaitingTime(int vendorId) {
    // Generate Wait time deterministically based on vendor id for high realism
    final times = ['10-15 นาที', '15-20 นาที', '5-10 นาที', '20-25 นาที'];
    return times[vendorId % times.length];
  }

  Widget _buildLogo() {
    final logoPath = vendor.logo;
    if (logoPath == null || logoPath.isEmpty) {
      return Container(
        color: const Color(0xFFF3F4F6),
        alignment: Alignment.center,
        child: const Icon(Icons.storefront_rounded, color: AppTheme.textMediumGray, size: 28),
      );
    } else if (logoPath.startsWith('assets/')) {
      return Image.asset(
        logoPath,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF3F4F6),
          alignment: Alignment.center,
          child: const Icon(Icons.storefront_rounded, color: AppTheme.textMediumGray, size: 28),
        ),
      );
    } else {
      return CachedNetworkImage(
        imageUrl: logoPath,
        fit: BoxFit.cover,
        placeholder: (context, url) => Shimmer(
          child: Container(
            color: const Color(0xFFE5E7EB),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: const Color(0xFFF3F4F6),
          alignment: Alignment.center,
          child: const Icon(Icons.storefront_rounded, color: AppTheme.textMediumGray, size: 28),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final waitTime = _getWaitingTime(vendor.id);
    final isOpen = vendor.isOpen;
    final rating = vendor.rating > 0.0 ? vendor.rating.toStringAsFixed(1) : '4.5';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        ),
        child: Row(
          children: [
            // Vendor Image Logo
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 80,
                width: 80,
                child: Hero(
                  tag: 'vendor_hero_${vendor.id}',
                  child: _buildLogo(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Info Block
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          vendor.name,
                          style: const TextStyle(
                            color: AppTheme.textDarkGray,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOpen
                              ? const Color(0xFFD1FAE5)
                              : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          isOpen ? 'เปิดบริการ' : 'ปิดร้าน',
                          style: TextStyle(
                            color: isOpen
                                ? const Color(0xFF065F46)
                                : const Color(0xFF991B1B),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'ร้านค้าฟู้ดคอร์ตราคากลาง คัดสรรวัตถุดิบสะอาด ปลอดภัย',
                    style: TextStyle(
                      color: AppTheme.textMediumGray,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // Rating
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
                      const SizedBox(width: 16),
                      // Cooking / Waiting Time
                      const Icon(Icons.access_time_rounded, color: AppTheme.textMediumGray, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        waitTime,
                        style: const TextStyle(
                          color: AppTheme.textMediumGray,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

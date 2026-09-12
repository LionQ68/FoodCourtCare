import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class OrderTimelineWidget extends StatelessWidget {
  final String currentStatus;
  final List<Map<String, dynamic>> logs;

  const OrderTimelineWidget({
    super.key,
    required this.currentStatus,
    required this.logs,
  });

  @override
  Widget build(BuildContext context) {
    // Customer-facing steps intentionally group internal payment and KDS states.
    // This keeps the timeline aligned with the four actions customers understand.
    final steps = <Map<String, dynamic>>[
      {
        'statuses': <String>['pending', 'paid'],
        'title': 'สั่งซื้อสินค้า',
        'desc': 'ส่งรายการสั่งซื้อเข้าระบบเรียบร้อย',
      },
      {
        'statuses': <String>['accepted'],
        'title': 'ร้านค้ารับออเดอร์',
        'desc': 'ร้านค้ารับรายการและกำลังจัดเตรียมวัตถุดิบ',
      },
      {
        'statuses': <String>['preparing', 'cooking', 'ready'],
        'title': 'กำลังปรุงอาหาร',
        'desc': 'ร้านค้ากำลังจัดเตรียมและปรุงอาหาร',
      },
      {
        'statuses': <String>['completed', 'served'],
        'title': 'รับอาหารสำเร็จ',
        'desc': 'คุณได้รับอาหารเรียบร้อยแล้ว',
      },
    ];

    // Check if order was cancelled or refunded
    final isCancelled = currentStatus == 'cancelled';
    final isRefunded = currentStatus == 'refunded';

    if (isCancelled || isRefunded) {
      steps.add({
        'statuses': <String>[currentStatus],
        'title': isRefunded ? 'คืนเงินเรียบร้อย' : 'ยกเลิกออเดอร์แล้ว',
        'desc': 'รายการนี้ถูกยกเลิกแล้ว',
      });
    }

    final activeIndex = _determineActiveIndex(currentStatus, steps);

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: steps.length,
        itemBuilder: (context, index) {
          final step = steps[index];
          final stepStatuses = step['statuses'] as List<String>;
          final isCompletedStep = index <= activeIndex;
          final isActiveStep = index == activeIndex;
          final isLast = index == steps.length - 1;

          // Find actual timestamp if logged
          final log = logs.reversed.firstWhere(
            (l) => stepStatuses.contains(
              (l['to_status'] as String? ?? '').toLowerCase(),
            ),
            orElse: () => <String, dynamic>{},
          );
          final timeStr = log.isNotEmpty && log['created_at'] != null
              ? _formatTime(log['created_at'] as String)
              : '';

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline Node Connector Line & Indicator
              Column(
                children: [
                  Container(
                    height: 20,
                    width: 20,
                    decoration: BoxDecoration(
                      color: isActiveStep
                          ? AppTheme.primaryColor
                          : (isCompletedStep
                                ? AppTheme.primaryColor.withValues(alpha: 0.15)
                                : const Color(0xFFF1F5F9)),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCompletedStep
                            ? AppTheme.primaryColor
                            : const Color(0xFFCBD5E1),
                        width: isActiveStep ? 4 : 2,
                      ),
                    ),
                    child: isCompletedStep && !isActiveStep
                        ? const Icon(
                            Icons.check,
                            color: AppTheme.primaryColor,
                            size: 10,
                          )
                        : null,
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 38,
                      color: isCompletedStep
                          ? AppTheme.primaryColor
                          : const Color(0xFFE2E8F0),
                    ),
                ],
              ),
              const SizedBox(width: 14),

              // Title and Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step['title']!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isActiveStep
                            ? AppTheme.primaryColor
                            : (isCompletedStep
                                  ? AppTheme.textDarkGray
                                  : AppTheme.textMediumGray),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step['desc']!,
                      style: TextStyle(
                        fontSize: 11,
                        color: isActiveStep
                            ? AppTheme.textDarkGray
                            : AppTheme.textLightGray,
                        fontWeight: isActiveStep
                            ? FontWeight.w500
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              if (timeStr.isNotEmpty)
                Text(
                  timeStr,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLightGray,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  int _determineActiveIndex(String current, List<Map<String, dynamic>> steps) {
    final curLower = current.toLowerCase();
    for (int i = 0; i < steps.length; i++) {
      final statuses = steps[i]['statuses'] as List<String>;
      if (statuses.contains(curLower)) {
        return i;
      }
    }
    // Fallback logic
    if (curLower == 'refunded' || curLower == 'cancelled')
      return steps.length - 1;
    return 0;
  }

  String _formatTime(String rawDate) {
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}

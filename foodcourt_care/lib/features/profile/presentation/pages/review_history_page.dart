import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_theme.dart';
import '../../../orders/presentation/providers/orders_provider.dart';
import '../../domain/models/customer_review.dart';
import '../providers/review_history_provider.dart';

class ReviewHistoryPage extends ConsumerWidget {
  const ReviewHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewHistoryProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
        ),
        title: const Text(
          'ประวัติการแสดงความคิดเห็น',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: reviews.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
        error: (error, _) => _ErrorState(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(reviewHistoryProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return _EmptyState(onOpenOrders: () => context.push('/orders'));
          }
          return RefreshIndicator(
            color: AppTheme.primaryColor,
            onRefresh: () => ref.refresh(reviewHistoryProvider.future),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _ReviewCard(
                review: items[index],
                onEdit: () => _editReview(context, ref, items[index]),
                onDelete: () => _deleteReview(context, ref, items[index]),
                onVisitVendor: () =>
                    context.push('/vendor/${items[index].vendorId}'),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editReview(
    BuildContext context,
    WidgetRef ref,
    CustomerReview review,
  ) async {
    final result = await showDialog<({int rating, String? comment})>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (dialogContext) => _EditReviewDialog(review: review),
    );
    if (result == null || !context.mounted) return;

    try {
      await ref
          .read(customerReviewRepositoryProvider)
          .updateReview(
            reviewId: review.id,
            rating: result.rating,
            comment: result.comment,
          );
      ref.invalidate(reviewHistoryProvider);
      await ref.read(ordersProvider.notifier).fetchHistoryOrders();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('แก้ไขความคิดเห็นเรียบร้อยแล้ว'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _deleteReview(
    BuildContext context,
    WidgetRef ref,
    CustomerReview review,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (dialogContext) => _DeleteReviewDialog(review: review),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(customerReviewRepositoryProvider).deleteReview(review.id);
      ref.invalidate(reviewHistoryProvider);
      await ref.read(ordersProvider.notifier).fetchHistoryOrders();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('ลบความคิดเห็นแล้ว')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }
}

class _EditReviewDialog extends StatefulWidget {
  final CustomerReview review;

  const _EditReviewDialog({required this.review});

  @override
  State<_EditReviewDialog> createState() => _EditReviewDialogState();
}

class _EditReviewDialogState extends State<_EditReviewDialog> {
  late int _rating;
  late final TextEditingController _controller;

  static const _starLabels = ['แย่มาก', 'แย่', 'พอใช้', 'ดี', 'ดีมาก'];

  @override
  void initState() {
    super.initState();
    _rating = widget.review.rating;
    _controller = TextEditingController(text: widget.review.comment ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 20),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF7ED),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: Color(0xFFFFE5CC),
                    child: Icon(
                      Icons.rate_review_rounded,
                      color: AppTheme.primaryColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'แก้ไขความคิดเห็น',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.review.vendorName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                ],
              ),
            ),
            // Body
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ให้คะแนนร้านค้า',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final value = index + 1;
                      return GestureDetector(
                        onTap: () => setState(() => _rating = value),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            value <= _rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: value <= _rating
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFD1D5DB),
                            size: 40,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      _rating > 0
                          ? _starLabels[_rating - 1]
                          : 'แตะดาวเพื่อให้คะแนน',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: _rating > 0
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: _rating > 0
                            ? const Color(0xFFF59E0B)
                            : AppTheme.textLightGray,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1, color: Color(0xFFF3F4F6)),
                  const SizedBox(height: 18),
                  const Text(
                    'ความคิดเห็น',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _controller,
                    maxLines: 4,
                    maxLength: 500,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textDarkGray,
                    ),
                    decoration: InputDecoration(
                      hintText: 'อาหารและการบริการเป็นอย่างไรบ้าง?',
                      hintStyle: const TextStyle(
                        color: AppTheme.textLightGray,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppTheme.primaryColor,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textMediumGray,
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('ยกเลิก'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _rating == 0
                          ? null
                          : () {
                              final text = _controller.text.trim();
                              Navigator.of(context).pop((
                                rating: _rating,
                                comment: text.isEmpty ? null : text,
                              ));
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        disabledBackgroundColor: const Color(0xFFE5E7EB),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('บันทึก'),
                    ),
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

class _DeleteReviewDialog extends StatelessWidget {
  final CustomerReview review;

  const _DeleteReviewDialog({required this.review});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      child: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 20),
              decoration: const BoxDecoration(
                color: Color(0xFFFEF2F2),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: Color(0xFFFFE4E6),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'ลบความคิดเห็น',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                ],
              ),
            ),
            // Body
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Column(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.redAccent,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'ต้องการลบความคิดเห็นสำหรับ\n"${review.vendorName}" ใช่หรือไม่?',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textDarkGray,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'การกระทำนี้ไม่สามารถยกเลิกได้',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                ],
              ),
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textMediumGray,
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('ยกเลิก'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('ลบความคิดเห็น'),
                    ),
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

class _ReviewCard extends StatelessWidget {
  final CustomerReview review;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onVisitVendor;

  const _ReviewCard({
    required this.review,
    required this.onEdit,
    required this.onDelete,
    required this.onVisitVendor,
  });

  @override
  Widget build(BuildContext context) {
    final createdAt = DateTime.tryParse(review.createdAt)?.toLocal();
    final dateText = createdAt == null ? '-' : _formatThaiDate(createdAt);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFFFF3E8),
                foregroundColor: AppTheme.primaryColor,
                child: Icon(Icons.storefront_rounded),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.vendorName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'ออเดอร์ #${review.orderNumber.isEmpty ? review.orderId : review.orderNumber}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'จัดการความคิดเห็น',
                color: Colors.white,
                surfaceTintColor: Colors.transparent,
                elevation: 4,
                shadowColor: Colors.black.withValues(alpha: 0.15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    height: 40,
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppTheme.textDarkGray,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'แก้ไข',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(height: 1),
                  const PopupMenuItem(
                    value: 'delete',
                    height: 40,
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Colors.redAccent,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'ลบ',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ...List.generate(
                5,
                (index) => Icon(
                  index < review.rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: const Color(0xFFF59E0B),
                  size: 21,
                ),
              ),
              const Spacer(),
              Text(
                dateText,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMediumGray,
                ),
              ),
              if (review.isEdited) ...[
                const SizedBox(width: 6),
                const Text(
                  '• แก้ไขแล้ว',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            (review.comment ?? '').trim().isEmpty
                ? 'ไม่มีข้อความแสดงความคิดเห็น'
                : review.comment!.trim(),
            style: TextStyle(
              color: (review.comment ?? '').trim().isEmpty
                  ? AppTheme.textMediumGray
                  : AppTheme.textDarkGray,
              fontStyle: (review.comment ?? '').trim().isEmpty
                  ? FontStyle.italic
                  : FontStyle.normal,
              height: 1.45,
            ),
          ),
          if ((review.vendorReply ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'ร้านค้าตอบกลับ: ${review.vendorReply!.trim()}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: review.vendorId > 0 ? onVisitVendor : null,
              icon: const Icon(Icons.storefront_outlined, size: 18),
              label: const Text('เยี่ยมชมร้านค้า'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatThaiDate(DateTime value) {
    const months = [
      'ม.ค.',
      'ก.พ.',
      'มี.ค.',
      'เม.ย.',
      'พ.ค.',
      'มิ.ย.',
      'ก.ค.',
      'ส.ค.',
      'ก.ย.',
      'ต.ค.',
      'พ.ย.',
      'ธ.ค.',
    ];
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '${value.day} ${months[value.month - 1]} ${value.year + 543} • $hour:$minute';
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onOpenOrders;

  const _EmptyState({required this.onOpenOrders});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.rate_review_outlined,
            size: 64,
            color: AppTheme.textLightGray,
          ),
          const SizedBox(height: 14),
          const Text(
            'ยังไม่มีประวัติความคิดเห็น',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          const SizedBox(height: 6),
          const Text(
            'คุณสามารถให้คะแนนร้านค้าได้จากออเดอร์ที่เสร็จสิ้นแล้ว',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMediumGray),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onOpenOrders,
            child: const Text('ดูประวัติออเดอร์'),
          ),
        ],
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 54,
            color: Colors.redAccent,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: const Text('ลองอีกครั้ง')),
        ],
      ),
    ),
  );
}

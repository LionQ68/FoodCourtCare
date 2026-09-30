import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../../vendor/presentation/providers/vendor_provider.dart';
import '../../domain/models/order_model.dart';
import '../providers/orders_provider.dart';

Future<void> showOrderReviewSheet(BuildContext context, OrderModel order) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OrderReviewSheet(order: order),
  );
}

class _OrderReviewSheet extends ConsumerStatefulWidget {
  final OrderModel order;

  const _OrderReviewSheet({required this.order});

  @override
  ConsumerState<_OrderReviewSheet> createState() => _OrderReviewSheetState();
}

class _OrderReviewSheetState extends ConsumerState<_OrderReviewSheet> {
  late int _rating;
  late final TextEditingController _commentController;

  @override
  void initState() {
    super.initState();
    _rating = widget.order.review?.rating ?? 0;
    _commentController = TextEditingController(
      text: widget.order.review?.comment ?? '',
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String get _ratingLabel => switch (_rating) {
    1 => 'ควรปรับปรุง',
    2 => 'พอใช้',
    3 => 'ดี',
    4 => 'ดีมาก',
    5 => 'ยอดเยี่ยม',
    _ => 'แตะดาวเพื่อให้คะแนน',
  };

  Future<void> _submit() async {
    if (_rating == 0) return;
    final comment = _commentController.text.trim();
    final success = await ref
        .read(ordersProvider.notifier)
        .saveReview(
          orderId: widget.order.id,
          reviewId: widget.order.review?.id,
          rating: _rating,
          comment: comment.isEmpty ? null : comment,
        );
    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(ordersProvider).errorMessage ?? 'ไม่สามารถบันทึกคะแนนได้',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    _refreshVendorRating();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('บันทึกคะแนนร้านอาหารเรียบร้อยแล้ว'),
        backgroundColor: Color(0xFF10B981),
      ),
    );
  }

  Future<void> _delete() async {
    final review = widget.order.review;
    if (review == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ลบคะแนนร้านอาหาร'),
        content: const Text('ต้องการลบคะแนนและความคิดเห็นนี้ใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'ลบคะแนน',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(ordersProvider.notifier)
        .deleteReview(orderId: widget.order.id, reviewId: review.id);
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(ordersProvider).errorMessage ?? 'ไม่สามารถลบคะแนนได้',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    _refreshVendorRating();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('ลบคะแนนร้านอาหารแล้ว')));
  }

  void _refreshVendorRating() {
    final vendorId = widget.order.vendor?.id ?? 0;
    if (vendorId <= 0) return;
    ref.invalidate(vendorDetailProvider(vendorId));
    ref.invalidate(vendorReviewsProvider(vendorId));
    ref.invalidate(popularVendorsProvider);
    ref.invalidate(allVendorsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(ordersProvider).isLoading;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Center(
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 560),
          margin: EdgeInsets.only(top: 40, bottom: bottomInset),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'ให้คะแนนร้านอาหาร',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.order.vendor?.name ?? 'ร้านอาหาร'} • ออเดอร์ #${widget.order.orderNumber}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textMediumGray,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final value = index + 1;
                    return Semantics(
                      button: true,
                      label: 'ให้ $value ดาว',
                      child: IconButton(
                        onPressed: isLoading
                            ? null
                            : () => setState(() => _rating = value),
                        icon: Icon(
                          value <= _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: const Color(0xFFFBBF24),
                          size: 42,
                        ),
                      ),
                    );
                  }),
                ),
                Text(
                  _ratingLabel,
                  style: TextStyle(
                    color: _rating == 0
                        ? AppTheme.textMediumGray
                        : AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _commentController,
                  maxLength: 500,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'ความคิดเห็น (ไม่บังคับ)',
                    hintText: 'อาหารและการบริการเป็นอย่างไรบ้าง?',
                    alignLabelWithHint: true,
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: isLoading || _rating == 0 ? null : _submit,
                    icon: isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      widget.order.review == null
                          ? 'ส่งคะแนน'
                          : 'บันทึกการแก้ไข',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE5E7EB),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                if (widget.order.review != null) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: isLoading ? null : _delete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('ลบคะแนนนี้'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

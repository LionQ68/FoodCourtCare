import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/vendor/domain/models/vendor.dart';
import '../../features/vendor/presentation/providers/vendor_admin_provider.dart';
import '../../theme/app_theme.dart';

class VendorReviewsPage extends ConsumerStatefulWidget {
  const VendorReviewsPage({super.key});

  @override
  ConsumerState<VendorReviewsPage> createState() => _VendorReviewsPageState();
}

class _VendorReviewsPageState extends ConsumerState<VendorReviewsPage> {
  bool _awaitingOnly = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(vendorAdminProvider.notifier).fetchReviews(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vendorAdminProvider);

    return ColoredBox(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          _buildHeader(state.isLoading),
          Expanded(
            child: state.reviews.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
              error: (error, stackTrace) => _buildError(error),
              data: (reviews) => _buildContent(reviews),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isLoading) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'คะแนนและรีวิวร้านค้า',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDarkGray,
              ),
            ),
          ),
          IconButton(
            tooltip: 'รีเฟรชรายการ',
            onPressed: isLoading
                ? null
                : () => ref.read(vendorAdminProvider.notifier).fetchReviews(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 12),
          const Text('โหลดรีวิวไม่สำเร็จ'),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () =>
                ref.read(vendorAdminProvider.notifier).fetchReviews(),
            child: const Text('ลองใหม่'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(VendorReviews reviews) {
    final visibleReviews = _awaitingOnly
        ? reviews.reviews
              .where((review) => (review.vendorReply ?? '').trim().isEmpty)
              .toList()
        : reviews.reviews;

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: () => ref.read(vendorAdminProvider.notifier).fetchReviews(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
        children: [
          _buildSummary(reviews),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text('ทั้งหมด ${reviews.count}'),
                selected: !_awaitingOnly,
                onSelected: (_) => setState(() => _awaitingOnly = false),
                selectedColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                labelStyle: TextStyle(
                  color: !_awaitingOnly
                      ? AppTheme.primaryColor
                      : AppTheme.textMediumGray,
                  fontWeight: FontWeight.w600,
                ),
              ),
              ChoiceChip(
                label: Text('รอการตอบ ${reviews.awaitingReply}'),
                selected: _awaitingOnly,
                onSelected: (_) => setState(() => _awaitingOnly = true),
                selectedColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                labelStyle: TextStyle(
                  color: _awaitingOnly
                      ? AppTheme.primaryColor
                      : AppTheme.textMediumGray,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (visibleReviews.isEmpty)
            _buildEmptyState()
          else
            for (final review in visibleReviews) ...[
              _buildReviewCard(review),
              const SizedBox(height: 14),
            ],
        ],
      ),
    );
  }

  Widget _buildSummary(VendorReviews reviews) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 720;
        final cards = [
          _SummaryCard(
            icon: Icons.star_rounded,
            iconColor: const Color(0xFFF59E0B),
            label: 'คะแนนเฉลี่ย',
            value: reviews.count == 0
                ? '-'
                : reviews.average.toStringAsFixed(1),
          ),
          _SummaryCard(
            icon: Icons.rate_review_outlined,
            iconColor: const Color(0xFF3B82F6),
            label: 'รีวิวทั้งหมด',
            value: '${reviews.count} รายการ',
          ),
          _SummaryCard(
            icon: Icons.mark_chat_unread_outlined,
            iconColor: AppTheme.primaryColor,
            label: 'รอการตอบกลับ',
            value: '${reviews.awaitingReply} รายการ',
          ),
        ];
        if (compact) {
          return Column(
            children: [
              for (final card in cards) ...[
                card,
                if (card != cards.last) const SizedBox(height: 10),
              ],
            ],
          );
        }
        return Row(
          children: [
            for (final card in cards) ...[
              Expanded(child: card),
              if (card != cards.last) const SizedBox(width: 14),
            ],
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 64),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Icon(
            _awaitingOnly ? Icons.task_alt_rounded : Icons.rate_review_outlined,
            size: 52,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            _awaitingOnly ? 'ตอบกลับรีวิวครบแล้ว' : 'ยังไม่มีรีวิวจากลูกค้า',
            style: const TextStyle(color: AppTheme.textMediumGray),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(VendorReview review) {
    final reply = (review.vendorReply ?? '').trim();
    final comment = (review.comment ?? '').trim();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                child: Text(
                  review.userName.isEmpty
                      ? 'ล'
                      : review.userName.characters.first,
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        ...List.generate(
                          5,
                          (index) => Icon(
                            index < review.rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: const Color(0xFFF59E0B),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDate(review.createdAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                        if (review.isEdited) ...[
                          const SizedBox(width: 6),
                          const Text(
                            'แก้ไขแล้ว',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMediumGray,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if ((review.orderNumber ?? '').isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '#${review.orderNumber}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            comment.isEmpty ? 'ไม่ได้เขียนความคิดเห็น' : comment,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: comment.isEmpty
                  ? AppTheme.textMediumGray
                  : AppTheme.textDarkGray,
              fontStyle: comment.isEmpty ? FontStyle.italic : FontStyle.normal,
            ),
          ),
          const SizedBox(height: 16),
          if (reply.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.storefront_rounded,
                        size: 17,
                        color: AppTheme.primaryColor,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'คำตอบจากร้านค้า',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    reply,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (reply.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _deleteReply(review),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('ลบคำตอบ'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                  ),
                ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: () => _openReplyDialog(review),
                icon: Icon(
                  reply.isEmpty ? Icons.reply_rounded : Icons.edit_outlined,
                  size: 18,
                ),
                label: Text(reply.isEmpty ? 'ตอบกลับ' : 'แก้ไขคำตอบ'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openReplyDialog(VendorReview review) async {
    final controller = TextEditingController(text: review.vendorReply ?? '');
    final response = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          (review.vendorReply ?? '').trim().isEmpty
              ? 'ตอบกลับรีวิว'
              : 'แก้ไขคำตอบ',
        ),
        content: SizedBox(
          width: 520,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 1000,
            minLines: 4,
            maxLines: 7,
            decoration: const InputDecoration(
              hintText: 'ขอบคุณลูกค้า หรือชี้แจงรายละเอียดอย่างสุภาพ',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.of(dialogContext).pop(value);
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('บันทึกคำตอบ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (response == null || !mounted) return;

    final success = await ref
        .read(vendorAdminProvider.notifier)
        .saveReviewResponse(review.id, response);
    if (!mounted) return;
    _showResult(
      success,
      success
          ? 'บันทึกคำตอบแล้ว'
          : ref.read(vendorAdminProvider).errorMessage ??
                'บันทึกคำตอบไม่สำเร็จ',
    );
  }

  Future<void> _deleteReply(VendorReview review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ลบคำตอบ'),
        content: const Text('ต้องการลบคำตอบของร้านในรีวิวนี้ใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('ลบคำตอบ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(vendorAdminProvider.notifier)
        .deleteReviewResponse(review.id);
    if (!mounted) return;
    _showResult(
      success,
      success
          ? 'ลบคำตอบแล้ว'
          : ref.read(vendorAdminProvider).errorMessage ?? 'ลบคำตอบไม่สำเร็จ',
    );
  }

  void _showResult(bool success, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? const Color(0xFF10B981) : Colors.redAccent,
      ),
    );
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';
    return '${date.day}/${date.month}/${date.year + 543}';
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _SummaryCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

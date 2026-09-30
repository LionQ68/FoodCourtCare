import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/admin/domain/models/admin_review.dart';
import '../../features/admin/presentation/providers/admin_provider.dart';
import '../../theme/app_theme.dart';

class AdminReviewsPage extends ConsumerStatefulWidget {
  const AdminReviewsPage({super.key});

  @override
  ConsumerState<AdminReviewsPage> createState() => _AdminReviewsPageState();
}

class _AdminReviewsPageState extends ConsumerState<AdminReviewsPage> {
  final _searchController = TextEditingController();
  String _status = 'all';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(adminProvider.notifier).fetchReviews());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text(
          'จัดการคะแนนและรีวิว',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'รีเฟรชรายการ',
            onPressed: state.isLoading
                ? null
                : () => ref.read(adminProvider.notifier).fetchReviews(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: state.reviews.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
        error: (error, stackTrace) => _buildError(),
        data: _buildContent,
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 12),
          const Text('โหลดข้อมูลรีวิวไม่สำเร็จ'),
          TextButton(
            onPressed: () => ref.read(adminProvider.notifier).fetchReviews(),
            child: const Text('ลองใหม่'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(AdminReviews data) {
    final query = _searchController.text.trim().toLowerCase();
    final reviews = data.reviews.where((review) {
      final statusMatches = switch (_status) {
        'published' => !review.isDeleted && !review.isHidden,
        'hidden' => !review.isDeleted && review.isHidden,
        'deleted' => review.isDeleted,
        _ => true,
      };
      if (!statusMatches) return false;
      if (query.isEmpty) return true;
      return review.userName.toLowerCase().contains(query) ||
          review.vendorName.toLowerCase().contains(query) ||
          (review.orderNumber ?? '').toLowerCase().contains(query) ||
          (review.comment ?? '').toLowerCase().contains(query);
    }).toList();

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: () => ref.read(adminProvider.notifier).fetchReviews(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
        children: [
          _buildSummary(data.summary),
          const SizedBox(height: 18),
          _buildFilters(data.summary),
          const SizedBox(height: 18),
          if (reviews.isEmpty)
            _buildEmpty()
          else
            for (final review in reviews) ...[
              _buildReviewCard(review),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _buildSummary(AdminReviewSummary summary) {
    final entries = [
      (
        Icons.star_rounded,
        const Color(0xFFF59E0B),
        'คะแนนเฉลี่ย',
        summary.total == 0 ? '-' : summary.average.toStringAsFixed(1),
      ),
      (
        Icons.rate_review_outlined,
        const Color(0xFF3B82F6),
        'รีวิวที่เผยแพร่',
        '${summary.published}',
      ),
      (
        Icons.visibility_off_outlined,
        const Color(0xFFF97316),
        'ซ่อนจากหน้าร้าน',
        '${summary.hidden}',
      ),
      (
        Icons.delete_outline_rounded,
        const Color(0xFFEF4444),
        'ลบแบบ Soft Delete',
        '${summary.deleted}',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cardWidth = width >= 1000
            ? (width - 42) / 4
            : width >= 600
            ? (width - 14) / 2
            : width;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final entry in entries)
              SizedBox(
                width: cardWidth,
                child: _SummaryCard(
                  icon: entry.$1,
                  color: entry.$2,
                  label: entry.$3,
                  value: entry.$4,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFilters(AdminReviewSummary summary) {
    final filters = [
      ('all', 'ทั้งหมด', summary.total + summary.deleted),
      ('published', 'เผยแพร่', summary.published),
      ('hidden', 'ซ่อนแล้ว', summary.hidden),
      ('deleted', 'ถังขยะ', summary.deleted),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ค้นหาชื่อลูกค้า ร้านค้า ออเดอร์ หรือความคิดเห็น...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final filter in filters)
                  ChoiceChip(
                    label: Text('${filter.$2} ${filter.$3}'),
                    selected: _status == filter.$1,
                    onSelected: (_) => setState(() => _status = filter.$1),
                    selectedColor: AppTheme.primaryColor.withValues(
                      alpha: 0.12,
                    ),
                    labelStyle: TextStyle(
                      color: _status == filter.$1
                          ? AppTheme.primaryColor
                          : AppTheme.textMediumGray,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 70),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Icon(Icons.reviews_outlined, size: 54, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          const Text(
            'ไม่พบรีวิวที่ตรงกับตัวกรอง',
            style: TextStyle(color: AppTheme.textMediumGray),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(AdminReview review) {
    final comment = (review.comment ?? '').trim();
    final reply = (review.vendorReply ?? '').trim();
    return Opacity(
      opacity: review.isDeleted ? 0.68 : 1,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  review.vendorName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                _statusChip(review),
                if ((review.orderNumber ?? '').isNotEmpty)
                  Text(
                    '#${review.orderNumber}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  review.userName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(width: 10),
                ...List.generate(
                  5,
                  (index) => Icon(
                    index < review.rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 18,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDate(review.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              comment.isEmpty ? 'ไม่ได้เขียนความคิดเห็น' : comment,
              style: TextStyle(
                height: 1.5,
                color: comment.isEmpty
                    ? AppTheme.textMediumGray
                    : AppTheme.textDarkGray,
                fontStyle: comment.isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
            if (reply.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'คำตอบร้านค้า: $reply',
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
              ),
            ],
            if ((review.moderationNote ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'หมายเหตุ Admin: ${review.moderationNote}',
                style: const TextStyle(fontSize: 12, color: Colors.redAccent),
              ),
            ],
            const Divider(height: 28),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: review.isDeleted
                    ? [
                        OutlinedButton.icon(
                          onPressed: () => _restore(review),
                          icon: const Icon(Icons.restore_rounded, size: 18),
                          label: const Text('กู้คืนรีวิว'),
                        ),
                      ]
                    : [
                        OutlinedButton.icon(
                          onPressed: () => _delete(review),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('ลบ'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: review.isHidden
                              ? () => _publish(review)
                              : () => _hide(review),
                          icon: Icon(
                            review.isHidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 18,
                          ),
                          label: Text(
                            review.isHidden ? 'เผยแพร่' : 'ซ่อนรีวิว',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: review.isHidden
                                ? const Color(0xFF10B981)
                                : const Color(0xFFF97316),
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

  Widget _statusChip(AdminReview review) {
    final (label, color) = review.isDeleted
        ? ('ลบแล้ว', const Color(0xFFEF4444))
        : review.isHidden
        ? ('ซ่อน', const Color(0xFFF97316))
        : ('เผยแพร่', const Color(0xFF10B981));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _hide(AdminReview review) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ซ่อนรีวิว'),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 1000,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'เหตุผลการซ่อน (ไม่บังคับ)',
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
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF97316),
            ),
            child: const Text('ซ่อนรีวิว'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note == null || !mounted) return;
    await _moderate(review.id, 'hidden', note: note.trim());
  }

  Future<void> _publish(AdminReview review) async {
    await _moderate(review.id, 'published');
  }

  Future<void> _moderate(int id, String status, {String? note}) async {
    final success = await ref
        .read(adminProvider.notifier)
        .moderateReview(id, status, note: note);
    if (!mounted) return;
    _showResult(
      success,
      success
          ? (status == 'hidden' ? 'ซ่อนรีวิวแล้ว' : 'เผยแพร่รีวิวแล้ว')
          : ref.read(adminProvider).errorMessage ?? 'ปรับสถานะไม่สำเร็จ',
    );
  }

  Future<void> _delete(AdminReview review) async {
    final confirmed = await _confirm(
      'ลบรีวิวแบบ Soft Delete',
      'รีวิวจะหายจากหน้าร้าน แต่ Admin ยังสามารถกู้คืนได้',
    );
    if (!confirmed || !mounted) return;
    final success = await ref
        .read(adminProvider.notifier)
        .deleteReview(review.id);
    if (!mounted) return;
    _showResult(
      success,
      success
          ? 'ลบรีวิวแบบ Soft Delete แล้ว'
          : ref.read(adminProvider).errorMessage ?? 'ลบรีวิวไม่สำเร็จ',
    );
  }

  Future<void> _restore(AdminReview review) async {
    final success = await ref
        .read(adminProvider.notifier)
        .restoreReview(review.id);
    if (!mounted) return;
    _showResult(
      success,
      success
          ? 'กู้คืนรีวิวแล้ว'
          : ref.read(adminProvider).errorMessage ?? 'กู้คืนรีวิวไม่สำเร็จ',
    );
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('ยกเลิก'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                ),
                child: const Text('ยืนยัน'),
              ),
            ],
          ),
        ) ??
        false;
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
  final Color color;
  final String label;
  final String value;

  const _SummaryCard({
    required this.icon,
    required this.color,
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
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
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

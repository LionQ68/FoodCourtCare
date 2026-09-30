import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/vendor/presentation/providers/vendor_admin_provider.dart';
import '../../theme/app_theme.dart';

class VendorPaymentReviews extends ConsumerStatefulWidget {
  const VendorPaymentReviews({super.key});
  @override
  ConsumerState<VendorPaymentReviews> createState() =>
      _VendorPaymentReviewsState();
}

class _VendorPaymentReviewsState extends ConsumerState<VendorPaymentReviews> {
  Timer? _timer;
  List<Map<String, dynamic>> _items = [];
  bool _loading = false, _busy = false, _error = false;
  bool _expanded = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading || !mounted) return;
    _loading = true;
    final user = ref.read(authProvider)?.id;
    try {
      final data =
          (await ref.read(apiClientProvider).dio.get('/vendor/payment-reviews'))
                  .data['data']
              as List;
      if (mounted && ref.read(authProvider)?.id == user) {
        setState(() {
          _items = data.map((e) => Map<String, dynamic>.from(e)).toList();
          _error = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      _loading = false;
    }
  }

  Future<void> _review(Map<String, dynamic> item) async {
    if (_busy) return;
    setState(() => _busy = true);
    final user = ref.read(authProvider)?.id;
    final api = ref.read(apiClientProvider).dio;
    try {
      final bytes = (await api.get<List<int>>(
        '/vendor/payment-reviews/${item['id']}/slip',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
      if (!mounted || ref.read(authProvider)?.id != user) return;
      final note = TextEditingController();
      final decision = await showDialog<bool>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: AppTheme.primaryColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ตรวจสอบสลิปการชำระเงิน',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            Text(
                              'ยอด ${item['amount']} ${item['currency']}  •  ${item['customer'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMediumGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Body
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Account info
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.account_balance_rounded,
                                size: 16,
                                color: AppTheme.textMediumGray,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'บัญชีรับเงิน: ${item['receiver']?['account_name'] ?? ''}  ${item['receiver']?['account_number'] ?? ''}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMediumGray,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Slip image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxHeight: 360),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFE5E7EB),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: InteractiveViewer(
                              maxScale: 5,
                              child: Image.memory(
                                Uint8List.fromList(bytes),
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Warning
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.red.shade100),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: Colors.red.shade700,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'ตรวจสอบยอดเงินจริงในบัญชีก่อนยืนยัน ไม่ใช่ดูเพียงรูปสลิป',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Note field
                        TextField(
                          controller: note,
                          maxLength: 255,
                          decoration: InputDecoration(
                            labelText: 'เลขอ้างอิง (ไม่บังคับ) / เหตุผลปฏิเสธ',
                            helperText:
                                'ยืนยันได้ทันที • หากปฏิเสธให้กรอกเหตุผลอย่างน้อย 3 ตัวอักษร',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF9FAFB),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Actions
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('ยกเลิก'),
                      ),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: () {
                          if (note.text.trim().length >= 3) {
                            Navigator.pop(context, false);
                          }
                        },
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('ปฏิเสธ'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () => Navigator.pop(context, true),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('ยืนยันรับเงินแล้ว'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final text = note.text.trim();
      Future.delayed(const Duration(seconds: 1), note.dispose);
      if (decision == null || !mounted || ref.read(authProvider)?.id != user) {
        return;
      }
      await api.post(
        '/vendor/payment-reviews/${item['id']}/decision',
        data: {
          'attempt_id': item['review']['attempt_id'],
          'approve': decision,
          'note': text,
        },
      );
      if (!mounted || ref.read(authProvider)?.id != user) return;
      await _load();
      ref.read(vendorAdminProvider.notifier).fetchKitchenTickets();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              decision
                  ? 'ยืนยันชำระเงินแล้ว ส่งออเดอร์เข้าคิวครัว'
                  : 'แจ้งลูกค้าให้ตรวจสอบสลิปใหม่แล้ว',
            ),
            backgroundColor: decision ? Colors.green : Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is DioException
                  ? (e.response?.data is Map
                        ? e.response?.data['message']?.toString() ??
                              'ดำเนินการไม่สำเร็จ'
                        : 'ดำเนินการไม่สำเร็จ')
                  : 'โหลดสลิปไม่สำเร็จ',
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = _items.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: hasItems
                ? AppTheme.primaryColor.withValues(alpha: 0.25)
                : const Color(0xFFE5E7EB),
            width: hasItems ? 2 : 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header row — tap to expand/collapse
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  // Icon badge
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: hasItems
                          ? AppTheme.primaryColor.withValues(alpha: 0.12)
                          : const Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.receipt_rounded,
                      size: 18,
                      color: hasItems
                          ? AppTheme.primaryColor
                          : AppTheme.textMediumGray,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Title + subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'สลิปรอยืนยันการชำระเงิน',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: hasItems
                                    ? AppTheme.textDarkGray
                                    : AppTheme.textMediumGray,
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Count badge
                            if (hasItems)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${_items.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5E7EB),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  '0',
                                  style: TextStyle(
                                    color: AppTheme.textMediumGray,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            if (_loading)
                              const Padding(
                                padding: EdgeInsets.only(left: 8),
                                child: SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.5,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasItems
                              ? 'มีสลิปรอตรวจ • ตรวจเงินเข้าก่อนเริ่มปรุง'
                              : 'ยังไม่มีสลิปรอตรวจ • ตรวจเงินเข้าก่อนเริ่มปรุง',
                          style: TextStyle(
                            fontSize: 11,
                            color: hasItems
                                ? AppTheme.primaryColor
                                : AppTheme.textLightGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Error retry
                  if (_error)
                    TextButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded, size: 14),
                      label: const Text(
                        'ลองใหม่',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                  // Chevron
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppTheme.textMediumGray,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // Expandable body: slip cards horizontal list
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: _expanded && hasItems
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: SizedBox(
              height: 140,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => _buildSlipCard(_items[i]),
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildSlipCard(Map<String, dynamic> item) {
    final items = (item['items'] as List? ?? []);
    final itemsText = items
        .map((e) => '${e['quantity']}× ${e['name']}')
        .join('  ·  ');

    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: customer + amount
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 14,
                      color: AppTheme.textMediumGray,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        item['customer']?.toString() ?? 'ลูกค้า',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppTheme.textDarkGray,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Text(
                  '฿${item['amount']}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.green.shade700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Items
          Expanded(
            child: Text(
              itemsText.isEmpty ? '—' : itemsText,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textMediumGray,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 6),
          // Review button
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : () => _review(item),
              icon: const Icon(Icons.image_search_rounded, size: 15),
              label: const Text(
                'ดูสลิปและตรวจสอบ',
                style: TextStyle(fontSize: 12),
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/admin/presentation/providers/admin_provider.dart';
import '../../features/admin/presentation/widgets/admin_stat_card.dart';
import '../../features/admin/presentation/widgets/admin_section_title.dart';
import '../../features/admin/presentation/widgets/admin_status_chip.dart';
import '../../features/admin/presentation/widgets/admin_loading.dart';
import '../../features/admin/presentation/widgets/admin_error_card.dart';
import '../../features/admin/presentation/widgets/admin_empty_state.dart';
import '../../theme/app_theme.dart';

class AdminKitchenPage extends ConsumerStatefulWidget {
  const AdminKitchenPage({super.key});

  @override
  ConsumerState<AdminKitchenPage> createState() => _AdminKitchenPageState();
}

class _AdminKitchenPageState extends ConsumerState<AdminKitchenPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchKitchenTickets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);
    final ticketsAsync = state.kitchenTickets;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'มอนิเตอร์สถานะห้องครัวสด (Realtime Kitchen Monitor)',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppTheme.textDarkGray,
            ),
            onPressed: () =>
                ref.read(adminProvider.notifier).fetchKitchenTickets(),
            tooltip: 'รีเฟรชข้อมูล',
          ),
        ],
      ),
      body: ticketsAsync.when(
        data: (tickets) {
          // Compute status metrics dynamically
          final totalQueue = tickets.length;
          final waiting = tickets
              .where((t) => t['status'] == 'paid' || t['status'] == 'pending')
              .length;
          final preparing = tickets
              .where(
                (t) => t['status'] == 'preparing' || t['status'] == 'accepted',
              )
              .length;
          final ready = tickets.where((t) => t['status'] == 'ready').length;
          final completed = tickets
              .where((t) => t['status'] == 'completed')
              .length;

          // Filter active tickets for KDS grid (exclude served/completed and cancelled)
          final activeTickets = tickets.where((t) {
            final s = t['status']?.toString().toLowerCase() ?? '';
            return s != 'completed' && s != 'cancelled';
          }).toList();

          return Column(
            children: [
              // 1. Kitchen Stats counters header
              Padding(
                padding: const EdgeInsets.only(
                  left: 24.0,
                  right: 24.0,
                  top: 20.0,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth > 1000
                        ? 5
                        : (constraints.maxWidth > 600 ? 3 : 2);
                    return GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: columns == 5 ? 2.5 : 3.0,
                      ),
                      children: [
                        AdminStatCard(
                          label: 'คิวงานรวม',
                          value: '$totalQueue คิว',
                          icon: Icons.queue_play_next_rounded,
                          color: Colors.blue,
                        ),
                        AdminStatCard(
                          label: 'รอเข้าสเตชัน (Waiting)',
                          value: '$waiting คิว',
                          icon: Icons.hourglass_empty_rounded,
                          color: Colors.amber[800]!,
                        ),
                        AdminStatCard(
                          label: 'กำลังทำ (Preparing)',
                          value: '$preparing คิว',
                          icon: Icons.soup_kitchen_rounded,
                          color: Colors.teal,
                        ),
                        AdminStatCard(
                          label: 'ปรุงเสร็จ (Ready)',
                          value: '$ready คิว',
                          icon: Icons.done_all_rounded,
                          color: Colors.green,
                        ),
                        AdminStatCard(
                          label: 'เสิร์ฟวันนี้ (Completed)',
                          value: '$completed คิว',
                          icon: Icons.celebration_rounded,
                          color: Colors.indigo,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // 2. Active Queues Grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle(
                        title:
                            'คิวกำลังปรุงอาหารในทุกร้านค้า (Live Production Queues)',
                        subtitle:
                            'แผงตรวจสอบความหนาแน่นและเวลารอคิวห้องครัวปัจจุบัน',
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: activeTickets.isEmpty
                            ? const AdminEmptyState(
                                icon: Icons.check_circle_outline_rounded,
                                title: 'ไม่มีคิวงานที่ค้างในระบบ',
                                subtitle:
                                    'สเตชันร้านอาหารทุกแห่งจัดการคำสั่งซื้อทั้งหมดหมดเกลี้ยงแล้ว!',
                              )
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final colCount = constraints.maxWidth > 1100
                                      ? 4
                                      : (constraints.maxWidth > 800
                                            ? 3
                                            : (constraints.maxWidth > 550
                                                  ? 2
                                                  : 1));
                                  return GridView.builder(
                                    itemCount: activeTickets.length,
                                    physics: const BouncingScrollPhysics(),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: colCount,
                                          crossAxisSpacing: 16,
                                          mainAxisSpacing: 16,
                                          childAspectRatio: 1.15,
                                        ),
                                    itemBuilder: (context, idx) {
                                      final t = activeTickets[idx];
                                      return _buildKitchenGridCard(t);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const AdminLoading(height: 400),
        error: (err, stack) => AdminErrorCard(
          errorMessage: err.toString(),
          onRetry: () => ref.read(adminProvider.notifier).fetchKitchenTickets(),
        ),
      ),
    );
  }

  Widget _buildKitchenGridCard(Map<String, dynamic> ticket) {
    final orderId = int.tryParse(ticket['id']?.toString() ?? '') ?? 0;
    final rawQueue =
        ticket['queue_display'] ?? ticket['queue_number'] ?? orderId;
    final queue = rawQueue is int
        ? 'Q-${rawQueue.toString().padLeft(3, '0')}'
        : rawQueue.toString();
    final items = ticket['items'] as List? ?? [];
    final stallName =
        ticket['vendor']?['shop_name'] ??
        ticket['vendor']?['name'] ??
        'ร้านอาหาร';
    final status = ticket['status']?.toString() ?? 'pending';
    final createdAtStr = ticket['created_at']?.toString() ?? '';

    Color priorityColor = Colors.blue;
    if (status == 'preparing' || status == 'accepted') {
      priorityColor = Colors.teal;
    } else if (status == 'ready') {
      priorityColor = Colors.orange;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: priorityColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: priorityColor.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: priorityColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'คิว $queue',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: priorityColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stallName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                KdsTimerWidget(createdAtString: createdAtStr),
              ],
            ),
            const Divider(height: 18, color: Color(0xFFF3F4F6)),

            // Items list
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: items.length,
                itemBuilder: (context, idx) {
                  final it = items[idx];
                  final name =
                      it['menu']?['food']?['name'] ??
                      it['menu']?['name'] ??
                      'เมนูอาหาร';
                  final qty = it['quantity'] ?? 1;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                    child: Text(
                      '${qty}x $name',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                },
              ),
            ),

            // Notes indicator
            if (ticket['notes'] != null &&
                ticket['notes'].toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'โน้ต: ${ticket['notes']}',
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 10,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'สถานะการผลิต',
                  style: TextStyle(fontSize: 10, color: AppTheme.textLightGray),
                ),
                AdminStatusChip(status: status, type: 'order'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class KdsTimerWidget extends StatefulWidget {
  final String createdAtString;

  const KdsTimerWidget({super.key, required this.createdAtString});

  @override
  State<KdsTimerWidget> createState() => _KdsTimerWidgetState();
}

class _KdsTimerWidgetState extends State<KdsTimerWidget> {
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calculateElapsed();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _calculateElapsed();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _calculateElapsed() {
    final parsed = DateTime.tryParse(widget.createdAtString);
    if (parsed != null) {
      final diff = DateTime.now().difference(parsed);
      if (mounted) {
        setState(() {
          _elapsed = diff;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mins = _elapsed.inMinutes;
    final secs = _elapsed.inSeconds % 60;
    final display =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    final isLong = mins >= 15;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.access_time_filled_rounded,
          size: 13,
          color: isLong ? Colors.redAccent : AppTheme.textLightGray,
        ),
        const SizedBox(width: 4),
        Text(
          display,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isLong ? Colors.redAccent : AppTheme.textMediumGray,
          ),
        ),
      ],
    );
  }
}

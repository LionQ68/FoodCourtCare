import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';

class AdminApprovalQueue extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final ValueChanged<Map<String, dynamic>> onOpen;
  final ValueChanged<int> onPageChanged;

  const AdminApprovalQueue({
    super.key,
    required this.items,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.onOpen,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 760) {
              return Column(
                key: const Key('approval-mobile-list'),
                children: items
                    .map(
                      (item) => _MobileApprovalCard(
                        item: item,
                        onOpen: () => onOpen(item),
                      ),
                    )
                    .toList(),
              );
            }

            return Scrollbar(
              child: SingleChildScrollView(
                key: const Key('approval-desktop-table'),
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 24,
                  headingRowColor: WidgetStateProperty.all(
                    const Color(0xFFFAFAFA),
                  ),
                  columns: const [
                    DataColumn(label: _Heading('ประเภท')),
                    DataColumn(label: _Heading('รายการ')),
                    DataColumn(label: _Heading('ผู้ยื่น')),
                    DataColumn(label: _Heading('วันที่ส่ง')),
                    DataColumn(label: _Heading('ระยะเวลารอ')),
                    DataColumn(label: _Heading('ความครบถ้วน')),
                    DataColumn(label: _Heading('จัดการ')),
                  ],
                  rows: items
                      .map(
                        (item) => DataRow(
                          cells: [
                            DataCell(_ApprovalType(item: item)),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 190,
                                ),
                                child: Text(
                                  item['name']?.toString() ?? '-',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(item['submitted_by']?.toString() ?? '-'),
                            ),
                            DataCell(
                              Text(
                                _formatDate(item['submitted_at']?.toString()),
                              ),
                            ),
                            DataCell(_WaitingBadge(item: item)),
                            DataCell(_CompletenessBadge(item: item)),
                            DataCell(
                              TextButton(
                                key: Key(
                                  'open-approval-${item['type']}-${item['id']}',
                                ),
                                onPressed: () => onOpen(item),
                                child: const Text(
                                  'ตรวจสอบ',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
            );
          },
        ),
        _PaginationFooter(
          currentPage: currentPage,
          totalPages: totalPages,
          totalItems: totalItems,
          onPageChanged: onPageChanged,
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontWeight: FontWeight.bold));
  }
}

class _MobileApprovalCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onOpen;

  const _MobileApprovalCard({required this.item, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFF3F4F6)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ApprovalType(item: item),
              const Spacer(),
              _WaitingBadge(item: item),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item['name']?.toString() ?? '-',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 5),
          Text(
            'ผู้ยื่น: ${item['submitted_by'] ?? '-'}',
            style: const TextStyle(
              color: AppTheme.textMediumGray,
              fontSize: 12,
            ),
          ),
          Text(
            'ส่งเมื่อ: ${_formatDate(item['submitted_at']?.toString())}',
            style: const TextStyle(
              color: AppTheme.textMediumGray,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _CompletenessBadge(item: item),
              const Spacer(),
              TextButton.icon(
                key: Key('open-approval-${item['type']}-${item['id']}'),
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: const Text('ตรวจสอบรายการ'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApprovalType extends StatelessWidget {
  final Map<String, dynamic> item;

  const _ApprovalType({required this.item});

  @override
  Widget build(BuildContext context) {
    final isVendor = item['type']?.toString() == 'vendor';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isVendor ? Icons.storefront_rounded : Icons.restaurant_menu_rounded,
          size: 16,
          color: isVendor ? Colors.teal : AppTheme.primaryColor,
        ),
        const SizedBox(width: 6),
        Text(
          isVendor ? 'ร้านค้า' : 'เมนูอาหาร',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _WaitingBadge extends StatelessWidget {
  final Map<String, dynamic> item;

  const _WaitingBadge({required this.item});

  @override
  Widget build(BuildContext context) {
    final hours = int.tryParse(item['waiting_hours']?.toString() ?? '') ?? 0;
    final days = hours ~/ 24;
    final color = hours >= 72
        ? Colors.red
        : hours >= 24
        ? Colors.orange
        : AppTheme.textMediumGray;
    return Text(
      days > 0 ? '$days วัน' : '$hours ชั่วโมง',
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
    );
  }
}

class _CompletenessBadge extends StatelessWidget {
  final Map<String, dynamic> item;

  const _CompletenessBadge({required this.item});

  @override
  Widget build(BuildContext context) {
    final isComplete = item['is_complete'] == true;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isComplete ? const Color(0xFFECFDF5) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        isComplete ? 'พร้อมตรวจ' : 'ข้อมูลไม่ครบ',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isComplete ? const Color(0xFF059669) : const Color(0xFFEA580C),
        ),
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final ValueChanged<int> onPageChanged;

  const _PaginationFooter({
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'ทั้งหมด $totalItems รายการ · หน้า $currentPage จาก $totalPages',
              style: const TextStyle(
                color: AppTheme.textMediumGray,
                fontSize: 12,
              ),
            ),
          ),
          IconButton(
            key: const Key('approval-previous-page'),
            tooltip: 'หน้าก่อนหน้า',
            onPressed: currentPage > 1
                ? () => onPageChanged(currentPage - 1)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          IconButton(
            key: const Key('approval-next-page'),
            tooltip: 'หน้าถัดไป',
            onPressed: currentPage < totalPages
                ? () => onPageChanged(currentPage + 1)
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

String _formatDate(String? value) {
  final date = DateTime.tryParse(value ?? '')?.toLocal();
  if (date == null) return '-';
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year + 543} '
      '${two(date.hour)}:${two(date.minute)}';
}

import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class VendorOrderDateSelection {
  final String preset;
  final DateTimeRange? range;

  const VendorOrderDateSelection({required this.preset, this.range});
}

DateTimeRange? resolveVendorOrderDateRange(
  String preset,
  DateTime now, {
  DateTimeRange? customRange,
}) {
  final today = DateUtils.dateOnly(now);
  switch (preset) {
    case 'today':
      return DateTimeRange(start: today, end: today);
    case 'yesterday':
      final day = today.subtract(const Duration(days: 1));
      return DateTimeRange(start: day, end: day);
    case 'week':
      return DateTimeRange(
        start: today.subtract(Duration(days: today.weekday - 1)),
        end: today,
      );
    case 'last_week':
      final thisMonday = today.subtract(Duration(days: today.weekday - 1));
      return DateTimeRange(
        start: thisMonday.subtract(const Duration(days: 7)),
        end: thisMonday.subtract(const Duration(days: 1)),
      );
    case 'month':
      return DateTimeRange(
        start: DateTime(today.year, today.month),
        end: today,
      );
    case 'last_month':
      return DateTimeRange(
        start: DateTime(today.year, today.month - 1),
        end: DateTime(
          today.year,
          today.month,
        ).subtract(const Duration(days: 1)),
      );
    case '3months':
      return DateTimeRange(
        start: DateTime(today.year, today.month - 2),
        end: today,
      );
    case '6months':
      return DateTimeRange(
        start: DateTime(today.year, today.month - 5),
        end: today,
      );
    case 'year':
      return DateTimeRange(start: DateTime(today.year), end: today);
    case 'custom':
      return customRange;
    default:
      return null;
  }
}

class VendorOrderDateRangeDialog extends StatefulWidget {
  final String initialPreset;
  final DateTimeRange? initialRange;
  final DateTime firstDate;
  final DateTime lastDate;

  const VendorOrderDateRangeDialog({
    super.key,
    required this.initialPreset,
    required this.initialRange,
    required this.firstDate,
    required this.lastDate,
  });

  @override
  State<VendorOrderDateRangeDialog> createState() =>
      _VendorOrderDateRangeDialogState();
}

class _VendorOrderDateRangeDialogState
    extends State<VendorOrderDateRangeDialog> {
  static const _monthNames = [
    'มกราคม',
    'กุมภาพันธ์',
    'มีนาคม',
    'เมษายน',
    'พฤษภาคม',
    'มิถุนายน',
    'กรกฎาคม',
    'สิงหาคม',
    'กันยายน',
    'ตุลาคม',
    'พฤศจิกายน',
    'ธันวาคม',
  ];
  static const _weekdays = ['อา', 'จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส'];
  static const _presets = <Map<String, String>>[
    {'id': 'today', 'label': 'วันนี้'},
    {'id': 'yesterday', 'label': 'เมื่อวานนี้'},
    {'id': 'week', 'label': 'สัปดาห์นี้'},
    {'id': 'last_week', 'label': 'สัปดาห์ที่แล้ว'},
    {'id': 'month', 'label': 'เดือนนี้'},
    {'id': 'last_month', 'label': 'เดือนที่แล้ว'},
    {'id': '3months', 'label': '3 เดือน'},
    {'id': '6months', 'label': '6 เดือน'},
    {'id': 'year', 'label': 'ปีนี้'},
    {'id': 'all', 'label': 'ทั้งหมด'},
  ];

  late String _preset;
  DateTime? _start;
  DateTime? _end;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _preset = widget.initialPreset;
    _start = widget.initialRange?.start;
    _end = widget.initialRange?.end;
    final focus = _end ?? _start ?? widget.lastDate;
    _visibleMonth = DateTime(focus.year, focus.month);
  }

  DateTime _dateOnly(DateTime value) => DateUtils.dateOnly(value);

  bool _sameDay(DateTime? left, DateTime right) =>
      left != null && DateUtils.isSameDay(left, right);

  bool _isDisabled(DateTime date) {
    final day = _dateOnly(date);
    return day.isBefore(_dateOnly(widget.firstDate)) ||
        day.isAfter(_dateOnly(widget.lastDate));
  }

  void _selectDay(DateTime date) {
    if (_isDisabled(date)) return;
    final day = _dateOnly(date);
    setState(() {
      _preset = 'custom';
      if (_start == null || _end != null) {
        _start = day;
        _end = null;
      } else if (day.isBefore(_start!)) {
        _end = _start;
        _start = day;
      } else {
        _end = day;
      }
    });
  }

  void _selectPreset(String preset) {
    final range = resolveVendorOrderDateRange(preset, widget.lastDate);
    setState(() {
      _preset = preset;
      _start = range?.start;
      _end = range?.end;
      final focus = _end ?? widget.lastDate;
      _visibleMonth = DateTime(focus.year, focus.month);
    });
  }

  void _moveMonth(int amount) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + amount);
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    if (next.isBefore(firstMonth) || next.isAfter(lastMonth)) return;
    setState(() => _visibleMonth = next);
  }

  String _formatFieldDate(DateTime? date) {
    if (date == null) return '--/--/----';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year + 543}';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 720;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          maxHeight: compact ? 720 : 660,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: compact
                  ? SingleChildScrollView(
                      child: Column(
                        children: [
                          _buildCalendar(),
                          const Divider(height: 1),
                          _buildPresets(wrap: true),
                        ],
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 5, child: _buildCalendar()),
                        const VerticalDivider(width: 1),
                        Expanded(flex: 3, child: _buildPresets()),
                      ],
                    ),
            ),
            const Divider(height: 1),
            Container(
              width: double.infinity,
              color: const Color(0xFFF9FAFB),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: AppTheme.textMediumGray,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'เลือกวันเริ่มต้นและวันสิ้นสุดเพื่อดูรายการออเดอร์และรายรับในช่วงที่ต้องการ',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'ยกเลิก',
                      style: TextStyle(color: AppTheme.textDarkGray),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed:
                        _preset == 'all' || (_start != null && _end != null)
                        ? () => Navigator.of(context).pop(
                            VendorOrderDateSelection(
                              preset: _preset,
                              range: _preset == 'all'
                                  ? null
                                  : DateTimeRange(start: _start!, end: _end!),
                            ),
                          )
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('เสร็จแล้ว'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month);
    final gridStart = firstOfMonth.subtract(
      Duration(days: firstOfMonth.weekday % 7),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _moveMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                color: AppTheme.textDarkGray,
              ),
              Expanded(
                child: Text(
                  '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year + 543}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _moveMonth(1),
                icon: const Icon(Icons.chevron_right_rounded),
                color: AppTheme.textDarkGray,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: _weekdays
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.18,
            ),
            itemCount: 42,
            itemBuilder: (context, index) {
              final date = gridStart.add(Duration(days: index));
              return _buildDay(date);
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _buildDateField('วันเริ่มต้น', _start)),
              const SizedBox(width: 16),
              Expanded(child: _buildDateField('วันสิ้นสุด', _end)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDay(DateTime date) {
    final disabled = _isDisabled(date);
    final inMonth = date.month == _visibleMonth.month;
    final isStart = _sameDay(_start, date);
    final isEnd = _sameDay(_end, date);
    final isEndpoint = isStart || isEnd;
    final inRange =
        _start != null &&
        _end != null &&
        !date.isBefore(_start!) &&
        !date.isAfter(_end!);
    final hasRange =
        _start != null && _end != null && !DateUtils.isSameDay(_start, _end);
    final isToday = DateUtils.isSameDay(date, widget.lastDate);

    return InkWell(
      onTap: disabled ? null : () => _selectDay(date),
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (inRange && hasRange)
            Positioned.fill(
              top: 5,
              bottom: 5,
              child: Align(
                alignment: isStart
                    ? Alignment.centerRight
                    : isEnd
                    ? Alignment.centerLeft
                    : Alignment.center,
                child: FractionallySizedBox(
                  widthFactor: isEndpoint ? 0.5 : 1,
                  heightFactor: 1,
                  child: ColoredBox(
                    color: AppTheme.primaryColor.withValues(alpha: 0.16),
                  ),
                ),
              ),
            ),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isEndpoint ? AppTheme.primaryColor : Colors.transparent,
              shape: BoxShape.circle,
              border: isToday && !isEndpoint
                  ? Border.all(color: AppTheme.primaryColor, width: 1.5)
                  : null,
            ),
            child: Text(
              date.day.toString().padLeft(2, '0'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: isEndpoint ? FontWeight.bold : FontWeight.w500,
                color: disabled
                    ? const Color(0xFFB8BDC6)
                    : isEndpoint
                    ? Colors.white
                    : inMonth
                    ? AppTheme.textDarkGray
                    : AppTheme.textLightGray,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(String label, DateTime? date) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textMediumGray),
        ),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(bottom: 7),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Text(
            _formatFieldDate(date),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDarkGray,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPresets({bool wrap = false}) {
    final children = _presets.map((preset) {
      final selected = _preset == preset['id'];
      return Material(
        color: selected
            ? AppTheme.primaryColor.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: () => _selectPreset(preset['id']!),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              preset['label']!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? AppTheme.primaryColor : AppTheme.textDarkGray,
              ),
            ),
          ),
        ),
      );
    }).toList();

    if (wrap) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(spacing: 6, runSpacing: 6, children: children),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: 2),
      itemBuilder: (_, index) => children[index],
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/nutrition_dashboard_data.dart';

class NutritionHistoryCard extends StatelessWidget {
  final int selectedDays;
  final NutritionHistorySummary summary;
  final List<NutritionHistoryDay> history;
  final NutritionValues goal;
  final ValueChanged<int> onPeriodChanged;

  const NutritionHistoryCard({
    super.key,
    required this.selectedDays,
    required this.summary,
    required this.history,
    required this.goal,
    required this.onPeriodChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.insights_rounded,
                color: AppTheme.primaryColor,
                size: 22,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ประวัติโภชนาการ',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...[7, 14].map(
                (days) => ChoiceChip(
                  label: Text('$days วัน'),
                  selected: selectedDays == days,
                  onSelected: (selected) {
                    if (selected) onPeriodChanged(days);
                  },
                  selectedColor: const Color(0xFFFFEDD5),
                  side: BorderSide(
                    color: selectedDays == days
                        ? AppTheme.primaryColor
                        : const Color(0xFFE5E7EB),
                  ),
                  labelStyle: TextStyle(
                    color: selectedDays == days
                        ? AppTheme.primaryColor
                        : AppTheme.textMediumGray,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: IconButton(
                  key: const ValueKey('open-nutrition-history-calendar'),
                  tooltip: 'เปิดปฏิทินประวัติโภชนาการ',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showNutritionCalendar(
                    context,
                    history: history,
                    goal: goal,
                  ),
                  icon: const Icon(
                    Icons.calendar_month_rounded,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (summary.analyzableDays == 0)
            const _EmptyHistory()
          else ...[
            _EnergyBars(history: history, goal: goal),
            const SizedBox(height: 16),
            const Text(
              'ค่าเฉลี่ยโภชนาการต่อวัน',
              style: TextStyle(
                color: AppTheme.textMediumGray,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 8.0;
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                final width =
                    (constraints.maxWidth - (spacing * (columns - 1))) /
                    columns;
                final metrics = [
                  (
                    'พลังงานเฉลี่ย',
                    '${_format(summary.average.energy)} kcal',
                    const Color(0xFFFF8A00),
                  ),
                  (
                    'โปรตีนเฉลี่ย',
                    '${_format(summary.average.protein)} g',
                    const Color(0xFF3B82F6),
                  ),
                  (
                    'คาร์โบไฮเดรตเฉลี่ย',
                    '${_format(summary.average.carbohydrate)} g',
                    const Color(0xFFF59E0B),
                  ),
                  (
                    'ไขมันเฉลี่ย',
                    '${_format(summary.average.fat)} g',
                    const Color(0xFF10B981),
                  ),
                  (
                    'น้ำตาลเฉลี่ย',
                    '${_format(summary.average.sugar)} g',
                    const Color(0xFFEC4899),
                  ),
                  (
                    'โซเดียมเฉลี่ย',
                    '${_format(summary.average.sodium)} mg',
                    const Color(0xFF6B7280),
                  ),
                ];

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: metrics
                      .map(
                        (metric) => SizedBox(
                          width: width,
                          child: _AverageTile(
                            label: metric.$1,
                            value: metric.$2,
                            color: metric.$3,
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'ค่าเฉลี่ยคำนวณเฉพาะวันที่ทุกรายการมีข้อมูลโภชนาการ ณ เวลาสั่งซื้อหรือบันทึก',
            style: TextStyle(
              fontSize: 11,
              height: 1.4,
              color: AppTheme.textLightGray,
            ),
          ),
        ],
      ),
    );
  }

  static String _format(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }
}

class _NutritionHistoryCalendar extends StatefulWidget {
  final List<NutritionHistoryDay> history;
  final NutritionValues goal;

  const _NutritionHistoryCalendar({required this.history, required this.goal});

  @override
  State<_NutritionHistoryCalendar> createState() =>
      _NutritionHistoryCalendarState();
}

class _NutritionHistoryCalendarState extends State<_NutritionHistoryCalendar> {
  static const _thaiMonths = [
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
  static const _weekdays = ['อา.', 'จ.', 'อ.', 'พ.', 'พฤ.', 'ศ.', 'ส.'];

  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = _latestMonth;
  }

  @override
  void didUpdateWidget(covariant _NutritionHistoryCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final firstMonth = _earliestMonth;
    final lastMonth = _latestMonth;
    if (_visibleMonth.isBefore(firstMonth) ||
        _visibleMonth.isAfter(lastMonth)) {
      _visibleMonth = lastMonth;
    }
  }

  DateTime get _earliestMonth {
    if (widget.history.isEmpty) {
      final today = DateTime.now();
      return DateTime(today.year, today.month);
    }
    final date = widget.history
        .map((day) => day.date)
        .reduce((first, next) => next.isBefore(first) ? next : first);
    return DateTime(date.year, date.month);
  }

  DateTime get _latestMonth {
    if (widget.history.isEmpty) {
      final today = DateTime.now();
      return DateTime(today.year, today.month);
    }
    final date = widget.history
        .map((day) => day.date)
        .reduce((last, next) => next.isAfter(last) ? next : last);
    return DateTime(date.year, date.month);
  }

  bool get _canGoBack => _visibleMonth.isAfter(_earliestMonth);
  bool get _canGoForward => _visibleMonth.isBefore(_latestMonth);

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month);
    final leadingEmptyCells = firstDay.weekday % 7;
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final historyByDate = <String, NutritionHistoryDay>{
      for (final day in widget.history) _dateKey(day.date): day,
    };

    return Container(
      key: const ValueKey('nutrition-history-calendar'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('nutrition-calendar-previous-month'),
                tooltip: 'เดือนก่อนหน้า',
                visualDensity: VisualDensity.compact,
                onPressed: _canGoBack
                    ? () => setState(() {
                        _visibleMonth = DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month - 1,
                        );
                      })
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${_thaiMonths[_visibleMonth.month - 1]} ${_visibleMonth.year + 543}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textDarkGray,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('nutrition-calendar-next-month'),
                tooltip: 'เดือนถัดไป',
                visualDensity: VisualDensity.compact,
                onPressed: _canGoForward
                    ? () => setState(() {
                        _visibleMonth = DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month + 1,
                        );
                      })
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Row(
            children: _weekdays
                .map(
                  (weekday) => Expanded(
                    child: Text(
                      weekday,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.textLightGray,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 42,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.12,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - leadingEmptyCells + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }

              final date = DateTime(
                _visibleMonth.year,
                _visibleMonth.month,
                dayNumber,
              );
              final dateKey = _dateKey(date);
              final historyDay = historyByDate[dateKey];
              final hasRecord = historyDay?.hasOrders ?? false;
              final isToday = date == normalizedToday;

              return InkWell(
                key: ValueKey('nutrition-calendar-day-$dateKey'),
                borderRadius: BorderRadius.circular(10),
                onTap: hasRecord
                    ? () => _showNutritionDayDetails(
                        context,
                        historyDay!,
                        widget.goal,
                      )
                    : null,
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isToday ? const Color(0xFFF0FDF4) : null,
                    borderRadius: BorderRadius.circular(9),
                    border: isToday
                        ? Border.all(color: const Color(0xFF10B981), width: 1.5)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: TextStyle(
                          color: isToday
                              ? const Color(0xFF059669)
                              : (hasRecord
                                    ? AppTheme.textDarkGray
                                    : AppTheme.textLightGray),
                          fontSize: 11,
                          fontWeight: isToday || hasRecord
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (hasRecord)
                        Container(
                          key: ValueKey(
                            'nutrition-calendar-recorded-dot-$dateKey',
                          ),
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        )
                      else
                        const SizedBox(height: 5),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: [
              _CalendarLegend(
                color: AppTheme.primaryColor,
                label: 'มีบันทึกการรับประทาน',
              ),
              _CalendarLegend(
                color: Color(0xFF10B981),
                label: 'วันนี้',
                outlined: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'แตะวันที่มีจุดเพื่อดูรายการอาหาร',
            style: TextStyle(fontSize: 10, color: AppTheme.textLightGray),
          ),
        ],
      ),
    );
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class _CalendarLegend extends StatelessWidget {
  final Color color;
  final String label;
  final bool outlined;

  const _CalendarLegend({
    required this.color,
    required this.label,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            shape: BoxShape.circle,
            border: outlined ? Border.all(color: color, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppTheme.textMediumGray),
        ),
      ],
    );
  }
}

class _EnergyBars extends StatelessWidget {
  final List<NutritionHistoryDay> history;
  final NutritionValues goal;

  const _EnergyBars({required this.history, required this.goal});

  @override
  Widget build(BuildContext context) {
    final visible = history.length > 14
        ? history.sublist(history.length - 14)
        : history;
    final maxEnergy = visible
        .where((day) => day.isAnalyzable)
        .fold<double>(
          goal.energy,
          (value, day) => math.max(value, day.values.energy),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'พลังงานรายวัน (แตะวันที่เพื่อดูรายละเอียด)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppTheme.textMediumGray,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 105,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: visible.map((day) {
              final ratio = maxEnergy > 0
                  ? (day.values.energy / maxEnergy).clamp(0.0, 1.0)
                  : 0.0;
              final barColor = day.isAnalyzable
                  ? AppTheme.primaryColor
                  : (day.hasOrders
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFE5E7EB));
              return Expanded(
                child: InkWell(
                  key: ValueKey(
                    'nutrition-history-day-${day.date.toIso8601String().substring(0, 10)}',
                  ),
                  borderRadius: BorderRadius.circular(6),
                  onTap: day.hasOrders
                      ? () => _showNutritionDayDetails(context, day, goal)
                      : null,
                  child: Tooltip(
                    message: day.isAnalyzable
                        ? '${day.date.day}/${day.date.month}: ${day.values.energy.toInt()} kcal — แตะเพื่อดูรายการ'
                        : (day.hasOrders
                              ? 'ข้อมูลไม่ครบ — แตะเพื่อดูรายการ'
                              : 'ไม่มีรายการ'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: day.isAnalyzable
                                    ? math.max(0.06, ratio)
                                    : 0.06,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: barColor,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${day.date.day}',
                            style: TextStyle(
                              fontSize: 9,
                              color: day.hasOrders
                                  ? AppTheme.primaryColor
                                  : AppTheme.textLightGray,
                              fontWeight: day.hasOrders
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

Future<void> _showNutritionCalendar(
  BuildContext context, {
  required List<NutritionHistoryDay> history,
  required NutritionValues goal,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.82,
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1D5DB),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_rounded,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'ปฏิทินประวัติโภชนาการ',
                            style: TextStyle(
                              color: AppTheme.textDarkGray,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const ValueKey(
                            'close-nutrition-history-calendar',
                          ),
                          tooltip: 'ปิด',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _NutritionHistoryCalendar(history: history, goal: goal),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _showNutritionDayDetails(
  BuildContext context,
  NutritionHistoryDay day,
  NutritionValues goal,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.88,
      child: _NutritionDayDetailsSheet(day: day, goal: goal),
    ),
  );
}

class _NutritionDayDetailsSheet extends StatelessWidget {
  final NutritionHistoryDay day;
  final NutritionValues goal;

  const _NutritionDayDetailsSheet({required this.day, required this.goal});

  static const _thaiMonths = [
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

  String _date(DateTime value) =>
      '${value.day} ${_thaiMonths[value.month - 1]} ${value.year + 543}';

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF9FAFB),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D5DB),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.restaurant_menu_rounded,
                    color: AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'รายละเอียดการรับประทาน',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _date(day.date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'ปิด',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _DailyNutritionSummary(
                    values: day.values,
                    goal: goal,
                    itemCount: day.items.length,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'รายการที่รับประทาน ${day.items.length} รายการ',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (day.items.isEmpty)
                    const _HistoryItemsUnavailable()
                  else
                    ...day.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _NutritionHistoryItemCard(item: item),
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

class _DailyNutritionSummary extends StatelessWidget {
  final NutritionValues values;
  final NutritionValues goal;
  final int itemCount;

  const _DailyNutritionSummary({
    required this.values,
    required this.goal,
    required this.itemCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('daily-nutrition-summary'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFD7AD)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.09),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1E2),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.assessment_rounded,
                  color: AppTheme.primaryColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'โภชนาการรวมของวันเทียบเป้าหมาย',
                      style: TextStyle(
                        color: AppTheme.textDarkGray,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'ยอดรวมจาก $itemCount รายการที่รับประทาน',
                      style: const TextStyle(
                        color: AppTheme.textMediumGray,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 8.0;
              final width = (constraints.maxWidth - spacing) / 2;
              final metrics = [
                (
                  'พลังงาน',
                  values.energy,
                  goal.energy,
                  'kcal',
                  const Color(0xFFFF8A00),
                ),
                (
                  'โปรตีน',
                  values.protein,
                  goal.protein,
                  'g',
                  const Color(0xFF3B82F6),
                ),
                (
                  'คาร์โบไฮเดรต',
                  values.carbohydrate,
                  goal.carbohydrate,
                  'g',
                  const Color(0xFFF59E0B),
                ),
                ('ไขมัน', values.fat, goal.fat, 'g', const Color(0xFF10B981)),
                (
                  'น้ำตาล',
                  values.sugar,
                  goal.sugar,
                  'g',
                  const Color(0xFFEC4899),
                ),
                (
                  'โซเดียม',
                  values.sodium,
                  goal.sodium,
                  'mg',
                  const Color(0xFF6B7280),
                ),
              ];

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: metrics
                    .map(
                      (metric) => SizedBox(
                        width: width,
                        child: _DailyGoalMetric(
                          label: metric.$1,
                          consumed: metric.$2,
                          goal: metric.$3,
                          unit: metric.$4,
                          color: metric.$5,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DailyGoalMetric extends StatelessWidget {
  final String label;
  final double consumed;
  final double goal;
  final String unit;
  final Color color;

  const _DailyGoalMetric({
    required this.label,
    required this.consumed,
    required this.goal,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percent = goal > 0 ? (consumed / goal) * 100 : 0.0;
    final exceeded = percent > 100;
    final statusColor = exceeded ? const Color(0xFFEF4444) : color;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: exceeded ? const Color(0xFFFECACA) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMediumGray,
                    fontSize: 10.5,
                  ),
                ),
              ),
              Text(
                '${percent.round()}%',
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${NutritionHistoryCard._format(consumed)} / '
              '${NutritionHistoryCard._format(goal)} $unit',
              style: const TextStyle(
                color: AppTheme.textDarkGray,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _NutritionHistoryItemCard extends StatelessWidget {
  final NutritionHistoryItem item;

  const _NutritionHistoryItemCard({required this.item});

  String _time(DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} น.';
  }

  Widget _fallbackImage() => Container(
    color: const Color(0xFFFFF7ED),
    alignment: Alignment.center,
    child: const Icon(
      Icons.restaurant_rounded,
      color: AppTheme.primaryColor,
      size: 26,
    ),
  );

  Widget _menuImage() {
    final path = ImagePathResolver.resolve(
      item.imageUrl,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 58,
        height: 58,
        child: path == null
            ? _fallbackImage()
            : ImagePathResolver.isRemote(path)
            ? Image.network(
                path,
                fit: BoxFit.cover,
                webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                errorBuilder: (_, _, _) => _fallbackImage(),
              )
            : Image.asset(
                path,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackImage(),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _menuImage(),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          size: 13,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item.vendorName.isEmpty
                                ? 'ไม่ระบุร้านค้า'
                                : item.vendorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textMediumGray,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.isManual ? 'อาหารจากที่อื่น · บันทึกเอง' : _time(item.completedAt)} • จำนวน ${item.quantity} จาน',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (item.nutrition != null)
            _NutritionMetrics(values: item.nutrition!)
          else
            const Text(
              'รายการนี้ไม่มีข้อมูลโภชนาการ ณ เวลาสั่งซื้อ',
              style: TextStyle(fontSize: 12, color: Color(0xFFD97706)),
            ),
        ],
      ),
    );
  }
}

class _NutritionMetrics extends StatelessWidget {
  final NutritionValues values;

  const _NutritionMetrics({required this.values});

  @override
  Widget build(BuildContext context) {
    final metrics = [
      ('พลังงาน', values.energy, 'kcal', const Color(0xFFFF8A00)),
      ('โปรตีน', values.protein, 'g', const Color(0xFF3B82F6)),
      ('คาร์โบไฮเดรต', values.carbohydrate, 'g', const Color(0xFFF59E0B)),
      ('ไขมัน', values.fat, 'g', const Color(0xFF10B981)),
      ('น้ำตาล', values.sugar, 'g', const Color(0xFFEC4899)),
      ('โซเดียม', values.sodium, 'mg', const Color(0xFF6B7280)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 8.0;
        final width = (constraints.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: width,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: metric.$4.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: metric.$4,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            metric.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.textMediumGray,
                            ),
                          ),
                        ),
                        Text(
                          '${NutritionHistoryCard._format(metric.$2)} ${metric.$3}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _HistoryItemsUnavailable extends StatelessWidget {
  const _HistoryItemsUnavailable();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          'ไม่พบรายละเอียดรายการอาหารของวันนี้',
          style: TextStyle(color: AppTheme.textLightGray, fontSize: 12),
        ),
      ),
    );
  }
}

class _AverageTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _AverageTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMediumGray,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          'เมื่อมีคำสั่งซื้อที่เสร็จสมบูรณ์หรือบันทึกอาหารจากที่อื่น\nประวัติโภชนาการจะแสดงที่นี่',
          textAlign: TextAlign.center,
          style: TextStyle(
            height: 1.5,
            fontSize: 12,
            color: AppTheme.textLightGray,
          ),
        ),
      ),
    );
  }
}

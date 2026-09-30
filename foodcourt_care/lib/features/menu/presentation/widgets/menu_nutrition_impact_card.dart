import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/models/menu_nutrition_impact.dart';

class MenuHealthStatusBanner extends StatelessWidget {
  final MenuHealthAssessment assessment;
  final bool profileComplete;
  final VoidCallback? onTap;

  const MenuHealthStatusBanner({
    super.key,
    required this.assessment,
    required this.profileComplete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final _MenuHealthBannerStyle style;

    if (assessment.hasConflict || assessment.status == 'conflict') {
      final hasAllergy = assessment.allergyConflicts.isNotEmpty;
      style = _MenuHealthBannerStyle(
        key: 'menu-health-status-conflict',
        icon: Icons.dangerous_outlined,
        title: assessment.diseaseConflicts.isNotEmpty
            ? (hasAllergy
                  ? 'พบความเสี่ยงจากโรคประจำตัวและสารก่อภูมิแพ้'
                  : 'ไม่ผ่านเกณฑ์โรคประจำตัวของคุณ')
            : 'พบสารก่อภูมิแพ้ที่ตรงกับโปรไฟล์ของคุณ',
        detail: _conflictReason(assessment),
        foreground: const Color(0xFFB91C1C),
        background: const Color(0xFFFEF2F2),
        border: const Color(0xFFFECACA),
      );
    } else if (assessment.cautions.isNotEmpty ||
        assessment.status == 'caution') {
      style = _MenuHealthBannerStyle(
        key: 'menu-health-status-caution',
        icon: Icons.warning_amber_rounded,
        title: 'รับประทานได้ แต่ควรระวัง',
        detail: assessment.cautions.isEmpty
            ? 'เมนูนี้มีข้อควรระวังตามข้อมูลสุขภาพของคุณ'
            : assessment.cautions.first,
        foreground: const Color(0xFFB45309),
        background: const Color(0xFFFFFBEB),
        border: const Color(0xFFFDE68A),
      );
    } else if (!profileComplete) {
      style = const _MenuHealthBannerStyle(
        key: 'menu-health-status-incomplete',
        icon: Icons.info_outline_rounded,
        title: 'ยังตรวจสอบความเหมาะสมได้ไม่ครบ',
        detail: 'กรุณากรอกโรคประจำตัวและสารก่อภูมิแพ้ในโปรไฟล์สุขภาพ',
        foreground: Color(0xFFB45309),
        background: Color(0xFFFFFBEB),
        border: Color(0xFFFDE68A),
      );
    } else {
      style = const _MenuHealthBannerStyle(
        key: 'menu-health-status-safe',
        icon: Icons.verified_user_outlined,
        title: 'ผ่านการกรองสุขภาพ',
        detail: 'ไม่พบสารก่อภูมิแพ้หรือข้อขัดแย้งกับโรคประจำตัวที่บันทึกไว้',
        foreground: Color(0xFF047857),
        background: Color(0xFFECFDF5),
        border: Color(0xFFA7F3D0),
      );
    }

    return Material(
      key: ValueKey(style.key),
      color: style.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: style.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(style.icon, color: style.foreground, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      style.title,
                      style: TextStyle(
                        color: style.foreground,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      style.detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: style.foreground,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: style.foreground,
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _conflictReason(MenuHealthAssessment assessment) {
    for (final detail in assessment.diseaseConflictDetails) {
      if (detail.reasons.isNotEmpty) {
        return '${detail.disease}: ${detail.reasons.first}';
      }
    }
    if (assessment.diseaseConflicts.isNotEmpty) {
      return '${assessment.diseaseConflicts.first}: แตะเพื่อดูเหตุผลที่ไม่ผ่านเกณฑ์';
    }
    if (assessment.allergyConflicts.isNotEmpty) {
      return assessment.allergyConflicts.first;
    }
    return 'เมนูนี้มีความเสี่ยงตามข้อมูลสุขภาพของคุณ';
  }
}

class _MenuHealthBannerStyle {
  final String key;
  final IconData icon;
  final String title;
  final String detail;
  final Color foreground;
  final Color background;
  final Color border;

  const _MenuHealthBannerStyle({
    required this.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.foreground,
    required this.background,
    required this.border,
  });
}

class MenuNutritionImpactCard extends StatelessWidget {
  final MenuNutritionImpact impact;

  const MenuNutritionImpactCard({super.key, required this.impact});

  static const _metrics = [
    ('calories', 'พลังงาน', 'kcal', Color(0xFFFF8A00)),
    ('protein', 'โปรตีน', 'g', Color(0xFF3B82F6)),
    ('carbohydrate', 'คาร์โบไฮเดรต', 'g', Color(0xFFF59E0B)),
    ('fat', 'ไขมัน', 'g', Color(0xFF10B981)),
    ('sugar', 'น้ำตาล', 'g', Color(0xFFEC4899)),
    ('sodium', 'โซเดียม', 'mg', Color(0xFF6B7280)),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F1F3)),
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
                  'ถ้าสั่งเมนูนี้ โภชนาการวันนี้จะเป็นเท่าไร',
                  style: TextStyle(
                    color: AppTheme.textDarkGray,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'คำนวณจากจำนวน ${impact.quantity} จาน และรายการที่รับประทานสำเร็จวันนี้',
            style: const TextStyle(
              color: AppTheme.textMediumGray,
              fontSize: 12,
            ),
          ),
          if (!impact.profileComplete) ...[
            const SizedBox(height: 12),
            _ProfileNotice(),
          ],
          const SizedBox(height: 14),
          if (!impact.nutritionAvailable)
            const _UnavailableNotice()
          else
            Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 320 ? 2 : 1;
                    const spacing = 10.0;
                    final itemWidth =
                        (constraints.maxWidth - (spacing * (columns - 1))) /
                        columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: _metrics
                          .map(
                            (metric) => SizedBox(
                              width: itemWidth,
                              child: _NutrientImpactTile(
                                label: metric.$2,
                                unit: metric.$3,
                                color: metric.$4,
                                today: impact.today[metric.$1] ?? 0,
                                menu: impact.menuNutrition[metric.$1] ?? 0,
                                after: impact.afterMenu[metric.$1] ?? 0,
                                goal: impact.goal[metric.$1] ?? 0,
                                remaining:
                                    impact.remainingAfter[metric.$1] ?? 0,
                                percent: impact.percentAfter[metric.$1] ?? 0,
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                if (impact.menuNutrientValues.length > _metrics.length) ...[
                  const SizedBox(height: 10),
                  _AdditionalNutrients(values: impact.menuNutrientValues),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _AdditionalNutrients extends StatelessWidget {
  final List<MenuNutrientValue> values;

  const _AdditionalNutrients({required this.values});

  static const _primaryCodes = {
    'energy',
    'protein',
    'carbohydrate',
    'fat',
    'sugar',
    'sodium',
  };

  String _number(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    if (value.abs() < 1) return value.toStringAsFixed(3);
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final additional = values
        .where((item) => !_primaryCodes.contains(item.code))
        .toList(growable: false);
    if (additional.isEmpty) return const SizedBox.shrink();

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Material(
        color: Colors.transparent,
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(top: 4),
          iconColor: AppTheme.primaryColor,
          collapsedIconColor: AppTheme.primaryColor,
          title: const Text(
            'ดูรายละเอียดโภชนาการเพิ่มเติม',
            style: TextStyle(
              color: AppTheme.primaryColor,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            'แร่ธาตุ วิตามิน และสารอาหารอื่น ${additional.length} รายการ',
            style: const TextStyle(
              color: AppTheme.textMediumGray,
              fontSize: 10.5,
            ),
          ),
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: additional.indexed.map((entry) {
                  final index = entry.$1;
                  final nutrient = entry.$2;
                  final valueText = nutrient.hasValue
                      ? '${_number(nutrient.value!)} ${nutrient.unit}'
                      : 'ไม่มีผลวิเคราะห์';

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: index == additional.length - 1
                          ? null
                          : const Border(
                              bottom: BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nutrient.nameTh,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                nutrient.name,
                                style: const TextStyle(
                                  color: AppTheme.textMediumGray,
                                  fontSize: 9.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              valueText,
                              style: TextStyle(
                                color: nutrient.hasValue
                                    ? AppTheme.textDarkGray
                                    : AppTheme.textMediumGray,
                                fontSize: 12,
                                fontWeight: nutrient.hasValue
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            if (nutrient.isPartial)
                              const Text(
                                'ข้อมูลบางส่วน',
                                style: TextStyle(
                                  color: Colors.orange,
                                  fontSize: 9,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutrientImpactTile extends StatelessWidget {
  final String label;
  final String unit;
  final Color color;
  final double today;
  final double menu;
  final double after;
  final double goal;
  final double remaining;
  final double percent;

  const _NutrientImpactTile({
    required this.label,
    required this.unit,
    required this.color,
    required this.today,
    required this.menu,
    required this.after,
    required this.goal,
    required this.remaining,
    required this.percent,
  });

  String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final exceeded = remaining < 0;
    final statusColor = exceeded ? Colors.redAccent : color;

    return Container(
      padding: const EdgeInsets.all(12),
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
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${_number(percent)}%',
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            'วันนี้ ${_number(today)} + เมนูนี้ ${_number(menu)} $unit',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppTheme.textMediumGray,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'หลังสั่ง ${_number(after)} / ${_number(goal)} $unit',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            exceeded
                ? 'เกินเป้าหมาย ${_number(remaining.abs())} $unit'
                : 'เหลือ ${_number(remaining)} $unit',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: exceeded ? Colors.redAccent : AppTheme.textMediumGray,
              fontSize: 10.5,
              fontWeight: exceeded ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileNotice extends StatelessWidget {
  const _ProfileNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'โปรไฟล์สุขภาพยังไม่ครบ เป้าหมายนี้เป็นค่าประมาณ กรุณากรอกข้อมูลสุขภาพเพื่อรับเป้าหมายเฉพาะบุคคล',
        style: TextStyle(color: Color(0xFF9A3412), fontSize: 11.5),
      ),
    );
  }
}

class _UnavailableNotice extends StatelessWidget {
  const _UnavailableNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.info_outline_rounded, color: Colors.orange),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'เมนูนี้ยังไม่มีข้อมูลโภชนาการต่อจานที่สมบูรณ์ จึงไม่แสดงค่าประมาณ',
            style: TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
          ),
        ),
      ],
    );
  }
}

class MenuHealthWarningDialog extends StatelessWidget {
  final MenuHealthAssessment assessment;

  const MenuHealthWarningDialog({super.key, required this.assessment});

  @override
  Widget build(BuildContext context) {
    final hasConflict = assessment.hasConflict;
    final color = hasConflict
        ? const Color(0xFFDC2626)
        : const Color(0xFFD97706);

    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: color, size: 42),
      title: Text(
        hasConflict ? 'คำเตือนด้านสุขภาพ' : 'ข้อควรระวังก่อนสั่ง',
        textAlign: TextAlign.center,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (assessment.allergyConflicts.isNotEmpty)
                _WarningGroup(
                  title: 'พบสารก่อภูมิแพ้ที่ตรงกับโปรไฟล์',
                  items: assessment.allergyConflicts,
                  color: const Color(0xFFDC2626),
                ),
              if (assessment.diseaseConflictDetails.isNotEmpty)
                _DiseaseConflictDetails(
                  details: assessment.diseaseConflictDetails,
                )
              else if (assessment.diseaseConflicts.isNotEmpty)
                _WarningGroup(
                  title: 'ไม่ผ่านเกณฑ์สำหรับโรคประจำตัว',
                  items: assessment.diseaseConflicts,
                  color: const Color(0xFFDC2626),
                ),
              if (assessment.cautions.isNotEmpty)
                _WarningGroup(
                  title: 'ข้อควรระวังเพิ่มเติม',
                  items: assessment.cautions,
                  color: const Color(0xFFD97706),
                ),
              const Text(
                'ข้อมูลนี้เป็นคำเตือนจากโปรไฟล์ที่บันทึกไว้ โปรดสอบถามร้านค้าเมื่อไม่แน่ใจเกี่ยวกับส่วนประกอบ',
                style: TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('รับทราบ'),
        ),
      ],
    );
  }
}

class _DiseaseConflictDetails extends StatelessWidget {
  final List<MenuDiseaseConflictDetail> details;

  const _DiseaseConflictDetails({required this.details});

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFDC2626);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'เหตุผลที่ไม่ผ่านเกณฑ์โรคประจำตัว',
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 7),
          ...details.map(
            (detail) => Container(
              key: ValueKey('disease-conflict-${detail.diseaseSlug}'),
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detail.disease,
                    style: const TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...detail.reasons.map(
                    (reason) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '• $reason',
                        style: const TextStyle(fontSize: 12.5, height: 1.35),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DailyNutritionExceedanceDialog extends StatelessWidget {
  final String menuName;
  final int quantity;
  final List<DailyNutritionExceedance> exceedances;
  final bool profileComplete;

  const DailyNutritionExceedanceDialog({
    super.key,
    required this.menuName,
    required this.quantity,
    required this.exceedances,
    required this.profileComplete,
  });

  String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    const warningColor = Color(0xFFDC2626);

    return AlertDialog(
      icon: const Icon(
        Icons.warning_amber_rounded,
        color: warningColor,
        size: 46,
      ),
      title: const Text(
        'โภชนาการจะเกินเป้าหมายต่อวัน',
        textAlign: TextAlign.center,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'หากเพิ่ม $menuName จำนวน $quantity จาน '
                'สารอาหารต่อไปนี้จะสูงกว่าเกณฑ์รายวันของคุณ',
                style: const TextStyle(
                  color: AppTheme.textMediumGray,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              ...exceedances.map(
                (item) => Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${_number(item.percent)}%',
                            style: const TextStyle(
                              color: warningColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'หลังสั่ง ${_number(item.afterMenu)} / '
                        '${_number(item.goal)} ${item.unit}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.isUpperLimit ? 'เกินขีดจำกัด' : 'สูงกว่าเป้าหมาย'} '
                        '${_number(item.excess)} ${item.unit}',
                        style: const TextStyle(
                          color: warningColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                profileComplete
                    ? 'คำนวณจากเป้าหมายในโปรไฟล์สุขภาพและรายการที่รับประทานสำเร็จวันนี้'
                    : 'โปรไฟล์สุขภาพยังไม่ครบ ค่านี้เป็นค่าประมาณ ควรกรอกข้อมูลสุขภาพให้ครบก่อนใช้ประกอบการตัดสินใจ',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textMediumGray,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('กลับไปปรับจำนวน'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: warningColor),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('ยืนยันเพิ่มลงตะกร้า'),
        ),
      ],
    );
  }
}

class _WarningGroup extends StatelessWidget {
  final String title;
  final List<String> items;
  final Color color;

  const _WarningGroup({
    required this.title,
    required this.items,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text('• $item', style: const TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

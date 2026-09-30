import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/nutrition_dashboard_data.dart';

class RecommendedIntakeCard extends StatelessWidget {
  final Demographics demographics;
  final NutritionValues today;
  final NutritionValues goal;
  final DashboardHealthProfileContext profileContext;
  final List<DashboardNutrient> nutrients;
  final EnergyCalculation? energyCalculation;

  const RecommendedIntakeCard({
    super.key,
    required this.demographics,
    required this.today,
    required this.goal,
    required this.profileContext,
    this.nutrients = const [],
    this.energyCalculation,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final nutrientsByCode = {
      for (final nutrient in nutrients) nutrient.code: nutrient,
    };
    const months = [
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
    final dateLabel =
        'วันนี้, ${now.day} ${months[now.month - 1]} ${now.year + 543}';
    final activityThai = {
      'sedentary': 'นั่งทำงานอยู่กับที่ (ไม่ออกกำลังกาย)',
      'lightly_active': 'ออกกำลังกายเบาๆ 1-3 วัน/สัปดาห์',
      'moderately_active': 'ออกกำลังกายปานกลาง 3-5 วัน/สัปดาห์',
      'very_active': 'ออกกำลังกายหนัก 6-7 วัน/สัปดาห์',
      'extra_active': 'ออกกำลังกายหนักมาก/ทำงานใช้แรงงาน',
    };

    final genderThai = {
      'male': 'ชาย',
      'female': 'หญิง',
      'other': 'อื่นๆ',
      'prefer_not_to_say': 'ไม่ระบุ',
    };

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              dateLabel,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textMediumGray,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppTheme.primaryColor,
                size: 22,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'เกณฑ์เป้าหมายโภชนาการของคุณ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // User stats row
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    _buildStatCol(
                      'เพศ',
                      genderThai[demographics.gender.toLowerCase()] ??
                          demographics.gender,
                    ),
                    _buildStatCol('อายุ', '${demographics.age} ปี'),
                    _buildStatCol(
                      'ส่วนสูง',
                      '${demographics.height.toInt()} ซม.',
                    ),
                    _buildStatCol(
                      'น้ำหนัก',
                      '${demographics.weight.toInt()} กก.',
                    ),
                    _buildStatCol('ค่า BMI', '${demographics.bmi}'),
                  ],
                ),
                const Divider(height: 20, color: Color(0xFFE5E7EB)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'การทำกิจกรรม: ',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        activityThai[demographics.activityLevel
                                .toLowerCase()] ??
                            demographics.activityLevel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                    ),
                  ],
                ),
                if (energyCalculation != null) ...[
                  const Divider(height: 20, color: Color(0xFFE5E7EB)),
                  Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    children: [
                      _buildStatCol(
                        'BMR',
                        '${energyCalculation!.bmr.toStringAsFixed(0)} kcal',
                      ),
                      _buildStatCol(
                        'PAL',
                        energyCalculation!.pal.toStringAsFixed(3),
                      ),
                      _buildStatCol(
                        'TDEE',
                        '${energyCalculation!.tdee.toStringAsFixed(0)} kcal',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!profileContext.isComplete) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: const Text(
                'กรุณากรอกโปรไฟล์สุขภาพให้ครบ ค่าเป้าหมายขณะนี้เป็นค่าประมาณจากข้อมูลมาตรฐาน',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Color(0xFF9A3412),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          _buildProfileRow(
            icon: Icons.flag_outlined,
            label: 'เป้าหมายสุขภาพ',
            child: Text(
              profileContext.healthGoalLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDarkGray,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildProfileRow(
            icon: Icons.medical_information_outlined,
            label: 'โรคประจำตัว',
            child: _buildReferenceWrap(
              profileContext.diseases,
              emptyLabel: 'ไม่มี',
              color: const Color(0xFFEF4444),
            ),
          ),
          const SizedBox(height: 12),
          _buildProfileRow(
            icon: Icons.warning_amber_rounded,
            label: 'การแพ้อาหาร',
            child: _buildReferenceWrap(
              profileContext.allergies,
              emptyLabel: 'ไม่มี',
              color: const Color(0xFFF59E0B),
            ),
          ),
          if (profileContext.appliedConditions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'การปรับเกณฑ์ตามโปรไฟล์',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF166534),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...profileContext.appliedConditions.map(
                    (condition) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '• ${condition.name}: ${condition.impact}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push('/profile/health'),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('ดูหรือแก้ไขโปรไฟล์สุขภาพ'),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'โภชนาการที่ได้รับวันนี้เทียบเป้าหมาย',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDarkGray,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '“เป้าหมาย” จะเพิ่มจาก 0→100% • “แนะนำไม่เกิน” จะลดจาก 100→0%',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: AppTheme.textMediumGray,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 420;
              final tileWidth = isNarrow
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildDailyProgressTile(
                    'พลังงาน',
                    today.energy,
                    goal.energy,
                    'kcal',
                    const Color(0xFFF58B1F),
                    tileWidth,
                    Icons.local_fire_department_rounded,
                    nutrientsByCode['energy'],
                  ),
                  _buildDailyProgressTile(
                    'โปรตีน',
                    today.protein,
                    goal.protein,
                    'g',
                    const Color(0xFF3B82F6),
                    tileWidth,
                    Icons.fitness_center_rounded,
                    nutrientsByCode['protein'],
                  ),
                  _buildDailyProgressTile(
                    'คาร์โบไฮเดรต',
                    today.carbohydrate,
                    goal.carbohydrate,
                    'g',
                    const Color(0xFFF59E0B),
                    tileWidth,
                    Icons.grain_rounded,
                    nutrientsByCode['carbohydrate'],
                  ),
                  _buildDailyProgressTile(
                    'ไขมัน',
                    today.fat,
                    goal.fat,
                    'g',
                    const Color(0xFF10B981),
                    tileWidth,
                    Icons.water_drop_outlined,
                    nutrientsByCode['fat'],
                    upperLimitFallback: true,
                  ),
                  _buildDailyProgressTile(
                    'น้ำตาล',
                    today.sugar,
                    goal.sugar,
                    'g',
                    const Color(0xFFEC4899),
                    tileWidth,
                    Icons.cookie_rounded,
                    nutrientsByCode['sugar'],
                    upperLimitFallback: true,
                  ),
                  _buildDailyProgressTile(
                    'โซเดียม',
                    today.sodium,
                    goal.sodium,
                    'mg',
                    const Color(0xFF6B7280),
                    tileWidth,
                    Icons.science_rounded,
                    nutrientsByCode['sodium'],
                    upperLimitFallback: true,
                  ),
                ],
              );
            },
          ),
          if (nutrients.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showAllNutrients(context),
                icon: const Icon(Icons.analytics_outlined, size: 18),
                label: Text('ดูโภชนาการทั้งหมด ${nutrients.length} ค่า'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCol(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDarkGray,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileRow({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryColor),
        const SizedBox(width: 8),
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMediumGray,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: child),
      ],
    );
  }

  Widget _buildReferenceWrap(
    List<HealthProfileReference> values, {
    required String emptyLabel,
    required Color color,
  }) {
    if (values.isEmpty) {
      return Text(
        emptyLabel,
        style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: values
          .map(
            (value) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Text(
                [
                  value.name,
                  if (value.stageCode != null &&
                      value.stageCode!.isNotEmpty &&
                      value.stageCode != 'unknown')
                    value.stageCode,
                  if (value.secondaryStageCode != null &&
                      value.secondaryStageCode!.isNotEmpty &&
                      value.secondaryStageCode != 'unknown')
                    value.secondaryStageCode,
                ].whereType<String>().join(' • '),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildDailyProgressTile(
    String label,
    double consumed,
    double goal,
    String unit,
    Color color,
    double width,
    IconData icon,
    DashboardNutrient? nutrient, {
    bool upperLimitFallback = false,
  }) {
    final resolvedGoal = nutrient?.goalValue ?? goal;
    final isUpperLimit = nutrient?.isUpperLimit ?? upperLimitFallback;
    final ratio = resolvedGoal > 0 ? consumed / resolvedGoal : 0.0;
    final isExceeded = isUpperLimit && ratio > 1;
    final hasReached = !isUpperLimit && ratio >= 1;
    final remaining = resolvedGoal - consumed;
    final displayRatio = isUpperLimit
        ? (1 - ratio).clamp(0.0, 1.0)
        : ratio.clamp(0.0, 1.0);
    final percent = (displayRatio * 100).round();

    String format(double value) => value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);

    return SizedBox(
      key: ValueKey('daily-nutrient-${nutrient?.code ?? label}'),
      width: width,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: (isExceeded ? Colors.redAccent : color).withValues(
                      alpha: 0.12,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isUpperLimit ? 'เหลือ $percent%' : 'เป้าหมาย $percent%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isExceeded ? Colors.redAccent : color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${format(consumed)} / ${format(resolvedGoal)} $unit',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppTheme.textDarkGray,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: displayRatio,
                minHeight: 8,
                color: isExceeded ? Colors.redAccent : color,
                backgroundColor: color.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isUpperLimit
                  ? isExceeded
                        ? 'เกินคำแนะนำ ${format(remaining.abs())} $unit • แนะนำไม่เกิน ${format(resolvedGoal)} $unit'
                        : 'แนะนำไม่เกิน ${format(resolvedGoal)} $unit'
                  : hasReached
                  ? 'ถึงเป้าหมายแล้ว'
                  : 'อีก ${format(remaining)} $unit จะถึงเป้าหมาย',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isExceeded ? Colors.redAccent : AppTheme.textLightGray,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── helpers for bottom sheet ────────────────────────────────────────────

  static const _macroGroups = {
    'energy': 0,
    'protein': 0,
    'carbohydrate': 0,
    'fat': 0,
    'saturated_fat': 0,
    'trans_fat': 0,
    'dietary_fiber': 0,
    'sugar': 0,
  };

  static const _mineralGroups = {
    'sodium': 1,
    'calcium': 1,
    'phosphorus': 1,
    'magnesium': 1,
    'potassium': 1,
    'iron': 1,
    'zinc': 1,
    'copper': 1,
    'selenium': 1,
    'iodine': 1,
    'manganese': 1,
    'chromium': 1,
    'fluoride': 1,
  };

  static const _groupMeta = [
    (
      label: 'มาโครนิวเทรียนต์',
      icon: Icons.restaurant_rounded,
      color: Color(0xFFF58B1F),
    ),
    (
      label: 'เกลือแร่และแร่ธาตุ',
      icon: Icons.science_rounded,
      color: Color(0xFF0D9488),
    ),
    (
      label: 'วิตามินและสารอื่นๆ',
      icon: Icons.spa_rounded,
      color: Color(0xFF7C3AED),
    ),
  ];

  int _groupOf(String code) {
    if (_macroGroups.containsKey(code)) return 0;
    if (_mineralGroups.containsKey(code)) return 1;
    return 2;
  }

  IconData _nutrientSheetIcon(String code) => switch (code) {
    'energy' => Icons.local_fire_department_rounded,
    'protein' => Icons.fitness_center_rounded,
    'carbohydrate' || 'dietary_fiber' || 'sugar' => Icons.grain_rounded,
    'fat' || 'saturated_fat' || 'trans_fat' => Icons.water_drop_outlined,
    'sodium' ||
    'potassium' ||
    'calcium' ||
    'phosphorus' ||
    'magnesium' ||
    'iron' ||
    'zinc' ||
    'copper' ||
    'selenium' ||
    'iodine' ||
    'manganese' ||
    'chromium' ||
    'fluoride' => Icons.science_outlined,
    _ => Icons.spa_outlined,
  };

  static const _nutrientCardColors = [
    Color(0xFF0D9488),
    Color(0xFF6366F1),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF1D9BF0),
    Color(0xFFD97706),
    Color(0xFFEC4899),
    Color(0xFF9333EA),
  ];

  Color _nutrientCardColor(int index) =>
      _nutrientCardColors[index % _nutrientCardColors.length];

  void _showAllNutrients(BuildContext context) {
    final groups = List.generate(3, (_) => <DashboardNutrient>[]);
    for (final n in nutrients) {
      groups[_groupOf(n.code)].add(n);
    }

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) {
        final media = MediaQuery.of(dialogContext);
        final isCompact = media.size.width < 600;
        return Dialog(
          key: const ValueKey('all-nutrients-dialog'),
          insetPadding: EdgeInsets.symmetric(
            horizontal: isCompact ? 12 : 28,
            vertical: isCompact ? 18 : 28,
          ),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isCompact ? 22 : 30),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 980,
              maxHeight: media.size.height * 0.9,
            ),
            child: Column(
              children: [
                _buildNutrientDialogHeader(dialogContext, isCompact),
                const Divider(height: 1, color: Color(0xFFF0F1F3)),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    isCompact ? 16 : 30,
                    14,
                    isCompact ? 16 : 30,
                    4,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Color(0xFFC2410C),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ค่าที่ไม่มีข้อมูลจะแสดง "—" และไม่ถูกนับเป็นศูนย์ · แตะการ์ดเพื่อดูเกณฑ์ ที่มา และหมายเหตุ',
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: Color(0xFF9A3412),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 820
                          ? 3
                          : constraints.maxWidth >= 520
                          ? 2
                          : 1;
                      return SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          isCompact ? 16 : 30,
                          8,
                          isCompact ? 16 : 30,
                          24,
                        ),
                        child: Column(
                          children: [
                            for (
                              var groupIndex = 0;
                              groupIndex < groups.length;
                              groupIndex++
                            )
                              if (groups[groupIndex].isNotEmpty)
                                _buildNutrientGroup(
                                  dialogContext,
                                  groups[groupIndex],
                                  groupIndex,
                                  columns,
                                ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    isCompact ? 16 : 30,
                    14,
                    isCompact ? 16 : 30,
                    18,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFF0F1F3))),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'ปิด',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNutrientDialogHeader(BuildContext context, bool isCompact) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 16 : 30,
        isCompact ? 16 : 22,
        isCompact ? 8 : 18,
        isCompact ? 14 : 20,
      ),
      child: Row(
        children: [
          Container(
            width: isCompact ? 48 : 58,
            height: isCompact ? 48 : 58,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.analytics_rounded,
              color: AppTheme.primaryColor,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'โภชนาการที่ได้รับวันนี้',
                  style: TextStyle(
                    fontSize: 20,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'ข้อมูลโภชนาการ 26 ค่าและเกณฑ์อ้างอิงรายสารอาหาร',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('close-all-nutrients-dialog'),
            tooltip: 'ปิด',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, size: 30),
            color: const Color(0xFF51483F),
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientGroup(
    BuildContext context,
    List<DashboardNutrient> group,
    int groupIndex,
    int columns,
  ) {
    final meta = _groupMeta[groupIndex];
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(meta.icon, size: 17, color: meta.color),
              const SizedBox(width: 7),
              Text(
                meta.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: meta.color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Divider(
                  color: meta.color.withValues(alpha: 0.25),
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: group.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: columns == 1 ? 190 : 194,
            ),
            itemBuilder: (context, index) {
              final nutrient = group[index];
              final absoluteIndex = nutrients.indexOf(nutrient);
              final color = _nutrientCardColor(
                absoluteIndex < 0 ? index : absoluteIndex,
              );
              return _NutrientGridCard(
                key: ValueKey('dashboard-nutrient-${nutrient.code}'),
                nutrient: nutrient,
                color: color,
                icon: _nutrientSheetIcon(nutrient.code),
                onTap: () => _showNutrientDetails(context, nutrient, color),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showNutrientDetails(
    BuildContext context,
    DashboardNutrient nutrient,
    Color color,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) => _NutrientReferenceDialog(
        nutrient: nutrient,
        color: color,
        icon: _nutrientSheetIcon(nutrient.code),
      ),
    );
  }
}

String _formatNutrientValue(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(2);

class _NutrientGridCard extends StatelessWidget {
  final DashboardNutrient nutrient;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _NutrientGridCard({
    super.key,
    required this.nutrient,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final consumed = nutrient.consumed;
    final goalValue = nutrient.goalValue;
    final isUpperLimit = nutrient.isUpperLimit;
    final ratio = goalValue != null && goalValue > 0
        ? (consumed ?? 0) / goalValue
        : 0.0;
    final isExceeded = isUpperLimit && ratio > 1;
    final hasReached = !isUpperLimit && goalValue != null && ratio >= 1;
    final goalTypeLabel = goalValue == null
        ? 'ติดตามค่า'
        : isUpperLimit
        ? 'ไม่ควรเกิน'
        : 'ควรได้รับให้ถึง';
    final guidanceText = goalValue == null
        ? 'ยังไม่มีเกณฑ์เป้าหมาย'
        : isUpperLimit
        ? isExceeded
              ? 'เกินคำแนะนำ ${_formatNutrientValue(((consumed ?? 0) - goalValue).abs())} ${nutrient.unit}'
              : 'ยังรับได้อีก ${_formatNutrientValue(goalValue - (consumed ?? 0))} ${nutrient.unit}'
        : hasReached
        ? 'ถึงเป้าหมายแล้ว'
        : 'อีก ${_formatNutrientValue(goalValue - (consumed ?? 0))} ${nutrient.unit} จะถึงเป้าหมาย';
    final targetText = goalValue == null
        ? 'ยังไม่มีเกณฑ์เป้าหมายทั่วไป'
        : isUpperLimit
        ? 'แนะนำไม่เกิน ${_formatNutrientValue(goalValue)} ${nutrient.unit}'
        : 'ค่าเป้าหมาย ${_formatNutrientValue(goalValue)} ${nutrient.unit}';

    return Material(
      color: color.withValues(alpha: consumed == null ? 0.035 : 0.075),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: color.withValues(alpha: 0.28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('dashboard-nutrient-expand-${nutrient.code}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 23),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      goalTypeLabel,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text.rich(
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                TextSpan(
                  children: [
                    TextSpan(
                      text: nutrient.nameTh.isEmpty
                          ? nutrient.name
                          : nutrient.nameTh,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    if (nutrient.nameTh.isNotEmpty && nutrient.name.isNotEmpty)
                      TextSpan(
                        text: ' (${nutrient.name})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textMediumGray,
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                consumed == null
                    ? '—'
                    : '${_formatNutrientValue(consumed)} ${nutrient.unit}',
                style: TextStyle(
                  fontSize: consumed == null ? 22 : 20,
                  fontWeight: FontWeight.w800,
                  color: consumed == null ? const Color(0xFFBFC2C7) : color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                targetText,
                key: ValueKey('dashboard-nutrient-target-${nutrient.code}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: goalValue == null ? AppTheme.textLightGray : color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                consumed == null ? 'ไม่มีข้อมูลวิเคราะห์' : guidanceText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: isExceeded
                      ? Colors.redAccent
                      : AppTheme.textMediumGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NutrientReferenceDialog extends StatelessWidget {
  final DashboardNutrient nutrient;
  final Color color;
  final IconData icon;

  const _NutrientReferenceDialog({
    required this.nutrient,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final goalValue = nutrient.goalValue;
    final consumed = nutrient.consumed;
    final ratio = goalValue != null && goalValue > 0
        ? (consumed ?? 0) / goalValue
        : 0.0;
    final progress = nutrient.isUpperLimit
        ? (1 - ratio).clamp(0.0, 1.0)
        : ratio.clamp(0.0, 1.0);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 700),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nutrient.nameTh.isEmpty
                              ? nutrient.name
                              : nutrient.nameTh,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (nutrient.nameTh.isNotEmpty &&
                            nutrient.name.isNotEmpty)
                          Text(
                            nutrient.name,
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
              const SizedBox(height: 18),
              Text(
                consumed == null
                    ? '—'
                    : '${_formatNutrientValue(consumed)} ${nutrient.unit}',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: consumed == null ? AppTheme.textLightGray : color,
                ),
              ),
              if (goalValue != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    color: ratio > 1 && nutrient.isUpperLimit
                        ? Colors.redAccent
                        : color,
                    backgroundColor: color.withValues(alpha: 0.1),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  nutrient.isUpperLimit
                      ? 'แนะนำไม่เกิน ${_formatNutrientValue(goalValue)} ${nutrient.unit}'
                      : 'เป้าหมาย ${_formatNutrientValue(goalValue)} ${nutrient.unit}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ],
              if (nutrient.notes.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'หมายเหตุ',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                ...nutrient.notes.map(
                  (note) => Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      '• $note',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ),
                ),
              ],
              if (nutrient.sources.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Divider(color: Color(0xFFE5E7EB)),
                const SizedBox(height: 8),
                const Text(
                  'แหล่งอ้างอิง',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                ...nutrient.sources.map(
                  (source) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          size: 15,
                          color: AppTheme.textLightGray,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${source.organization} — ${source.title}${source.year == null ? '' : ' (${source.year})'}',
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.45,
                              color: AppTheme.textMediumGray,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

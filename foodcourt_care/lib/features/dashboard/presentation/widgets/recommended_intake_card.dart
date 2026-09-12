import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/nutrition_dashboard_data.dart';

class RecommendedIntakeCard extends StatelessWidget {
  final Demographics demographics;
  final NutritionValues today;
  final NutritionValues goal;
  final DashboardHealthProfileContext profileContext;

  const RecommendedIntakeCard({
    super.key,
    required this.demographics,
    required this.today,
    required this.goal,
    required this.profileContext,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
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
                  ),
                  _buildDailyProgressTile(
                    'โปรตีน',
                    today.protein,
                    goal.protein,
                    'g',
                    const Color(0xFF3B82F6),
                    tileWidth,
                  ),
                  _buildDailyProgressTile(
                    'คาร์โบไฮเดรต',
                    today.carbohydrate,
                    goal.carbohydrate,
                    'g',
                    const Color(0xFFF59E0B),
                    tileWidth,
                  ),
                  _buildDailyProgressTile(
                    'ไขมัน',
                    today.fat,
                    goal.fat,
                    'g',
                    const Color(0xFF10B981),
                    tileWidth,
                  ),
                  _buildDailyProgressTile(
                    'น้ำตาล',
                    today.sugar,
                    goal.sugar,
                    'g',
                    const Color(0xFFEC4899),
                    tileWidth,
                  ),
                  _buildDailyProgressTile(
                    'โซเดียม',
                    today.sodium,
                    goal.sodium,
                    'mg',
                    const Color(0xFF6B7280),
                    tileWidth,
                  ),
                ],
              );
            },
          ),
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
                value.name,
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
  ) {
    final ratio = goal > 0 ? consumed / goal : 0.0;
    final progress = ratio.clamp(0.0, 1.0);
    final percent = (ratio * 100).round();
    final isExceeded = ratio > 1;

    String format(double value) => value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);

    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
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
                      fontSize: 12,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$percent%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isExceeded ? Colors.redAccent : color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${format(consumed)} / ${format(goal)} $unit',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppTheme.textDarkGray,
              ),
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                color: isExceeded ? Colors.redAccent : color,
                backgroundColor: const Color(0xFFE5E7EB),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../health/presentation/providers/health_provider.dart';

class HealthProfilePage extends ConsumerWidget {
  const HealthProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(healthProfileProvider);
    final allDiseasesAsync = ref.watch(diseasesProvider);
    final allAllergensAsync = ref.watch(allergensProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'โปรไฟล์สุขภาพของฉัน',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
      ),
      body: profileAsync.when(
        data: (profile) {
          if (profile == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.health_and_safety_outlined,
                      size: 64,
                      color: AppTheme.textLightGray,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'ยังไม่มีประวัติข้อมูลสุขภาพของคุณ',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.push('/health-profile-1'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                      ),
                      child: const Text(
                        'ตั้งค่าโปรไฟล์สุขภาพ',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          // Parse notes JSON values
          double budget = 200.0;
          List<int> diseaseIds = [];
          List<int> allergenIds = [];
          String healthGoal = 'เพื่อสุขภาพที่ดี';
          String birthdayLabel = 'ไม่ได้ระบุ';
          String dietaryPreferences = '';

          try {
            final notesStr = profile['notes'] as String? ?? '{}';
            final notesMap = jsonDecode(notesStr) as Map<String, dynamic>;
            if (notesMap.containsKey('budget')) {
              budget =
                  double.tryParse(notesMap['budget']?.toString() ?? '200.0') ??
                  200.0;
            }
            if (notesMap.containsKey('diseases')) {
              diseaseIds = List<int>.from(notesMap['diseases'] as List? ?? []);
            }
            if (notesMap.containsKey('allergens')) {
              allergenIds = List<int>.from(
                notesMap['allergens'] as List? ?? [],
              );
            }
            if (notesMap.containsKey('health_goal') &&
                notesMap['health_goal'].toString().isNotEmpty) {
              healthGoal = notesMap['health_goal'].toString();
            }
            final birthday = DateTime.tryParse(
              notesMap['birthday']?.toString() ?? '',
            );
            if (birthday != null) {
              birthdayLabel =
                  '${birthday.day.toString().padLeft(2, '0')}/'
                  '${birthday.month.toString().padLeft(2, '0')}/'
                  '${birthday.year}';
            }
            dietaryPreferences =
                notesMap['dietary_preferences']?.toString().trim() ?? '';
          } catch (_) {}

          final double bmi =
              double.tryParse(profile['bmi']?.toString() ?? '22.0') ?? 22.0;
          final double weight =
              double.tryParse(profile['weight']?.toString() ?? '60.0') ?? 60.0;
          final double height =
              double.tryParse(profile['height']?.toString() ?? '170.0') ??
              170.0;
          final int age =
              int.tryParse(profile['age']?.toString() ?? '30') ?? 30;
          final genderLabel = _genderLabel(profile['gender']?.toString());
          final activityLabel = _activityLabel(
            profile['activity_level']?.toString(),
          );

          // Determine BMI category & color
          String bmiLabel;
          Color bmiColor;
          if (bmi < 18.5) {
            bmiLabel = 'น้ำหนักต่ำกว่าเกณฑ์';
            bmiColor = Colors.blue;
          } else if (bmi >= 18.5 && bmi < 23.0) {
            bmiLabel = 'น้ำหนักสมส่วน (สุขภาพดี)';
            bmiColor = Colors.green;
          } else if (bmi >= 23.0 && bmi < 25.0) {
            bmiLabel = 'น้ำหนักเกิน';
            bmiColor = Colors.orange;
          } else {
            bmiLabel = 'อ้วน / เสี่ยงโรคแทรกซ้อน';
            bmiColor = Colors.redAccent;
          }

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. BMI Dashboard Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF3F4F6)),
                  ),
                  child: Column(
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final bmiValue = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ดัชนีมวลกาย (BMI)',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                bmi.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: bmiColor,
                                ),
                              ),
                            ],
                          );
                          final bmiBadge = Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: bmiColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              bmiLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: bmiColor,
                              ),
                            ),
                          );

                          if (constraints.maxWidth < 420) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                bmiValue,
                                const SizedBox(height: 8),
                                bmiBadge,
                              ],
                            );
                          }
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [bmiValue, bmiBadge],
                          );
                        },
                      ),
                      const Divider(height: 24, color: Color(0xFFF3F4F6)),
                      _buildProfileDetails([
                        ('ส่วนสูง', '${height.toStringAsFixed(0)} ซม.'),
                        ('น้ำหนัก', '${weight.toStringAsFixed(0)} กก.'),
                        ('อายุ', '$age ปี'),
                        ('วันเกิด', birthdayLabel),
                        ('เพศ', genderLabel),
                        ('ระดับกิจกรรม', activityLabel),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Diseases Card
                _buildDiseaseAllergenSection(
                  title: 'โรคประจำตัวของคุณ',
                  icon: Icons.healing_rounded,
                  iconColor: Colors.redAccent,
                  idsList: diseaseIds,
                  asyncCatalog: allDiseasesAsync.when(
                    data: (list) => list
                        .where((d) => diseaseIds.contains(d.id))
                        .map((d) => d.name)
                        .toList(),
                    loading: () => [],
                    error: (_, _) => [],
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Allergens Card
                _buildDiseaseAllergenSection(
                  title: 'ส่วนประกอบที่ทำให้แพ้',
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.amber,
                  idsList: allergenIds,
                  asyncCatalog: allAllergensAsync.when(
                    data: (list) => list
                        .where((a) => allergenIds.contains(a.id))
                        .map((a) => a.name)
                        .toList(),
                    loading: () => [],
                    error: (_, _) => [],
                  ),
                ),
                const SizedBox(height: 16),

                // 4. Budget & Goal Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF3F4F6)),
                  ),
                  child: Column(
                    children: [
                      _buildSummaryRow(
                        icon: Icons.monetization_on_rounded,
                        iconColor: AppTheme.primaryColor,
                        label: 'งบประมาณอาหารรายวัน',
                        value: '${budget.toStringAsFixed(0)} บาท',
                        valueColor: AppTheme.primaryColor,
                      ),
                      const Divider(height: 24, color: Color(0xFFF3F4F6)),
                      _buildSummaryRow(
                        icon: Icons.flag_rounded,
                        iconColor: Colors.blue,
                        label: 'เป้าหมายสุขภาพ',
                        value: healthGoal,
                      ),
                      const Divider(height: 24, color: Color(0xFFF3F4F6)),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            color: Colors.teal,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'ข้อจำกัดด้านอาหารอื่น ๆ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              dietaryPreferences.isEmpty
                                  ? 'ไม่มี'
                                  : dietaryPreferences,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textMediumGray,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // 5. Edit Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/health-profile-1'),
                    icon: const Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: const Text('แก้ไขข้อมูลโปรไฟล์สุขภาพ'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
        error: (err, stack) => Center(child: Text('ดึงข้อมูลล้มเหลว: $err')),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textLightGray,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDarkGray,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileDetails(List<(String, String)> details) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 3 : 2;
        const spacing = 16.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: 16,
          children: details
              .map(
                (detail) => SizedBox(
                  width: itemWidth,
                  child: _buildDetailItem(detail.$1, detail.$2),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    Color valueColor = AppTheme.textMediumGray,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDarkGray,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  String _genderLabel(String? value) {
    return switch (value) {
      'male' => 'ชาย',
      'female' => 'หญิง',
      'other' => 'อื่น ๆ',
      'prefer_not_to_say' => 'ไม่ประสงค์ระบุ',
      _ => 'ไม่ได้ระบุ',
    };
  }

  String _activityLabel(String? value) {
    return switch (value) {
      'sedentary' => 'เคลื่อนไหวน้อย',
      'lightly_active' => 'กิจกรรมเบา 1–3 วัน/สัปดาห์',
      'moderately_active' => 'ปานกลาง 3–5 วัน/สัปดาห์',
      'very_active' => 'มาก 6–7 วัน/สัปดาห์',
      'extra_active' => 'หนักมาก/ใช้แรงงาน',
      _ => 'ไม่ได้ระบุ',
    };
  }

  Widget _buildDiseaseAllergenSection({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<int> idsList,
    required List<String> asyncCatalog,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (idsList.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'ไม่มี',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.textLightGray,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: asyncCatalog.map((name) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: iconColor.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    name,
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

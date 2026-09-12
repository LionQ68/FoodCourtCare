import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class HealthSummaryCard extends StatelessWidget {
  final Map<String, dynamic>? healthProfile;
  final VoidCallback onTap;

  const HealthSummaryCard({
    super.key,
    required this.healthProfile,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (healthProfile == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF3F4F6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.health_and_safety_outlined, color: Colors.green, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'ตั้งค่าโปรไฟล์สุขภาพ',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'ช่วยประมวลผลเมนูเพื่อสุขภาพที่เหมาะสมกับคุณ',
                    style: TextStyle(fontSize: 11, color: AppTheme.textLightGray),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onTap,
              icon: const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.textLightGray, size: 16),
            ),
          ],
        ),
      );
    }

    // Parse profile stats
    final double bmi = double.tryParse(healthProfile!['bmi']?.toString() ?? '22.0') ?? 22.0;
    final double weight = double.tryParse(healthProfile!['weight']?.toString() ?? '60.0') ?? 60.0;
    final double height = double.tryParse(healthProfile!['height']?.toString() ?? '170.0') ?? 170.0;
    final int age = int.tryParse(healthProfile!['age']?.toString() ?? '30') ?? 30;

    // Parse diseases/allergens count from notes
    int diseaseCount = 0;
    int allergenCount = 0;
    try {
      final notesStr = healthProfile!['notes'] as String? ?? '{}';
      final notesMap = jsonDecode(notesStr) as Map<String, dynamic>;
      if (notesMap.containsKey('diseases')) {
        diseaseCount = (notesMap['diseases'] as List?)?.length ?? 0;
      }
      if (notesMap.containsKey('allergens')) {
        allergenCount = (notesMap['allergens'] as List?)?.length ?? 0;
      }
    } catch (_) {}

    // Determine BMI category & color
    String bmiLabel;
    Color bmiColor;
    if (bmi < 18.5) {
      bmiLabel = 'น้ำหนักต่ำกว่าเกณฑ์';
      bmiColor = Colors.blue;
    } else if (bmi >= 18.5 && bmi < 23.0) {
      bmiLabel = 'น้ำหนักปกติ';
      bmiColor = Colors.green;
    } else if (bmi >= 23.0 && bmi < 25.0) {
      bmiLabel = 'น้ำหนักเกิน';
      bmiColor = Colors.orange;
    } else {
      bmiLabel = 'อ้วน';
      bmiColor = Colors.redAccent;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.health_and_safety_outlined, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'โปรไฟล์สุขภาพเชิงรุก',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: onTap,
                child: Row(
                  children: const [
                    Text(
                      'รายละเอียด',
                      style: TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.primaryColor, size: 12),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),

          // Stats grid row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatItem('อายุ', '$age ปี'),
              _buildStatItem('น้ำหนัก', '${weight.toStringAsFixed(0)} กก.'),
              _buildStatItem('ส่วนสูง', '${height.toStringAsFixed(0)} ซม.'),
              // BMI box
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text('BMI', style: TextStyle(fontSize: 11, color: AppTheme.textLightGray)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: bmiColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${bmi.toStringAsFixed(1)} ($bmiLabel)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: bmiColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Diseases & Allergies chips count
          Row(
            children: [
              if (diseaseCount > 0)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        'โรคประจำตัว $diseaseCount อย่าง',
                        style: const TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              if (allergenCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.no_food_outlined, color: Colors.amber[800], size: 12),
                      const SizedBox(width: 4),
                      Text(
                        'แพ้อาหาร $allergenCount อย่าง',
                        style: TextStyle(fontSize: 10, color: Colors.amber[800]!, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              if (diseaseCount == 0 && allergenCount == 0)
                const Text(
                  'ไม่มีโรคประจำตัวและสารแพ้อาหารที่ระบุ',
                  style: TextStyle(fontSize: 11, color: AppTheme.textMediumGray, fontStyle: FontStyle.italic),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textLightGray)),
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
}

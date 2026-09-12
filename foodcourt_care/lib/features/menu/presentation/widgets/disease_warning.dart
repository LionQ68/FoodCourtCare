import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../health/presentation/providers/health_provider.dart';

class DiseaseWarning extends ConsumerWidget {
  final Map<String, dynamic> nutrition;

  const DiseaseWarning({
    super.key,
    required this.nutrition,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final healthProfileAsync = ref.watch(healthProfileProvider);
    final diseasesAsync = ref.watch(diseasesProvider);

    return healthProfileAsync.when(
      data: (profile) {
        if (profile == null) return const SizedBox.shrink();

        // 1. Extract disease IDs from notes Json
        List<int> userDiseaseIds = [];
        try {
          final notesStr = profile['notes'] as String? ?? '{}';
          final notesMap = jsonDecode(notesStr) as Map<String, dynamic>;
          if (notesMap.containsKey('diseases')) {
            userDiseaseIds = List<int>.from(notesMap['diseases'] as List? ?? []);
          }
        } catch (_) {}

        if (userDiseaseIds.isEmpty) return const SizedBox.shrink();

        return diseasesAsync.when(
          data: (allDiseases) {
            final userDiseaseNames = allDiseases
                .where((d) => userDiseaseIds.contains(d.id))
                .map((d) => d.name)
                .toList();

            if (userDiseaseNames.isEmpty) return const SizedBox.shrink();

            final sugar = double.tryParse(nutrition['sugar']?.toString() ?? '0') ?? 0.0;
            final sodium = double.tryParse(nutrition['sodium']?.toString() ?? '0') ?? 0.0;
            final protein = double.tryParse(nutrition['protein']?.toString() ?? '0') ?? 0.0;
            final fat = double.tryParse(nutrition['fat']?.toString() ?? '0') ?? 0.0;

            final List<String> warnings = [];

            for (final name in userDiseaseNames) {
              final lowerName = name.toLowerCase();

              if (lowerName.contains('เบาหวาน') && sugar >= 10.0) {
                warnings.add('ไม่แนะนำสำหรับโรค$name (น้ำตาล $sugar กรัม สูงกว่าเกณฑ์ควบคุม 10 กรัม)');
              }
              if ((lowerName.contains('ความดัน') || lowerName.contains('hypertension')) && sodium >= 600.0) {
                warnings.add('ไม่แนะนำสำหรับโรค$name (โซเดียม $sodium มิลลิกรัม สูงกว่าเกณฑ์ควบคุม 600 มิลลิกรัม)');
              }
              if ((lowerName.contains('ไต') || lowerName.contains('kidney')) && protein >= 15.0) {
                warnings.add('ไม่แนะนำสำหรับ$name (โปรตีน $protein กรัม สูงกว่าเกณฑ์จำกัด 15 กรัม)');
              }
              if ((lowerName.contains('ไขมัน') || lowerName.contains('cholesterol')) && fat >= 10.0) {
                warnings.add('ไม่แนะนำสำหรับภาวะ$name (ไขมัน $fat กรัม สูงกว่าเกณฑ์ควบคุม 10 กรัม)');
              }
            }

            if (warnings.isEmpty) return const SizedBox.shrink();

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB), // soft yellow/orange warning
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A), width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Colors.amber,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'คำเตือนทางสุขภาพ',
                          style: TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...warnings.map((warn) => Padding(
                              padding: const EdgeInsets.only(bottom: 4.0),
                              child: Text(
                                '• $warn',
                                style: const TextStyle(
                                  color: Color(0xFF92400E),
                                  fontSize: 12,
                                  height: 1.3,
                                ),
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (err, stack) => const SizedBox.shrink(),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (err, stack) => const SizedBox.shrink(),
    );
  }
}

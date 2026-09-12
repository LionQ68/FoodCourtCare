import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../health/presentation/providers/health_provider.dart';
import '../../domain/models/vendor_menu.dart';

class AllergyWarning extends ConsumerWidget {
  final VendorMenu menu;

  const AllergyWarning({
    super.key,
    required this.menu,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (menu.allergens.isEmpty) return const SizedBox.shrink();

    final healthProfileAsync = ref.watch(healthProfileProvider);
    final allergensAsync = ref.watch(allergensProvider);

    return healthProfileAsync.when(
      data: (profile) {
        if (profile == null) return const SizedBox.shrink();

        // 1. Extract allergen IDs from notes Json
        List<int> userAllergyIds = [];
        try {
          final notesStr = profile['notes'] as String? ?? '{}';
          final notesMap = jsonDecode(notesStr) as Map<String, dynamic>;
          if (notesMap.containsKey('allergens')) {
            userAllergyIds = List<int>.from(notesMap['allergens'] as List? ?? []);
          }
        } catch (_) {}

        if (userAllergyIds.isEmpty) return const SizedBox.shrink();

        return allergensAsync.when(
          data: (allAllergens) {
            // Find names of allergens the user is allergic to
            final userAllergyNames = allAllergens
                .where((a) => userAllergyIds.contains(a.id))
                .map((a) => a.name.toLowerCase().trim())
                .toList();

            if (userAllergyNames.isEmpty) return const SizedBox.shrink();

            // Find matching allergens in this menu
            final matchingAllergens = menu.allergens.where((allergen) {
              final cleanedAllergen = allergen.toLowerCase().trim();
              return userAllergyNames.any((name) =>
                  name.contains(cleanedAllergen) || cleanedAllergen.contains(name));
            }).toList();

            if (matchingAllergens.isEmpty) return const SizedBox.shrink();

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F5), // soft red
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFEB2B2), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ระวังสารก่อภูมิแพ้',
                          style: TextStyle(
                            color: Color(0xFFC53030),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'เมนูนี้มีส่วนประกอบที่คุณอาจแพ้: ${matchingAllergens.join(', ')}',
                          style: const TextStyle(
                            color: Color(0xFF9B2C2C),
                            fontSize: 12,
                          ),
                        ),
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

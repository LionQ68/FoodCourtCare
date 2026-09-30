import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/health/domain/models/allergen.dart';
import 'package:foodcourt_care/features/health/domain/models/disease.dart';
import 'package:foodcourt_care/features/health/presentation/providers/health_provider.dart';
import 'package:foodcourt_care/pages/register/health_profile_step1_page.dart';
import 'package:foodcourt_care/pages/register/health_profile_step2_page.dart';

void main() {
  testWidgets('Step 1 can remove the final remaining disease', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProfileProvider.overrideWith((ref) async {
            return {
              'height': 165,
              'weight': 60,
              'gender': 'female',
              'activity_level': 'lightly_active',
              'notes': jsonEncode({
                'birthday': '2000-01-01',
                'budget': 100,
                'diseases': [1],
              }),
            };
          }),
          diseasesProvider.overrideWith(
            (ref) async => const [Disease(id: 1, name: 'โรคเบาหวาน')],
          ),
        ],
        child: const MaterialApp(home: HealthProfileStep1Page()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('งบประมาณอาหารรายวัน (บาท)'), findsNothing);
    expect(find.byType(DropdownButton<double>), findsNothing);
    expect(find.text('รายการที่เลือก (กด × เพื่อนำออก)'), findsOneWidget);
    final removeDiseaseButton = find.byIcon(Icons.close_rounded);
    await tester.ensureVisible(removeDiseaseButton);
    await tester.pumpAndSettle();
    await tester.tap(removeDiseaseButton);
    await tester.pumpAndSettle();

    expect(find.text('รายการที่เลือก (กด × เพื่อนำออก)'), findsNothing);
    expect(find.text('นำออกทั้งหมด'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Step 2 can remove the final remaining allergen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProfileProvider.overrideWith((ref) async {
            return {
              'notes': jsonEncode({
                'allergens': [2],
                'health_goal': 'เพื่อสุขภาพที่ดี',
              }),
            };
          }),
          allergensProvider.overrideWith(
            (ref) async => const [
              Allergen(id: 2, name: 'กุ้ง', slug: 'shrimp'),
            ],
          ),
        ],
        child: const MaterialApp(home: HealthProfileStep2Page()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('รายการที่เลือก (กด × เพื่อนำออก)'), findsOneWidget);
    final removeAllergenButton = find.byIcon(Icons.close_rounded);
    await tester.ensureVisible(removeAllergenButton);
    await tester.pumpAndSettle();
    await tester.tap(removeAllergenButton);
    await tester.pumpAndSettle();

    expect(find.text('รายการที่เลือก (กด × เพื่อนำออก)'), findsNothing);
    expect(find.text('นำออกทั้งหมด'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Step 2 exposes only the four current consumption goals', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProfileProvider.overrideWith((ref) async {
            return {
              'notes': jsonEncode({
                'allergens': <int>[],
                'health_goal': 'ควบคุมน้ำตาล/เบาหวาน',
              }),
            };
          }),
          allergensProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: HealthProfileStep2Page()),
      ),
    );
    await tester.pumpAndSettle();

    final dropdown = tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>),
    );
    final values = dropdown.items!.map((item) => item.value).toList();

    expect(values, [
      'เพื่อสุขภาพที่ดี',
      'ลดน้ำหนัก',
      'เพิ่มน้ำหนัก',
      'สร้างกล้ามเนื้อ',
    ]);
    expect(dropdown.value, 'เพื่อสุขภาพที่ดี');
    expect(tester.takeException(), isNull);
  });
}

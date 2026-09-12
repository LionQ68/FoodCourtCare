import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/health/domain/models/allergen.dart';
import 'package:foodcourt_care/features/health/domain/models/disease.dart';
import 'package:foodcourt_care/features/health/presentation/providers/health_provider.dart';
import 'package:foodcourt_care/features/profile/presentation/pages/health_profile_page.dart';

void main() {
  testWidgets('shows saved Step 1 and Step 2 data at 360x640', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProfileProvider.overrideWith((ref) async {
            return {
              'bmi': 22,
              'height': 165,
              'weight': 60,
              'age': 26,
              'gender': 'female',
              'activity_level': 'lightly_active',
              'notes': jsonEncode({
                'birthday': '2000-01-01',
                'budget': 100,
                'diseases': [1],
                'allergens': [2],
                'health_goal': 'สร้างกล้ามเนื้อ',
                'dietary_preferences': 'ไม่ใส่กระเทียม',
              }),
            };
          }),
          diseasesProvider.overrideWith(
            (ref) async => const [Disease(id: 1, name: 'โรคเบาหวาน')],
          ),
          allergensProvider.overrideWith(
            (ref) async => const [
              Allergen(id: 2, name: 'กุ้ง', slug: 'shrimp'),
            ],
          ),
        ],
        child: const MaterialApp(home: HealthProfilePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('01/01/2000'), findsOneWidget);
    expect(find.text('หญิง'), findsOneWidget);
    expect(find.text('กิจกรรมเบา 1–3 วัน/สัปดาห์'), findsOneWidget);
    expect(find.text('โรคเบาหวาน'), findsOneWidget);
    expect(find.text('กุ้ง'), findsOneWidget);
    expect(find.text('งบประมาณอาหารรายวัน'), findsOneWidget);
    expect(find.text('100 บาท'), findsOneWidget);
    expect(find.text('สร้างกล้ามเนื้อ'), findsOneWidget);
    expect(find.text('ไม่ใส่กระเทียม'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses safe fallbacks for legacy profiles', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProfileProvider.overrideWith((ref) async {
            return {
              'bmi': 22,
              'height': 165,
              'weight': 60,
              'age': 26,
              'notes': '{}',
            };
          }),
          diseasesProvider.overrideWith((ref) async => const []),
          allergensProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: HealthProfilePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ไม่ได้ระบุ'), findsNWidgets(3));
    expect(find.text('ไม่มี'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}

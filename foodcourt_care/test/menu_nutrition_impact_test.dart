import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/menu/domain/models/menu_nutrition_impact.dart';
import 'package:foodcourt_care/features/menu/presentation/widgets/menu_nutrition_impact_card.dart';

void main() {
  test('parses authoritative menu nutrition impact response', () {
    final impact = MenuNutritionImpact.fromJson({
      'nutrition_available': true,
      'quantity': 2,
      'today': {'calories': 500},
      'menu_nutrition': {'calories': 800},
      'after_menu': {'calories': 1300},
      'goal': {'calories': 1874},
      'remaining_after': {'calories': 574},
      'percent_after': {'calories': 69.4},
      'profile_complete': true,
      'health_assessment': {
        'status': 'conflict',
        'allergy_conflicts': ['กุ้ง'],
        'disease_conflicts': ['โรคเบาหวาน'],
        'disease_conflict_details': [
          {
            'disease': 'โรคเบาหวาน',
            'disease_slug': 'diabetes',
            'reasons': ['น้ำตาล 12 กรัม/จาน สูงกว่าเกณฑ์ไม่เกิน 8 กรัม/จาน'],
          },
        ],
        'cautions': [],
      },
    });

    expect(impact.quantity, 2);
    expect(impact.afterMenu['calories'], 1300);
    expect(impact.percentAfter['calories'], 69.4);
    expect(impact.healthAssessment.hasConflict, isTrue);
    expect(
      impact.healthAssessment.diseaseConflictDetails.first.reasons.first,
      'น้ำตาล 12 กรัม/จาน สูงกว่าเกณฑ์ไม่เกิน 8 กรัม/จาน',
    );
  });

  test('finds only nutrients that exceed a valid daily goal', () {
    const impact = MenuNutritionImpact(
      nutritionAvailable: true,
      quantity: 1,
      afterMenu: {
        'calories': 1443,
        'protein': 105.3,
        'carbohydrate': 119.3,
        'fat': 58.2,
        'sugar': 16.1,
        'sodium': 3919,
      },
      goal: {
        'calories': 1874,
        'protein': 94,
        'carbohydrate': 200,
        'fat': 62,
        'sugar': 23,
        'sodium': 2000,
      },
      percentAfter: {'protein': 112, 'sodium': 196},
    );

    final exceedances = impact.dailyGoalExceedances;

    expect(exceedances.map((item) => item.nutrientKey), ['protein', 'sodium']);
    expect(exceedances.first.excess, closeTo(11.3, 0.001));
    expect(exceedances.last.excess, 1919);
    expect(exceedances.first.isUpperLimit, isFalse);
    expect(exceedances.last.isUpperLimit, isTrue);
  });

  testWidgets('nutrition impact card fits a genuine 360x640 viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const values = {
      'calories': 400.0,
      'protein': 20.0,
      'carbohydrate': 45.0,
      'fat': 10.0,
      'sugar': 4.0,
      'sodium': 450.0,
    };
    const impact = MenuNutritionImpact(
      nutritionAvailable: true,
      quantity: 1,
      today: values,
      menuNutrition: values,
      afterMenu: {
        'calories': 800,
        'protein': 40,
        'carbohydrate': 90,
        'fat': 20,
        'sugar': 8,
        'sodium': 900,
      },
      goal: {
        'calories': 1874,
        'protein': 94,
        'carbohydrate': 200,
        'fat': 62,
        'sugar': 23,
        'sodium': 2000,
      },
      remainingAfter: {
        'calories': 1074,
        'protein': 54,
        'carbohydrate': 110,
        'fat': 42,
        'sugar': 15,
        'sodium': 1100,
      },
      percentAfter: {
        'calories': 42.7,
        'protein': 42.6,
        'carbohydrate': 45,
        'fat': 32.3,
        'sugar': 34.8,
        'sodium': 45,
      },
      profileComplete: true,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: MenuNutritionImpactCard(impact: impact),
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('ถ้าสั่งเมนูนี้'), findsOneWidget);
    expect(find.text('ข้อมูลโภชนาการ (ต่อ 1 จาน)'), findsNothing);
    expect(find.text('พลังงาน'), findsOneWidget);
    expect(find.textContaining('หลังสั่ง 800 / 1874 kcal'), findsOneWidget);
    final progressColors = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .map((indicator) => indicator.valueColor?.value)
        .toList();
    expect(
      progressColors,
      equals(const [
        Color(0xFFFF8A00),
        Color(0xFF3B82F6),
        Color(0xFFF59E0B),
        Color(0xFF10B981),
        Color(0xFFEC4899),
        Color(0xFF6B7280),
      ]),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('health conflict is shown in a centered dialog', (tester) async {
    const assessment = MenuHealthAssessment(
      status: 'conflict',
      allergyConflicts: ['กุ้ง'],
      diseaseConflicts: ['โรคเบาหวาน'],
      diseaseConflictDetails: [
        MenuDiseaseConflictDetail(
          disease: 'โรคเบาหวาน',
          diseaseSlug: 'diabetes',
          reasons: ['น้ำตาล 12 กรัม/จาน สูงกว่าเกณฑ์ไม่เกิน 8 กรัม/จาน'],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) =>
                      const MenuHealthWarningDialog(assessment: assessment),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('คำเตือนด้านสุขภาพ'), findsOneWidget);
    expect(find.text('• กุ้ง'), findsOneWidget);
    expect(find.text('เหตุผลที่ไม่ผ่านเกณฑ์โรคประจำตัว'), findsOneWidget);
    expect(find.text('โรคเบาหวาน'), findsOneWidget);
    expect(
      find.text('• น้ำตาล 12 กรัม/จาน สูงกว่าเกณฑ์ไม่เกิน 8 กรัม/จาน'),
      findsOneWidget,
    );
  });

  testWidgets('health status banner shows safe result in green', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuHealthStatusBanner(
            assessment: MenuHealthAssessment(status: 'safe'),
            profileComplete: true,
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('menu-health-status-safe')),
      findsOneWidget,
    );
    expect(find.text('ผ่านการกรองสุขภาพ'), findsOneWidget);
    expect(
      find.text('ไม่พบสารก่อภูมิแพ้หรือข้อขัดแย้งกับโรคประจำตัวที่บันทึกไว้'),
      findsOneWidget,
    );
  });

  testWidgets('health status banner explains disease and allergy conflict', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuHealthStatusBanner(
            assessment: MenuHealthAssessment(
              status: 'conflict',
              allergyConflicts: ['กุ้ง'],
              diseaseConflicts: ['โซเดียมสูงเกินเกณฑ์โรคไต'],
              diseaseConflictDetails: [
                MenuDiseaseConflictDetail(
                  disease: 'โรคไต (ระยะ G3a)',
                  diseaseSlug: 'kidney',
                  reasons: [
                    'โซเดียม 800 มก./จาน สูงกว่าเกณฑ์ไม่เกิน 500 มก./จาน',
                  ],
                ),
              ],
            ),
            profileComplete: true,
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('menu-health-status-conflict')),
      findsOneWidget,
    );
    expect(
      find.text('พบความเสี่ยงจากโรคประจำตัวและสารก่อภูมิแพ้'),
      findsOneWidget,
    );
    expect(
      find.text(
        'โรคไต (ระยะ G3a): โซเดียม 800 มก./จาน สูงกว่าเกณฑ์ไม่เกิน 500 มก./จาน',
      ),
      findsOneWidget,
    );
  });

  testWidgets('health status banner shows caution and incomplete profile', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              MenuHealthStatusBanner(
                assessment: MenuHealthAssessment(
                  status: 'caution',
                  cautions: ['โซเดียมค่อนข้างสูง'],
                ),
                profileComplete: true,
              ),
              MenuHealthStatusBanner(
                assessment: MenuHealthAssessment(status: 'safe'),
                profileComplete: false,
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('menu-health-status-caution')),
      findsOneWidget,
    );
    expect(find.text('รับประทานได้ แต่ควรระวัง'), findsOneWidget);
    expect(find.text('โซเดียมค่อนข้างสูง'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('menu-health-status-incomplete')),
      findsOneWidget,
    );
    expect(find.text('ยังตรวจสอบความเหมาะสมได้ไม่ครบ'), findsOneWidget);
  });

  testWidgets('daily nutrition exceedance dialog explains overages', (
    tester,
  ) async {
    const exceedances = [
      DailyNutritionExceedance(
        nutrientKey: 'protein',
        label: 'โปรตีน',
        unit: 'g',
        afterMenu: 105.3,
        goal: 94,
        excess: 11.3,
        percent: 112,
        isUpperLimit: false,
      ),
      DailyNutritionExceedance(
        nutrientKey: 'sodium',
        label: 'โซเดียม',
        unit: 'mg',
        afterMenu: 3919,
        goal: 2000,
        excess: 1919,
        percent: 196,
        isUpperLimit: true,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const DailyNutritionExceedanceDialog(
                  menuName: 'ข้าวผัดพริกแกงหมู',
                  quantity: 1,
                  exceedances: exceedances,
                  profileComplete: true,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('โภชนาการจะเกินเป้าหมายต่อวัน'), findsOneWidget);
    expect(find.text('โปรตีน'), findsOneWidget);
    expect(find.text('สูงกว่าเป้าหมาย 11.3 g'), findsOneWidget);
    expect(find.text('เกินขีดจำกัด 1919 mg'), findsOneWidget);
    expect(find.text('กลับไปปรับจำนวน'), findsOneWidget);
    expect(find.text('ยืนยันเพิ่มลงตะกร้า'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

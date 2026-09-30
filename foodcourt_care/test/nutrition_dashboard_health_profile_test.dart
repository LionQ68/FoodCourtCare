import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/dashboard/domain/models/nutrition_dashboard_data.dart';
import 'package:foodcourt_care/features/dashboard/presentation/widgets/nutrition_score_card.dart';
import 'package:foodcourt_care/features/dashboard/presentation/widgets/nutrition_history_card.dart';
import 'package:foodcourt_care/features/dashboard/presentation/widgets/health_pattern_insights_card.dart';
import 'package:foodcourt_care/features/dashboard/presentation/widgets/nutrition_progress_grid.dart';
import 'package:foodcourt_care/features/dashboard/presentation/widgets/recommended_intake_card.dart';
import 'package:foodcourt_care/features/dashboard/presentation/widgets/nutrition_loading_skeleton.dart';
import 'package:foodcourt_care/theme/app_theme.dart';

void main() {
  const demographics = Demographics(
    age: 26,
    gender: 'male',
    height: 165,
    weight: 60,
    bmi: 22,
    activityLevel: 'moderately_active',
  );
  const goal = NutritionValues(
    energy: 2635,
    protein: 117,
    carbohydrate: 200,
    fat: 73,
    sugar: 24,
    sodium: 2000,
  );
  const profileContext = DashboardHealthProfileContext(
    isComplete: true,
    healthGoalSlug: 'muscle_gain',
    healthGoalLabel: 'สร้างกล้ามเนื้อ',
    goalMode: 'disease_and_health_goal_adjusted',
    diseases: [
      HealthProfileReference(
        id: 1,
        name: 'โรคเบาหวาน (Diabetes)',
        slug: 'diabetes',
      ),
    ],
    allergies: [
      HealthProfileReference(id: 7, name: 'กุ้ง (Shrimp)', slug: 'shrimp'),
    ],
    appliedConditions: [
      AppliedHealthCondition(
        slug: 'diabetes',
        name: 'โรคเบาหวาน',
        impact: 'จำกัดน้ำตาลไม่เกิน 24 กรัม/วัน',
      ),
    ],
  );

  test(
    'parses the authoritative health-profile context from dashboard API',
    () {
      final data = NutritionDashboardData.fromJson({
        'today': {},
        'goal': {},
        'remaining': {},
        'water': {},
        'demographics': {
          'age': 26,
          'gender': 'male',
          'height': 165,
          'weight': 60,
          'bmi': 22,
          'activity_level': 'moderately_active',
        },
        'profile_context': {
          'is_complete': true,
          'health_goal': {'slug': 'muscle_gain', 'label': 'สร้างกล้ามเนื้อ'},
          'goal_mode': 'disease_and_health_goal_adjusted',
          'diseases': [
            {'id': 1, 'name': 'โรคเบาหวาน', 'slug': 'diabetes'},
          ],
          'allergies': [
            {'id': 7, 'name': 'กุ้ง', 'slug': 'shrimp'},
          ],
          'applied_conditions': [
            {'slug': 'diabetes', 'name': 'โรคเบาหวาน', 'impact': 'จำกัดน้ำตาล'},
          ],
        },
      });

      expect(data.profileContext.isComplete, isTrue);
      expect(data.profileContext.healthGoalSlug, 'muscle_gain');
      expect(data.profileContext.diseases.single.slug, 'diabetes');
      expect(data.profileContext.allergies.single.slug, 'shrimp');
      expect(
        data.profileContext.appliedConditions.single.impact,
        'จำกัดน้ำตาล',
      );
    },
  );

  testWidgets('shows profile inputs and disease adjustment at 360px', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecommendedIntakeCard(
              demographics: demographics,
              today: NutritionValues(
                energy: 937,
                protein: 47,
                carbohydrate: 100,
                fat: 31,
                sugar: 12,
                sodium: 1000,
              ),
              goal: goal,
              profileContext: profileContext,
            ),
          ),
        ),
      ),
    );

    expect(find.text('สร้างกล้ามเนื้อ'), findsOneWidget);
    expect(find.textContaining('วันนี้,'), findsOneWidget);
    expect(
      tester.getTopLeft(find.textContaining('วันนี้,')).dy,
      lessThan(tester.getTopLeft(find.text('เกณฑ์เป้าหมายโภชนาการของคุณ')).dy),
    );
    expect(find.text('โรคเบาหวาน (Diabetes)'), findsOneWidget);
    expect(find.text('กุ้ง (Shrimp)'), findsOneWidget);
    expect(find.textContaining('จำกัดน้ำตาลไม่เกิน 24'), findsOneWidget);
    expect(find.text('เป้าหมาย 50%'), findsOneWidget);
    expect(find.text('เหลือ 50%'), findsNWidgets(2));
    expect(find.text('937 / 2635 kcal'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('เพศ')).style?.color,
      AppTheme.primaryColor,
    );
    final nutritionComparisonTitle = tester.widget<Text>(
      find.text('โภชนาการที่ได้รับวันนี้เทียบเป้าหมาย'),
    );
    expect(nutritionComparisonTitle.style?.fontSize, 15);
    expect(nutritionComparisonTitle.style?.color, AppTheme.textDarkGray);
    expect(tester.takeException(), isNull);
  });

  testWidgets('daily cards distinguish reach goals from upper limits', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecommendedIntakeCard(
              demographics: demographics,
              today: NutritionValues(
                energy: 0,
                protein: 70,
                carbohydrate: 0,
                fat: 0,
                sugar: 0,
                sodium: 0,
              ),
              goal: NutritionValues(
                energy: 1874,
                protein: 94,
                carbohydrate: 200,
                fat: 62,
                sugar: 23,
                sodium: 2000,
              ),
              profileContext: profileContext,
              nutrients: [
                DashboardNutrient(
                  code: 'protein',
                  name: 'Protein',
                  nameTh: 'โปรตีน',
                  unit: 'g',
                  targetType: 'target',
                  consumed: 70,
                  minimum: null,
                  target: 94,
                  maximum: null,
                  dataStatus: 'available',
                  notes: [],
                  sources: [],
                ),
                DashboardNutrient(
                  code: 'fat',
                  name: 'Fat',
                  nameTh: 'ไขมัน',
                  unit: 'g',
                  targetType: 'upper_limit',
                  consumed: 0,
                  minimum: null,
                  target: null,
                  maximum: 62,
                  dataStatus: 'available',
                  notes: [],
                  sources: [],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('อีก 24 g จะถึงเป้าหมาย'), findsOneWidget);
    expect(find.text('แนะนำไม่เกิน 62 g'), findsOneWidget);
    expect(find.text('เป้าหมาย 0%'), findsNWidgets(2));
    expect(find.text('เหลือ 100%'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('CKD protein rule is shown as a disease-adjusted upper limit', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecommendedIntakeCard(
              demographics: demographics,
              today: NutritionValues(
                energy: 0,
                protein: 0,
                carbohydrate: 0,
                fat: 0,
                sugar: 0,
                sodium: 0,
              ),
              goal: goal,
              profileContext: profileContext,
              nutrients: [
                DashboardNutrient(
                  code: 'protein',
                  name: 'Protein',
                  nameTh: 'โปรตีน',
                  unit: 'g',
                  targetType: 'clinical_upper_limit',
                  consumed: 0,
                  minimum: null,
                  target: null,
                  maximum: 24,
                  dataStatus: 'no_intake',
                  notes: ['CKD G3b'],
                  sources: [],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final proteinCard = find.byKey(const ValueKey('daily-nutrient-protein'));
    expect(
      find.descendant(
        of: proteinCard,
        matching: find.text('แนะนำไม่เกิน 24 g'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: proteinCard, matching: find.text('0 / 24 g')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not present a nutrition score before any intake', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: NutritionScoreCard(score: 75, hasIntake: false)),
      ),
    );

    expect(find.text('ยังประเมินไม่ได้'), findsOneWidget);
    expect(find.text('75'), findsNothing);
    expect(find.text('–'), findsOneWidget);
  });

  test('parses nutrition history, completeness, and health insights', () {
    final data = NutritionDashboardData.fromJson({
      'today': {},
      'goal': {},
      'remaining': {},
      'water': {},
      'demographics': {},
      'profile_context': {},
      'history_period_days': 30,
      'nutrition_history': [
        {
          'date': '2026-09-04',
          'values': {'energy': 500, 'sodium': 800},
          'items': [
            {
              'id': 11,
              'order_id': 7,
              'order_number': 'FCC-0007',
              'completed_at': '2026-09-04T12:30:00+07:00',
              'menu_id': 3,
              'name': 'ข้าวกะเพราหมูสับ',
              'image_url': '',
              'quantity': 1,
              'nutrition_complete': true,
              'nutrition': {
                'energy': 500,
                'protein': 25,
                'carbohydrate': 60,
                'fat': 15,
                'sugar': 8,
                'sodium': 800,
              },
            },
          ],
          'complete_items': 1,
          'total_items': 1,
          'has_orders': true,
          'is_analyzable': true,
        },
      ],
      'history_summary': {
        'total_days': 30,
        'days_with_orders': 1,
        'analyzable_days': 1,
        'coverage_percent': 3,
        'complete_items': 1,
        'total_items': 1,
        'complete_item_percent': 100,
        'average': {'energy': 500, 'sodium': 800},
        'days_above_goal': {'sodium': 0},
      },
      'health_insights': [
        {
          'severity': 'info',
          'metric': 'sodium',
          'title': 'แนวโน้มโซเดียม',
          'message': 'ค่าเฉลี่ยไม่เกินเป้าหมาย',
          'observed': 800,
          'target': 1500,
          'unit': 'mg',
          'days_above_goal': 0,
        },
      ],
      'risk_assessment': {
        'status': 'insufficient_history',
        'title': 'ข้อมูลประวัติยังไม่เพียงพอ',
        'message': 'ต้องมีอย่างน้อย 7 วัน',
        'minimum_analyzable_days': 7,
      },
    });

    expect(data.historyPeriodDays, 30);
    expect(data.nutritionHistory.single.values.energy, 500);
    expect(data.nutritionHistory.single.items.single.name, 'ข้าวกะเพราหมูสับ');
    expect(data.nutritionHistory.single.items.single.nutrition?.sodium, 800);
    expect(data.historySummary.completeItemPercent, 100);
    expect(data.healthInsights.single.metric, 'sodium');
    expect(data.riskAssessment.status, 'insufficient_history');
  });

  testWidgets('history and health insight cards fit at 360x640', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final history = List.generate(
      7,
      (index) => NutritionHistoryDay(
        date: DateTime(2026, 9, index + 1),
        values: const NutritionValues(
          energy: 1400,
          protein: 70,
          carbohydrate: 180,
          fat: 45,
          sugar: 18,
          sodium: 1400,
        ),
        completeItems: 1,
        totalItems: 1,
        hasOrders: true,
        isAnalyzable: true,
        items: index == 6
            ? [
                NutritionHistoryItem(
                  id: 1,
                  orderId: 1,
                  orderNumber: 'EAT7-20260907-L',
                  completedAt: DateTime(2026, 9, 7, 12, 30),
                  menuId: 1,
                  name: 'ข้าวกะเพราหมูสับ',
                  imageUrl: '',
                  vendorName: 'ร้านกระทะเหล็ก เด็กมอ',
                  quantity: 1,
                  nutritionComplete: true,
                  nutrition: const NutritionValues(
                    energy: 620,
                    protein: 32,
                    carbohydrate: 78,
                    fat: 22,
                    sugar: 7,
                    sodium: 850,
                  ),
                ),
              ]
            : const [],
      ),
    );
    const summary = NutritionHistorySummary(
      totalDays: 7,
      daysWithOrders: 7,
      analyzableDays: 7,
      coveragePercent: 100,
      completeItems: 7,
      totalItems: 7,
      completeItemPercent: 100,
      average: NutritionValues(
        energy: 1400,
        protein: 70,
        carbohydrate: 180,
        fat: 45,
        sugar: 18,
        sodium: 1400,
      ),
      daysAboveGoal: {},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                NutritionHistoryCard(
                  selectedDays: 7,
                  summary: summary,
                  history: history,
                  goal: goal,
                  onPeriodChanged: (_) {},
                ),
                const HealthPatternInsightsCard(
                  assessment: RiskAssessment(
                    status: 'diet_pattern_ready',
                    title: 'พร้อมแสดงแนวโน้ม',
                    message: 'ไม่ใช่การวินิจฉัยโรค',
                    minimumAnalyzableDays: 7,
                  ),
                  insights: [
                    HealthInsight(
                      severity: 'info',
                      metric: 'sodium',
                      title: 'แนวโน้มโซเดียม',
                      message: 'ค่าเฉลี่ยไม่เกินเป้าหมาย',
                      observed: 1400,
                      target: 2000,
                      unit: 'mg',
                      daysAboveGoal: 0,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('ประวัติโภชนาการ'), findsOneWidget);
    expect(find.text('7 วัน'), findsOneWidget);
    expect(find.text('14 วัน'), findsOneWidget);
    expect(find.text('30 วัน'), findsNothing);
    expect(find.text('90 วัน'), findsNothing);
    expect(find.text('แนวโน้มที่สัมพันธ์กับสุขภาพ'), findsOneWidget);
    expect(find.text('พลังงานเฉลี่ย'), findsOneWidget);
    expect(find.text('โปรตีนเฉลี่ย'), findsOneWidget);
    expect(find.text('คาร์โบไฮเดรตเฉลี่ย'), findsOneWidget);
    expect(find.text('ไขมันเฉลี่ย'), findsOneWidget);
    expect(find.text('น้ำตาลเฉลี่ย'), findsOneWidget);
    expect(find.text('โซเดียมเฉลี่ย'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('open-nutrition-history-calendar')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('nutrition-history-calendar')),
      findsNothing,
    );
    expect(find.textContaining('วันที่วิเคราะห์ได้'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.byKey(const ValueKey('open-nutrition-history-calendar')),
    );
    await tester.pumpAndSettle();

    expect(find.text('ปฏิทินประวัติโภชนาการ'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('nutrition-history-calendar')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('nutrition-calendar-recorded-dot-2026-09-07')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(
      find.byKey(const ValueKey('nutrition-calendar-day-2026-09-07')),
    );
    await tester.tap(
      find.byKey(const ValueKey('nutrition-calendar-day-2026-09-07')),
    );
    await tester.pumpAndSettle();

    expect(find.text('รายละเอียดการรับประทาน'), findsOneWidget);
    expect(find.text('โภชนาการรวมของวันเทียบเป้าหมาย'), findsOneWidget);
    expect(find.textContaining('ยอดรวมจาก 1 รายการ'), findsOneWidget);
    expect(find.text('1400 / 2635 kcal'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('daily-nutrition-summary')),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNWidgets(6),
    );
    await tester.scrollUntilVisible(
      find.text('ข้าวกะเพราหมูสับ'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('ข้าวกะเพราหมูสับ'), findsOneWidget);
    expect(find.text('ร้านกระทะเหล็ก เด็กมอ'), findsOneWidget);
    expect(find.text('620 kcal'), findsOneWidget);
    expect(find.text('32 g'), findsOneWidget);
    expect(find.text('78 g'), findsOneWidget);
    expect(find.text('22 g'), findsOneWidget);
    expect(find.text('7 g'), findsOneWidget);
    expect(find.text('850 mg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nutrition grid uses its column width on desktop', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 650,
              child: NutritionProgressGrid(
                today: NutritionValues(
                  energy: 0,
                  protein: 0,
                  carbohydrate: 0,
                  fat: 0,
                  sugar: 0,
                  sodium: 0,
                ),
                goal: goal,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(NutritionProgressGrid), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all 26 nutrients render in a centered responsive dialog', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const codes = [
      'energy',
      'protein',
      'carbohydrate',
      'fat',
      'sugar',
      'sodium',
      'calcium',
      'phosphorus',
      'magnesium',
      'potassium',
      'iron',
      'zinc',
      'copper',
      'selenium',
      'vitamin_a',
      'vitamin_d',
      'vitamin_b1',
      'vitamin_b2',
      'niacin',
      'vitamin_c',
      'dietary_fiber',
      'saturated_fat',
      'trans_fat',
      'cholesterol',
      'folate',
      'vitamin_b12',
    ];
    final nutrients = List.generate(
      codes.length,
      (index) => DashboardNutrient(
        code: codes[index],
        name: 'Nutrient ${index + 1}',
        nameTh: 'สารอาหาร ${index + 1}',
        unit: index == 0 ? 'kcal' : 'mg',
        targetType: codes[index] == 'cholesterol'
            ? 'monitor_only'
            : codes[index] == 'sodium'
            ? 'upper_limit'
            : 'target',
        consumed: index + 1,
        minimum: null,
        target: codes[index] == 'cholesterol' || codes[index] == 'sodium'
            ? null
            : 100,
        maximum: codes[index] == 'sodium' ? 100 : null,
        dataStatus: 'available',
        notes: const ['เกณฑ์ทดสอบ'],
        sources: const [
          NutritionReferenceSource(
            code: 'test-source',
            organization: 'Test Organization',
            title: 'Reference',
            year: 2026,
            url: '',
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecommendedIntakeCard(
              demographics: demographics,
              today: const NutritionValues(
                energy: 0,
                protein: 0,
                carbohydrate: 0,
                fat: 0,
                sugar: 0,
                sodium: 0,
              ),
              goal: goal,
              profileContext: profileContext,
              nutrients: nutrients,
            ),
          ),
        ),
      ),
    );

    final detailsButton = find.text('ดูโภชนาการทั้งหมด 26 ค่า');
    await tester.ensureVisible(detailsButton);
    await tester.tap(detailsButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('all-nutrients-dialog')), findsOneWidget);
    final firstTile = find.byKey(const ValueKey('dashboard-nutrient-energy'));
    expect(firstTile, findsOneWidget);
    expect(
      find.descendant(
        of: firstTile,
        matching: find.textContaining('สารอาหาร 1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: firstTile, matching: find.textContaining('1 kcal')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: firstTile,
        matching: find.text('ค่าเป้าหมาย 100 kcal'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('dashboard-nutrient-sodium')),
        matching: find.text('แนะนำไม่เกิน 100 mg'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('dashboard-nutrient-cholesterol')),
        matching: find.text('ยังไม่มีเกณฑ์เป้าหมายทั่วไป'),
      ),
      findsOneWidget,
    );

    final firstCardAction = find.byKey(
      const ValueKey('dashboard-nutrient-expand-energy'),
    );
    await tester.ensureVisible(firstCardAction);
    await tester.pumpAndSettle();
    await tester.tap(firstCardAction);
    await tester.pumpAndSettle();
    expect(find.textContaining('เกณฑ์ทดสอบ'), findsOneWidget);
    expect(find.textContaining('Test Organization'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'NutritionLoadingSkeleton renders on mobile (360x640) without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: NutritionLoadingSkeleton())),
      );

      // Initial build and tick animation
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(NutritionLoadingSkeleton), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'NutritionLoadingSkeleton renders on desktop (1024x768) without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: NutritionLoadingSkeleton())),
      );

      // Initial build and tick animation
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(NutritionLoadingSkeleton), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

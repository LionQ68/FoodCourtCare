import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/home/presentation/widgets/recommendation_section.dart';
import 'package:foodcourt_care/features/menu/domain/models/home_recommendation_groups.dart';
import 'package:foodcourt_care/features/menu/domain/models/vendor_menu.dart';
import 'package:foodcourt_care/features/menu/presentation/providers/recommendations_provider.dart';
import 'package:foodcourt_care/features/menu/presentation/widgets/related_menu_list.dart';

void main() {
  group('Phase 12G.4B — Home Recommendation UI Widget Tests', () {
    test('home recommendation response preserves allergy warnings', () {
      final groups = HomeRecommendationGroups.fromJson({
        'data': {
          'meals': [
            {
              'reason': 'ผ่านการกรอง',
              'reasons': ['ผ่านการกรอง'],
              'warnings': ['ควรระวังการแพ้ข้ามกับกุ้ง'],
              'menu': {'id': 15, 'name': 'ข้าวผัดปู', 'price': 75},
            },
          ],
        },
      });

      expect(
        groups.meals.single.recommendationWarnings,
        equals(['ควรระวังการแพ้ข้ามกับกุ้ง']),
      );
    });

    testWidgets(
      'filtered recommendation is displayed without a percentage score',
      (WidgetTester tester) async {
        const meal = VendorMenu(
          id: 'rec_1',
          name: 'ข้าวอกไก่ย่าง',
          description: 'อกไก่ย่างคลีน',
          imagePath: 'assets/images/pad_thai.jpg',
          cookingTime: '10 นาที',
          price: 65.0,
          categoryId: '1',
          categorySlug: 'made-to-order',
          vendorId: 'v1',
          vendorName: 'ร้านคลีนดี',
          calories: 420.0,
          recommendationScore: 91.0,
          recommendationReasons: [
            'โปรตีนอยู่ในเป้าหมายวันนี้',
            'โซเดียมไม่สูง',
          ],
          nutritionPerServing: {'calories': 420},
          nutritionPer100g: {'calories': 120},
        );

        const groups = HomeRecommendationGroups(meals: [meal]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => groups,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(child: RecommendationSection()),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('เมนูอาหารที่เหมาะกับคุณ'), findsOneWidget);
        expect(find.textContaining('%'), findsNothing);
        expect(find.textContaining('91'), findsNothing);
        expect(find.text('ข้าวอกไก่ย่าง'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Real calculation-backed recommendation reasons are displayed',
      (WidgetTester tester) async {
        const meal = VendorMenu(
          id: 'rec_2',
          name: 'สลัดโรลอกไก่',
          description: 'สลัดผักสด',
          imagePath: 'assets/images/pad_thai.jpg',
          cookingTime: '5 นาที',
          price: 50.0,
          categoryId: '1',
          categorySlug: 'healthy-food',
          vendorId: 'v1',
          vendorName: 'ร้านสลัด',
          calories: 250.0,
          recommendationScore: 95.0,
          recommendationReasons: [
            'ควบคุมปริมาณโซเดียมต่ำ',
            'ให้พลังงาน 250 kcal',
          ],
        );

        const groups = HomeRecommendationGroups(meals: [meal]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => groups,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(child: RecommendationSection()),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.textContaining('ควบคุมปริมาณโซเดียมต่ำ'), findsOneWidget);
        expect(find.textContaining('ให้พลังงาน 250 kcal'), findsOneWidget);
      },
    );

    testWidgets(
      '4 & 5. Calories per serving and per-100g are displayed when available',
      (WidgetTester tester) async {
        const meal = VendorMenu(
          id: 'rec_3',
          name: 'ต้มยำกุ้งน้ำใส',
          description: 'ต้มยำ',
          imagePath: 'assets/images/pad_thai.jpg',
          cookingTime: '12 นาที',
          price: 80.0,
          categoryId: '1',
          categorySlug: 'made-to-order',
          vendorId: 'v1',
          vendorName: 'ร้านต้มยำ',
          calories: 320.0,
          nutritionPerServing: {'calories': 320},
          nutritionPer100g: {'calories': 80},
        );

        const groups = HomeRecommendationGroups(meals: [meal]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => groups,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(child: RecommendationSection()),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.textContaining('320 kcal / จาน'), findsOneWidget);
        expect(find.textContaining('80 kcal / 100g'), findsOneWidget);
      },
    );

    testWidgets('card does not show an indirect shrimp-allergy warning', (
      WidgetTester tester,
    ) async {
      const meal = VendorMenu(
        id: 'rec_warning',
        name: 'ข้าวผัดปู',
        description: 'ข้าวผัดปู',
        imagePath: 'assets/images/pad_thai.jpg',
        cookingTime: '10 นาที',
        price: 75.0,
        categoryId: '1',
        categorySlug: 'made-to-order',
        vendorId: 'v1',
        vendorName: 'ร้านข้าวผัด',
        calories: 380.0,
        recommendationReasons: ['ผ่านการกรองตามโรคประจำตัว'],
        recommendationWarnings: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeRecommendationGroupsProvider.overrideWith(
              (ref) async => const HomeRecommendationGroups(meals: [meal]),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: RecommendationSection()),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(meal.recommendationWarnings, isEmpty);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
      expect(find.textContaining('ซอสหอยนางรม'), findsNothing);
      expect(find.textContaining('ผ่านการกรองตามโรคประจำตัว'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('6. Missing per-100g data displays no fabricated number', (
      WidgetTester tester,
    ) async {
      const meal = VendorMenu(
        id: 'rec_4',
        name: 'เมนูไม่มีข้อมูล 100g',
        description: 'เมนูสด',
        imagePath: 'assets/images/pad_thai.jpg',
        cookingTime: '10 นาที',
        price: 60.0,
        categoryId: '1',
        categorySlug: 'made-to-order',
        vendorId: 'v1',
        vendorName: 'ร้านทั่วไป',
        calories: 400.0,
        nutritionPerServing: {'calories': 400},
        nutritionPer100g: null,
      );

      const groups = HomeRecommendationGroups(meals: [meal]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeRecommendationGroupsProvider.overrideWith(
              (ref) async => groups,
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: RecommendationSection()),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('400 kcal / จาน'), findsOneWidget);
      expect(find.textContaining('/ 100g'), findsNothing);
    });

    testWidgets(
      '7. Home renders only the personalized meal recommendation row',
      (WidgetTester tester) async {
        const meal = VendorMenu(
          id: 'rec_meal',
          name: 'ก๋วยเตี๋ยวเรืออกไก่',
          description: 'ก๋วยเตี๋ยวเรือ',
          imagePath: 'assets/images/pad_thai.jpg',
          cookingTime: '10 นาที',
          price: 60.0,
          categoryId: '10',
          categorySlug: 'noodles',
          vendorId: 'v1',
          vendorName: 'ร้านเส้น',
          calories: 410.0,
          recommendationScore: 88.0,
        );

        const drink = VendorMenu(
          id: 'rec_drink',
          name: 'ชาไทยเย็นหวานน้อย',
          description: 'ชาไทย',
          imagePath: 'assets/images/iced_tea.jpg',
          cookingTime: '3 นาที',
          price: 25.0,
          categoryId: '13',
          categorySlug: 'drinks-desserts',
          vendorId: 'v2',
          vendorName: 'ร้านเครื่องดื่ม',
          calories: 120.0,
          recommendationScore: 82.0,
        );

        const groups = HomeRecommendationGroups(
          meals: [meal],
          drinksDessertsSnacks: [drink],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => groups,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(child: RecommendationSection()),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('เมนูอาหารที่เหมาะกับคุณ'), findsOneWidget);
        expect(
          find.text('เครื่องดื่ม ของหวาน และของทานเล่นที่เหมาะกับคุณ'),
          findsNothing,
        );
        expect(find.text('ก๋วยเตี๋ยวเรืออกไก่'), findsOneWidget);
        expect(find.text('ชาไทยเย็นหวานน้อย'), findsNothing);
      },
    );

    testWidgets(
      '8. Empty safe-recommendation state displays required exact text',
      (WidgetTester tester) async {
        const groups = HomeRecommendationGroups(meals: []);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => groups,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(child: RecommendationSection()),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('ยังไม่พบเมนูอาหารที่เหมาะกับข้อมูลสุขภาพของคุณในขณะนี้'),
          findsOneWidget,
        );
      },
    );

    testWidgets('9. Error state works with retry button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeRecommendationGroupsProvider.overrideWithValue(
              AsyncValue<HomeRecommendationGroups>.error(
                Exception('Network error'),
                StackTrace.current,
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: RecommendationSection()),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('โหลดข้อมูลแนะนำล้มเหลว'), findsOneWidget);
      expect(find.text('ลองใหม่'), findsOneWidget);
    });

    testWidgets(
      '10. Favorite control toggles favorite state on RecommendationMenuCard',
      (WidgetTester tester) async {
        const meal = VendorMenu(
          id: 'rec_fav',
          name: 'แกงจืดเต้าหู้',
          description: 'แกงจืด',
          imagePath: 'assets/images/pad_thai.jpg',
          cookingTime: '8 นาที',
          price: 45.0,
          categoryId: '1',
          categorySlug: 'made-to-order',
          vendorId: 'v1',
          vendorName: 'ร้านต้ม',
          calories: 200.0,
        );

        const groups = HomeRecommendationGroups(meals: [meal]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => groups,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(child: RecommendationSection()),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final favButton = find.byIcon(Icons.favorite_border);
        expect(favButton, findsOneWidget);

        await tester.tap(favButton);
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.favorite), findsOneWidget);
      },
    );

    testWidgets(
      '11 & 12. Genuine 360x640 phone layout renders without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const meal = VendorMenu(
          id: 'rec_phone',
          name: 'ข้าวผัดปูคลีนพิเศษ',
          description: 'ข้าวผัดปู',
          imagePath: 'assets/images/pad_thai.jpg',
          cookingTime: '10 นาที',
          price: 75.0,
          categoryId: '1',
          categorySlug: 'made-to-order',
          vendorId: 'v1',
          vendorName: 'ร้านคลีน',
          calories: 380.0,
          recommendationScore: 89.0,
          recommendationReasons: ['พลังงานเหมาะสม', 'โซเดียมต่ำ'],
          recommendationWarnings: [
            'ควรระวังปู/ล็อบสเตอร์/กั้ง: อาจแพ้ข้ามกับกุ้ง',
          ],
          nutritionPerServing: {'calories': 380},
          nutritionPer100g: {'calories': 110},
        );

        const groups = HomeRecommendationGroups(meals: [meal]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => groups,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(child: RecommendationSection()),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('ข้าวผัดปูคลีนพิเศษ'), findsOneWidget);
      },
    );

    testWidgets(
      'related menus reuse home health-filtered meals and exclude current menu',
      (WidgetTester tester) async {
        const current = VendorMenu(
          id: 'current',
          name: 'เมนูปัจจุบัน',
          description: '',
          imagePath: '',
          cookingTime: '10 นาที',
          price: 50,
          categoryId: '1',
          vendorId: '1',
          vendorName: 'ร้านทดสอบ',
          calories: 300,
        );
        const safeMeal = VendorMenu(
          id: 'safe',
          name: 'เมนูที่ผ่านการกรองสุขภาพ',
          description: '',
          imagePath: '',
          cookingTime: '8 นาที',
          price: 60,
          categoryId: '1',
          vendorId: '1',
          vendorName: 'ร้านทดสอบ',
          calories: 280,
        );
        const drink = VendorMenu(
          id: 'drink',
          name: 'เครื่องดื่มนอกกลุ่มอาหาร',
          description: '',
          imagePath: '',
          cookingTime: '3 นาที',
          price: 30,
          categoryId: '13',
          vendorId: '1',
          vendorName: 'ร้านทดสอบ',
          calories: 120,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeRecommendationGroupsProvider.overrideWith(
                (ref) async => const HomeRecommendationGroups(
                  meals: [current, safeMeal],
                  drinksDessertsSnacks: [drink],
                ),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: RelatedMenuList(excludeMenuId: 'current')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('เมนูที่ผ่านการกรองสุขภาพ'), findsOneWidget);
        expect(find.text('เมนูปัจจุบัน'), findsNothing);
        expect(find.text('เครื่องดื่มนอกกลุ่มอาหาร'), findsNothing);
      },
    );
  });
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/core/api/api_client.dart';
import 'package:foodcourt_care/features/dashboard/presentation/widgets/manual_meal_dialog.dart';

class _Api extends Fake implements ApiClient {
  @override
  final Dio dio = Dio();
}

void main() {
  final menu = <String, dynamic>{
    'id': 9,
    'name': 'ข้าวผัดหมู',
    'image_url': '',
    'nutrition_snapshot': {
      'energy': 400,
      'protein': 20,
      'carbohydrate': 50,
      'fat': 10,
      'sugar': 4,
      'sodium': 600,
    },
  };

  testWidgets(
    'search selection shows six totals and saves a fractional external meal',
    (tester) async {
      final api = _Api();
      Map? saved;
      final searchQueries = <String>[];
      api.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.method == 'POST') saved = options.data as Map;
            if (options.method == 'GET') {
              searchQueries.add(options.queryParameters['q']?.toString() ?? '');
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: options.method == 'GET'
                    ? {
                        'data': [menu],
                        'has_more': false,
                      }
                    : {
                        'data': {'id': 1},
                      },
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<bool>(
                    context: context,
                    builder: (_) => ManualMealEditor(date: DateTime.now()),
                  ),
                  child: const Text('เพิ่ม'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('เพิ่ม'));
      await tester.pumpAndSettle();
      expect(searchQueries, ['']);
      await tester.enterText(find.byType(TextField).first, 'ข้าวผัดมู');
      await tester.pump(const Duration(milliseconds: 250));
      expect(searchQueries, ['']);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      expect(searchQueries.last, 'ข้าวผัดมู');
      await tester.tap(find.text('ข้าวผัดหมู'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'จำนวนจาน'), '0.5');
      await tester.pumpAndSettle();
      expect(find.text('200.0 kcal'), findsOneWidget);
      expect(find.text('300.0 mg'), findsOneWidget);
      expect(find.text('โปรตีน'), findsOneWidget);
      expect(find.text('คาร์โบไฮเดรต'), findsOneWidget);
      expect(find.text('ไขมัน'), findsOneWidget);
      expect(find.text('น้ำตาล'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'บันทึก'));
      await tester.pumpAndSettle();
      expect(saved?['quantity'], 0.5);
      expect(saved?['menu_id'], 9);
      expect(saved?['request_key'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(find.byType(ManualMealEditor), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'saved meal edits its amount without replacing the nutrition snapshot',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _Api();
      RequestOptions? request;
      api.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            request = options;
            handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: {}),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            home: Scaffold(
              body: ManualMealEditor(
                date: DateTime.now(),
                item: {
                  ...menu,
                  'id': 71,
                  'meal_type': 'Dinner',
                  'eaten_on': '2026-01-01',
                  'quantity': 0.5,
                  'note': '',
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('200.0 kcal'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'จำนวนจาน'), '1.5');
      await tester.tap(find.widgetWithText(FilledButton, 'บันทึก'));
      await tester.pumpAndSettle();
      expect(request?.method, 'PUT');
      expect(request?.path, '/dashboard/manual-meals/71');
      expect(request?.data['quantity'], 1.5);
      expect((request?.data as Map).containsKey('nutrition_snapshot'), false);
      expect(tester.takeException(), isNull);
    },
  );
}

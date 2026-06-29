import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/main.dart';

void main() {
  testWidgets('App renders Home Page smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: FoodCourtCareApp(),
      ),
    );

    // Allow GoRouter initialization and initial frame rendering
    await tester.pumpAndSettle();

    // Verify that the greeting starts rendering on screen.
    expect(find.textContaining('สวัสดีคุณ'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/health/domain/models/disease.dart';
import 'package:foodcourt_care/features/health/presentation/widgets/searchable_health_chips.dart';

void main() {
  testWidgets('fuzzy filters and creates an item at 360x640', (tester) async {
    Disease? selectedDisease;
    String? createdName;
    final selectedIds = <int>{};
    final items = <Disease>[
      const Disease(id: 1, name: 'โรคเบาหวาน (Diabetes)'),
      const Disease(id: 2, name: 'โรคหัวใจ (Heart Disease)'),
    ];

    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => SearchableHealthChips<Disease>(
                items: items,
                labelOf: (disease) => disease.name,
                isSelected: (disease) => selectedIds.contains(disease.id),
                onSelectionChanged: (disease, selected) {
                  setState(() {
                    selectedDisease = selected ? disease : null;
                    if (selected) {
                      selectedIds.add(disease.id);
                    } else {
                      selectedIds.remove(disease.id);
                    }
                  });
                },
                onClearAll: () {
                  setState(() {
                    selectedDisease = null;
                    selectedIds.clear();
                  });
                },
                onCreate: (name) async {
                  createdName = name;
                  final disease = Disease(id: 3, name: name);
                  setState(() => items.add(disease));
                  return disease;
                },
                searchHint: 'ค้นหาโรคประจำตัว',
                addLabel: 'เพิ่มโรคประจำตัว',
              ),
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'เบาหวาม');
    await tester.pump();

    expect(find.text('โรคเบาหวาน (Diabetes)'), findsOneWidget);
    expect(find.text('โรคหัวใจ (Heart Disease)'), findsNothing);

    await tester.tap(find.text('โรคเบาหวาน (Diabetes)'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'โรคภูมิแพ้ผิวหนัง');
    await tester.pump();
    await tester.tap(find.textContaining('เพิ่มโรคประจำตัว'));
    await tester.pumpAndSettle();

    expect(createdName, 'โรคภูมิแพ้ผิวหนัง');
    expect(selectedDisease?.name, 'โรคภูมิแพ้ผิวหนัง');
    expect(selectedIds, {1, 3});
    expect(find.text('รายการที่เลือก (กด × เพื่อนำออก)'), findsOneWidget);

    await tester.tap(find.text('นำออกทั้งหมด'));
    await tester.pumpAndSettle();

    expect(selectedDisease, isNull);
    expect(selectedIds, isEmpty);
    expect(tester.takeException(), isNull);
  });
}

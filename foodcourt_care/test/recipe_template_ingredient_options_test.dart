import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/admin/presentation/utils/recipe_template_ingredient_options.dart';

void main() {
  test('ingredient options contain each id exactly once', () {
    final options = RecipeTemplateIngredientOptions.merge([
      {'id': 16, 'name': 'ไข่'},
      {'id': 16, 'name': 'ไข่รายการซ้ำ'},
      {'id': 20, 'name': 'ข้าว'},
    ]);

    expect(options.map((item) => item['id']), [16, 20]);
  });

  test('selected ingredient missing from current page is retained', () {
    final options = RecipeTemplateIngredientOptions.merge(
      [
        {'id': 20, 'name': 'ข้าว'},
      ],
      selectedId: 16,
      selectedIngredient: {'id': 16, 'display_name': 'ไข่ไก่'},
    );

    expect(options.where((item) => item['id'] == 16), hasLength(1));
    expect(
      options.firstWhere((item) => item['id'] == 16)['display_name'],
      'ไข่ไก่',
    );
  });
}

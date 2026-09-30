class RecipeTemplateIngredientOptions {
  const RecipeTemplateIngredientOptions._();

  static int? idOf(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static List<Map<String, dynamic>> merge(
    Iterable<Map<String, dynamic>> catalog, {
    int? selectedId,
    Map<String, dynamic>? selectedIngredient,
  }) {
    final unique = <int, Map<String, dynamic>>{};

    for (final ingredient in catalog) {
      final id = idOf(ingredient['id']);
      if (id != null) unique.putIfAbsent(id, () => ingredient);
    }

    if (selectedId != null && !unique.containsKey(selectedId)) {
      final fallback = <String, dynamic>{
        ...?selectedIngredient,
        'id': selectedId,
      };
      fallback.putIfAbsent(
        'display_name',
        () => fallback['name'] ?? 'วัตถุดิบ #$selectedId',
      );
      unique[selectedId] = fallback;
    }

    return unique.values.toList(growable: false);
  }
}

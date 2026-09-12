class MenuOption {
  final int id;
  final int optionGroupId;
  final String name;
  final double priceAdjustment;
  final bool isDefault;
  final int sortOrder;

  MenuOption({
    required this.id,
    required this.optionGroupId,
    required this.name,
    required this.priceAdjustment,
    required this.isDefault,
    required this.sortOrder,
  });

  factory MenuOption.fromJson(Map<String, dynamic> json) {
    return MenuOption(
      id: json['id'] as int? ?? 0,
      optionGroupId: json['option_group_id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      priceAdjustment: double.tryParse(json['price_adjustment']?.toString() ?? '') ?? 0.0,
      isDefault: json['is_default'] == true || json['is_default'] == 1,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'option_group_id': optionGroupId,
      'name': name,
      'price_adjustment': priceAdjustment,
      'is_default': isDefault,
      'sort_order': sortOrder,
    };
  }
}

class MenuOptionGroup {
  final int id;
  final int vendorMenuId;
  final String name;
  final String selectionType; // 'single', 'multiple'
  final int minimum;
  final int maximum;
  final int sortOrder;
  final List<MenuOption> options;

  MenuOptionGroup({
    required this.id,
    required this.vendorMenuId,
    required this.name,
    required this.selectionType,
    required this.minimum,
    required this.maximum,
    required this.sortOrder,
    required this.options,
  });

  factory MenuOptionGroup.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['options'] as List<dynamic>? ?? [];
    return MenuOptionGroup(
      id: json['id'] as int? ?? 0,
      vendorMenuId: json['vendor_menu_id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      selectionType: json['selection_type'] as String? ?? 'single',
      minimum: json['minimum'] as int? ?? 0,
      maximum: json['maximum'] as int? ?? 1,
      sortOrder: json['sort_order'] as int? ?? 0,
      options: rawOpts.map((e) => MenuOption.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendor_menu_id': vendorMenuId,
      'name': name,
      'selection_type': selectionType,
      'minimum': minimum,
      'maximum': maximum,
      'sort_order': sortOrder,
      'options': options.map((e) => e.toJson()).toList(),
    };
  }
}

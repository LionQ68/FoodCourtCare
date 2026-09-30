class IngredientModel {
  final int id;
  final int? vendorId;
  final int categoryId;
  final String categoryName;
  final String name;
  final String? nameTh;
  final String? image;
  final String? imageUrl;
  final String baseUnit;
  final String? displayUnit;
  final double weightPerUnit;
  final double? densityGPerMl;
  final double calories100g;
  final double protein100g;
  final double carbs100g;
  final double fat100g;
  final double sugar100g;
  final double sodium100g;
  final String nutritionSource;
  final double? costPerUnit;
  final String? supplier;
  final String? barcode;
  final String? notes;
  final bool isActive;
  final List<String> aliases;
  final List<IngredientNutrientValueModel> nutrientValues;
  final IngredientSourceReferenceModel? sourceReference;

  const IngredientModel({
    required this.id,
    this.vendorId,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    this.nameTh,
    this.image,
    this.imageUrl,
    required this.baseUnit,
    this.displayUnit,
    required this.weightPerUnit,
    this.densityGPerMl,
    required this.calories100g,
    required this.protein100g,
    required this.carbs100g,
    required this.fat100g,
    required this.sugar100g,
    required this.sodium100g,
    required this.nutritionSource,
    this.costPerUnit,
    this.supplier,
    this.barcode,
    this.notes,
    required this.isActive,
    this.aliases = const [],
    this.nutrientValues = const [],
    this.sourceReference,
  });

  bool get isGlobal => vendorId == null;

  String get displayName {
    final thaiName = nameTh?.trim() ?? '';
    return thaiName.isNotEmpty ? thaiName : name;
  }

  String get bilingualDisplayName {
    final thaiName = nameTh?.trim() ?? '';
    final englishName = name.trim();
    if (thaiName.isEmpty) return englishName;
    if (englishName.isEmpty ||
        thaiName.toLowerCase() == englishName.toLowerCase()) {
      return thaiName;
    }
    return '$thaiName ($englishName)';
  }

  String get effectiveNutritionSource =>
      sourceReference?.sourceName?.trim().isNotEmpty == true
      ? sourceReference!.sourceName!
      : nutritionSource;

  IngredientNutrientValueModel? nutrientByCode(String code) {
    for (final nutrient in nutrientValues) {
      if (nutrient.code == code) return nutrient;
    }
    return null;
  }

  factory IngredientModel.fromJson(Map<String, dynamic> json) {
    var rawAliases = json['aliases'];
    List<String> parsedAliases = [];
    if (rawAliases is List) {
      parsedAliases = rawAliases.map((e) => e.toString()).toList();
    }
    final rawNutrients = json['nutrient_values'];
    final parsedNutrients = rawNutrients is List
        ? rawNutrients
              .whereType<Map>()
              .map(
                (item) => IngredientNutrientValueModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <IngredientNutrientValueModel>[];
    final rawSourceReference = json['source_reference'];

    return IngredientModel(
      id: json['id'],
      vendorId: json['vendor_id'],
      categoryId: json['category_id'] ?? 0,
      categoryName: json['category'] ?? 'อื่นๆ',
      name: json['name'] ?? '',
      nameTh: json['name_th'],
      image: json['image'],
      imageUrl: json['image_url'],
      baseUnit: json['base_unit'] ?? 'g',
      displayUnit: json['display_unit'],
      weightPerUnit:
          double.tryParse(json['weight_per_unit']?.toString() ?? '1.0') ?? 1.0,
      densityGPerMl: double.tryParse(
        json['density_g_per_ml']?.toString() ?? '',
      ),
      calories100g:
          double.tryParse(json['calories_100g']?.toString() ?? '0.0') ?? 0.0,
      protein100g:
          double.tryParse(json['protein_100g']?.toString() ?? '0.0') ?? 0.0,
      carbs100g:
          double.tryParse(json['carbs_100g']?.toString() ?? '0.0') ?? 0.0,
      fat100g: double.tryParse(json['fat_100g']?.toString() ?? '0.0') ?? 0.0,
      sugar100g:
          double.tryParse(json['sugar_100g']?.toString() ?? '0.0') ?? 0.0,
      sodium100g:
          double.tryParse(json['sodium_100g']?.toString() ?? '0.0') ?? 0.0,
      nutritionSource: json['nutrition_source'] ?? 'Manual',
      costPerUnit: json['cost_per_unit'] != null
          ? double.tryParse(json['cost_per_unit']?.toString() ?? '')
          : null,
      supplier: json['supplier'],
      barcode: json['barcode'],
      notes: json['notes'],
      isActive: json['is_active'] == true || json['is_active'] == 1,
      aliases: parsedAliases,
      nutrientValues: parsedNutrients,
      sourceReference: rawSourceReference is Map
          ? IngredientSourceReferenceModel.fromJson(
              Map<String, dynamic>.from(rawSourceReference),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendor_id': vendorId,
      'category_id': categoryId,
      'category': categoryName,
      'name': name,
      'name_th': nameTh,
      'image': image,
      'image_url': imageUrl,
      'base_unit': baseUnit,
      'display_unit': displayUnit,
      'weight_per_unit': weightPerUnit,
      'density_g_per_ml': densityGPerMl,
      'calories_100g': calories100g,
      'protein_100g': protein100g,
      'carbs_100g': carbs100g,
      'fat_100g': fat100g,
      'sugar_100g': sugar100g,
      'sodium_100g': sodium100g,
      'nutrition_source': nutritionSource,
      'cost_per_unit': costPerUnit,
      'supplier': supplier,
      'barcode': barcode,
      'notes': notes,
      'is_active': isActive ? 1 : 0,
      'aliases': aliases,
      'nutrient_values': nutrientValues.map((item) => item.toJson()).toList(),
      'source_reference': sourceReference?.toJson(),
    };
  }
}

class IngredientNutrientValueModel {
  final String code;
  final String name;
  final String nameTh;
  final double? value;
  final String unit;
  final String status;
  final String? sourceNutrientCode;

  const IngredientNutrientValueModel({
    required this.code,
    required this.name,
    required this.nameTh,
    this.value,
    required this.unit,
    required this.status,
    this.sourceNutrientCode,
  });

  bool get hasValue =>
      value != null && (status == 'available' || status == 'trace');

  factory IngredientNutrientValueModel.fromJson(Map<String, dynamic> json) {
    return IngredientNutrientValueModel(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameTh: json['name_th']?.toString() ?? '',
      value: json['value'] == null
          ? null
          : double.tryParse(json['value'].toString()),
      unit: json['unit']?.toString() ?? '',
      status: json['status']?.toString() ?? 'not_analysed',
      sourceNutrientCode: json['source_nutrient_code']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'name_th': nameTh,
    'value': value,
    'unit': unit,
    'status': status,
    'source_nutrient_code': sourceNutrientCode,
  };
}

class IngredientSourceReferenceModel {
  final String? sourceCode;
  final String? sourceName;
  final String? sourceRecordId;
  final String? referenceName;
  final String? referenceNameTh;
  final String? datasetName;
  final String? datasetVersion;
  final String? sourceUrl;
  final double? basisAmount;
  final String? basisUnit;
  final String? verificationStatus;

  const IngredientSourceReferenceModel({
    this.sourceCode,
    this.sourceName,
    this.sourceRecordId,
    this.referenceName,
    this.referenceNameTh,
    this.datasetName,
    this.datasetVersion,
    this.sourceUrl,
    this.basisAmount,
    this.basisUnit,
    this.verificationStatus,
  });

  factory IngredientSourceReferenceModel.fromJson(Map<String, dynamic> json) {
    return IngredientSourceReferenceModel(
      sourceCode: json['source_code']?.toString(),
      sourceName: json['source_name']?.toString(),
      sourceRecordId: json['source_record_id']?.toString(),
      referenceName: json['reference_name']?.toString(),
      referenceNameTh: json['reference_name_th']?.toString(),
      datasetName: json['dataset_name']?.toString(),
      datasetVersion: json['dataset_version']?.toString(),
      sourceUrl: json['source_url']?.toString(),
      basisAmount: json['basis_amount'] == null
          ? null
          : double.tryParse(json['basis_amount'].toString()),
      basisUnit: json['basis_unit']?.toString(),
      verificationStatus: json['verification_status']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'source_code': sourceCode,
    'source_name': sourceName,
    'source_record_id': sourceRecordId,
    'reference_name': referenceName,
    'reference_name_th': referenceNameTh,
    'dataset_name': datasetName,
    'dataset_version': datasetVersion,
    'source_url': sourceUrl,
    'basis_amount': basisAmount,
    'basis_unit': basisUnit,
    'verification_status': verificationStatus,
  };
}

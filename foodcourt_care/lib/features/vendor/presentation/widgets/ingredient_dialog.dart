import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/ingredient_model.dart';
import '../../domain/models/ingredient_nutrient_definition.dart';
import '../providers/ingredient_provider.dart';
import '../utils/ingredient_presentation.dart';

class IngredientDialog extends ConsumerStatefulWidget {
  final IngredientModel? ingredient;
  final List<Map<String, dynamic>> categories;
  final Future<void> Function(Map<String, dynamic> data, dynamic imageFile)
  onSave;

  const IngredientDialog({
    super.key,
    this.ingredient,
    required this.categories,
    required this.onSave,
  });

  @override
  ConsumerState<IngredientDialog> createState() => _IngredientDialogState();
}

class _IngredientDialogState extends ConsumerState<IngredientDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _nameThController;
  late TextEditingController _weightController;
  late TextEditingController _densityController;
  late TextEditingController _costController;
  late TextEditingController _supplierController;
  late TextEditingController _barcodeController;
  late TextEditingController _notesController;

  late TextEditingController _caloriesController;
  late TextEditingController _proteinController;
  late TextEditingController _carbsController;
  late TextEditingController _fatController;
  late TextEditingController _sugarController;
  late TextEditingController _sodiumController;
  final Map<String, TextEditingController> _additionalNutrientControllers = {};

  int? _selectedCategoryId;
  String _selectedBaseUnit = 'g';
  String _selectedDisplayUnit = 'piece';
  String _nutritionSource = 'Manual';

  bool _isLoading = false;
  String? _errorMessage;
  bool _isAutoFilled = false;
  String? _autoFilledIngredientName;
  Timer? _debounceTimer;

  final List<String> _baseUnits = ['g', 'ml'];
  final List<String> _displayUnits = [
    'piece',
    'egg',
    'tablespoon',
    'teaspoon',
    'cup',
    'bottle',
    'bowl',
    'can',
    'pack',
  ];

  @override
  void initState() {
    super.initState();
    final ing = widget.ingredient;
    _nameController = TextEditingController(text: ing?.name ?? '');
    _nameThController = TextEditingController(text: ing?.nameTh ?? '');
    _weightController = TextEditingController(
      text: ing?.weightPerUnit.toString() ?? '1.0',
    );
    _densityController = TextEditingController(
      text: ing?.densityGPerMl?.toString() ?? '',
    );
    _costController = TextEditingController(
      text: ing?.costPerUnit?.toString() ?? '',
    );
    _supplierController = TextEditingController(text: ing?.supplier ?? '');
    _barcodeController = TextEditingController(text: ing?.barcode ?? '');
    _notesController = TextEditingController(text: ing?.notes ?? '');

    _caloriesController = TextEditingController(
      text: _initialNutrientText(ing, 'energy', ing?.calories100g),
    );
    _proteinController = TextEditingController(
      text: _initialNutrientText(ing, 'protein', ing?.protein100g),
    );
    _carbsController = TextEditingController(
      text: _initialNutrientText(ing, 'carbohydrate', ing?.carbs100g),
    );
    _fatController = TextEditingController(
      text: _initialNutrientText(ing, 'fat', ing?.fat100g),
    );
    _sugarController = TextEditingController(
      text: _initialNutrientText(ing, 'sugar', ing?.sugar100g),
    );
    _sodiumController = TextEditingController(
      text: _initialNutrientText(ing, 'sodium', ing?.sodium100g),
    );
    for (final definition in ingredientNutrientDefinitions) {
      if (primaryIngredientNutrientCodes.contains(definition.code)) continue;
      _additionalNutrientControllers[definition.code] = TextEditingController(
        text: _initialNutrientText(ing, definition.code, null),
      );
    }

    if (ing != null) {
      _selectedCategoryId = ing.categoryId;
      _selectedBaseUnit = ing.baseUnit;
      _selectedDisplayUnit = ing.displayUnit ?? 'piece';
      _nutritionSource = ing.nutritionSource;
    } else {
      if (widget.categories.isNotEmpty) {
        _selectedCategoryId = widget.categories.first['id'] as int;
      }
      _nameController.addListener(_onNameChanged);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _nameThController.dispose();
    _weightController.dispose();
    _densityController.dispose();
    _costController.dispose();
    _supplierController.dispose();
    _barcodeController.dispose();
    _notesController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _sugarController.dispose();
    _sodiumController.dispose();
    for (final controller in _additionalNutrientControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onNameChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 800), () {
      _triggerAutocompleteLookup();
    });
  }

  Future<void> _triggerAutocompleteLookup() async {
    final query = _nameController.text.trim();
    if (query.isEmpty) return;

    final result = await ref.read(ingredientProvider.notifier).lookup(query);
    if (!mounted || _nameController.text.trim() != query || result == null) {
      return;
    }

    _weightController.text = result.weightPerUnit.toString();
    _densityController.text = result.densityGPerMl?.toString() ?? '';
    _caloriesController.text = result.calories100g.toString();
    _proteinController.text = result.protein100g.toString();
    _carbsController.text = result.carbs100g.toString();
    _fatController.text = result.fat100g.toString();
    _sugarController.text = result.sugar100g.toString();
    _sodiumController.text = result.sodium100g.toString();
    for (final entry in _additionalNutrientControllers.entries) {
      final nutrient = result.nutrientByCode(entry.key);
      entry.value.text = nutrient?.hasValue == true
          ? _plainNumber(nutrient!.value!)
          : '';
    }
    if (_nameThController.text.trim().isEmpty) {
      _nameThController.text = result.nameTh ?? '';
    }

    setState(() {
      _selectedCategoryId = result.categoryId;
      _selectedBaseUnit = result.baseUnit;
      _selectedDisplayUnit = result.displayUnit ?? 'piece';
      _nutritionSource = result.nutritionSource;
      _isAutoFilled = true;
      _autoFilledIngredientName = result.displayName;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final data = {
      'name': _nameController.text.trim(),
      'name_th': _nameThController.text.trim().isEmpty
          ? null
          : _nameThController.text.trim(),
      'category_id': _selectedCategoryId,
      'base_unit': _selectedBaseUnit,
      'display_unit': _selectedDisplayUnit,
      'weight_per_unit': double.tryParse(_weightController.text) ?? 1.0,
      'density_g_per_ml':
          _selectedBaseUnit == 'ml' && _densityController.text.trim().isNotEmpty
          ? double.tryParse(_densityController.text)
          : null,
      'calories_100g': double.tryParse(_caloriesController.text) ?? 0.0,
      'protein_100g': double.tryParse(_proteinController.text) ?? 0.0,
      'carbs_100g': double.tryParse(_carbsController.text) ?? 0.0,
      'fat_100g': double.tryParse(_fatController.text) ?? 0.0,
      'sugar_100g': double.tryParse(_sugarController.text) ?? 0.0,
      'sodium_100g': double.tryParse(_sodiumController.text) ?? 0.0,
      'nutrition_source': _nutritionSource,
      'cost_per_unit': _costController.text.isNotEmpty
          ? (double.tryParse(_costController.text) ?? 0.0)
          : null,
      'supplier': _supplierController.text.trim(),
      'barcode': _barcodeController.text.trim(),
      'notes': _notesController.text.trim(),
      'is_active': (widget.ingredient?.isActive ?? true) ? 1 : 0,
      'nutrient_values': _buildNutrientPayload(),
    };

    try {
      await widget.onSave(data, null);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      });
    }
  }

  String? _requiredText(String? value, String message, {int? maxLength}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return message;
    if (maxLength != null && trimmed.length > maxLength) {
      return 'ต้องไม่เกิน $maxLength ตัวอักษร';
    }
    return null;
  }

  String _initialNutrientText(
    IngredientModel? ingredient,
    String code,
    double? legacyValue,
  ) {
    if (ingredient == null) return '';
    final nutrient = ingredient.nutrientByCode(code);
    if (nutrient != null) {
      return nutrient.hasValue ? _plainNumber(nutrient.value!) : '';
    }
    return legacyValue == null ? '' : _plainNumber(legacyValue);
  }

  String _plainNumber(double value) => value == value.truncateToDouble()
      ? value.toInt().toString()
      : value.toString();

  TextEditingController _controllerForNutrient(String code) => switch (code) {
    'energy' => _caloriesController,
    'protein' => _proteinController,
    'carbohydrate' => _carbsController,
    'fat' => _fatController,
    'sugar' => _sugarController,
    'sodium' => _sodiumController,
    _ => _additionalNutrientControllers[code]!,
  };

  List<Map<String, dynamic>> _buildNutrientPayload() {
    return ingredientNutrientDefinitions.map((definition) {
      final raw = _controllerForNutrient(definition.code).text.trim();
      final value = raw.isEmpty ? null : double.tryParse(raw);
      return <String, dynamic>{
        'code': definition.code,
        'value': value,
        'status': value == null ? 'not_analysed' : 'available',
      };
    }).toList();
  }

  String? _optionalNumberValidator(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return _numberValidator(trimmed, 'กรุณากรอกตัวเลขให้ถูกต้อง');
  }

  String? _numberValidator(
    String? value,
    String requiredMessage, {
    bool mustBePositive = false,
  }) {
    if (value == null || value.trim().isEmpty) return requiredMessage;
    final parsed = double.tryParse(value);
    if (parsed == null) return requiredMessage;
    if (mustBePositive ? parsed <= 0 : parsed < 0) {
      return mustBePositive ? 'ต้องมากกว่า 0' : 'ต้องมากกว่าหรือเท่ากับ 0';
    }
    if (parsed > 999999.99) return 'ค่ามากเกินไป';
    return null;
  }

  Widget _responsivePair(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 500) {
          return Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index < children.length - 1) const SizedBox(height: 14),
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              Expanded(child: children[index]),
              if (index < children.length - 1) const SizedBox(width: 14),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.ingredient == null
        ? 'เพิ่มวัตถุดิบใหม่'
        : 'แก้ไขวัตถุดิบ';
    final viewport = MediaQuery.sizeOf(context);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: viewport.width < 640 ? 16 : 40,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 8,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: viewport.height * 0.9,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 18,
                ),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppTheme.textLightGray,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_errorMessage != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFEE2E2),
                              ),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        if (_isAutoFilled) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFDCFCE7),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.green,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '✨ ดึงข้อมูล $_autoFilledIngredientName จากคลังกลางสำเร็จ (ที่มา: $_nutritionSource)',
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.clear,
                                    color: Colors.green,
                                    size: 16,
                                  ),
                                  onPressed: () => setState(() {
                                    _isAutoFilled = false;
                                    _autoFilledIngredientName = null;
                                  }),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        const Text(
                          'ข้อมูลทั่วไป (General Info)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _responsivePair([
                          TextFormField(
                            controller: _nameController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _buildInputDecoration(
                              'ชื่อภาษาอังกฤษ *',
                              Icons.abc,
                            ),
                            validator: (value) => _requiredText(
                              value,
                              'กรุณากรอกชื่อวัตถุดิบ',
                              maxLength: 150,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _triggerAutocompleteLookup,
                            icon: const Icon(Icons.search_rounded, size: 16),
                            label: const Text('ค้นหาต้นแบบ'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ]),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _nameThController,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: _buildInputDecoration(
                            'ชื่อภาษาไทย (แสดงเป็นชื่อหลัก)',
                            Icons.translate_rounded,
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            return trimmed.length > 150
                                ? 'ต้องไม่เกิน 150 ตัวอักษร'
                                : null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _responsivePair([
                          DropdownButtonFormField<int>(
                            key: ValueKey(_selectedCategoryId),
                            initialValue: _selectedCategoryId,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _buildInputDecoration(
                              'หมวดหมู่ *',
                              Icons.category_outlined,
                            ),
                            items: widget.categories.map((cat) {
                              return DropdownMenuItem<int>(
                                value: cat['id'] as int,
                                child: Text(cat['name'] as String),
                              );
                            }).toList(),
                            onChanged: (val) =>
                                setState(() => _selectedCategoryId = val),
                            validator: (v) =>
                                v == null ? 'กรุณาเลือกหมวดหมู่' : null,
                          ),
                          DropdownButtonFormField<String>(
                            key: ValueKey(_selectedBaseUnit),
                            initialValue: _selectedBaseUnit,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _buildInputDecoration(
                              'หน่วยน้ำหนักหลัก *',
                              Icons.scale_outlined,
                            ),
                            items: _baseUnits.map((unit) {
                              return DropdownMenuItem<String>(
                                value: unit,
                                child: Text(vendorIngredientUnitLabel(unit)),
                              );
                            }).toList(),
                            onChanged: (val) =>
                                setState(() => _selectedBaseUnit = val ?? 'g'),
                          ),
                        ]),
                        const SizedBox(height: 14),
                        _responsivePair([
                          DropdownButtonFormField<String>(
                            key: ValueKey(_selectedDisplayUnit),
                            initialValue: _selectedDisplayUnit,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: _buildInputDecoration(
                              'หน่วยการใช้จริง *',
                              Icons.widgets_outlined,
                            ),
                            items: _displayUnits.map((unit) {
                              return DropdownMenuItem<String>(
                                value: unit,
                                child: Text(vendorIngredientUnitLabel(unit)),
                              );
                            }).toList(),
                            onChanged: (val) => setState(
                              () => _selectedDisplayUnit = val ?? 'piece',
                            ),
                          ),
                          TextFormField(
                            controller: _weightController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'น้ำหนัก/หน่วย (กรัม) *',
                              Icons.straighten_outlined,
                            ),
                            validator: (value) => _numberValidator(
                              value,
                              'กรุณากรอกน้ำหนัก',
                              mustBePositive: true,
                            ),
                          ),
                        ]),
                        if (_selectedBaseUnit == 'ml') ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _densityController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'ความหนาแน่น (กรัม/มล.) — จำเป็นเมื่อใช้หน่วยปริมาตร',
                              Icons.science_outlined,
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? null
                                : _numberValidator(
                                    value,
                                    'กรุณากรอกความหนาแน่นให้ถูกต้อง',
                                    mustBePositive: true,
                                  ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _notesController,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          decoration: _buildInputDecoration(
                            'หมายเหตุ/คำอธิบายเพิ่ม',
                            Icons.notes_outlined,
                          ),
                        ),
                        const SizedBox(height: 24),

                        const Text(
                          'ข้อมูลโภชนาการต่อ 100 กรัม (Nutrition Info / 100g)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'แหล่งข้อมูล: $_nutritionSource • ช่องที่เว้นว่างจะบันทึกเป็น “ไม่มีข้อมูลวิเคราะห์”',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _responsivePair([
                          TextFormField(
                            controller: _caloriesController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'พลังงานทั้งหมด (kcal)',
                              Icons.bolt_outlined,
                            ),
                            validator: _optionalNumberValidator,
                          ),
                          TextFormField(
                            controller: _proteinController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'โปรตีน (g)',
                              Icons.fitness_center_outlined,
                            ),
                            validator: _optionalNumberValidator,
                          ),
                        ]),
                        const SizedBox(height: 14),
                        _responsivePair([
                          TextFormField(
                            controller: _carbsController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'คาร์โบไฮเดรต (g)',
                              Icons.cookie_outlined,
                            ),
                            validator: _optionalNumberValidator,
                          ),
                          TextFormField(
                            controller: _fatController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'ไขมันทั้งหมด (g)',
                              Icons.water_drop_outlined,
                            ),
                            validator: _optionalNumberValidator,
                          ),
                        ]),
                        const SizedBox(height: 14),
                        _responsivePair([
                          TextFormField(
                            controller: _sugarController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'น้ำตาล (g)',
                              Icons.cookie_outlined,
                            ),
                            validator: _optionalNumberValidator,
                          ),
                          TextFormField(
                            controller: _sodiumController,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              'โซเดียม (mg)',
                              Icons.soup_kitchen_outlined,
                            ),
                            validator: _optionalNumberValidator,
                          ),
                        ]),
                        const SizedBox(height: 12),
                        Material(
                          color: const Color(0xFFF9FAFB),
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          child: ExpansionTile(
                            key: const ValueKey(
                              'additional-ingredient-nutrients',
                            ),
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              14,
                              0,
                              14,
                              14,
                            ),
                            title: const Text(
                              'วิตามิน แร่ธาตุ และค่าโภชนาการเพิ่มเติม',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            subtitle: const Text(
                              '20 รายการ • เว้นว่างเมื่อไม่มีข้อมูลวิเคราะห์',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppTheme.textMediumGray,
                              ),
                            ),
                            children: [
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final definitions =
                                      ingredientNutrientDefinitions
                                          .where(
                                            (item) =>
                                                !primaryIngredientNutrientCodes
                                                    .contains(item.code),
                                          )
                                          .toList();
                                  final columns = constraints.maxWidth < 500
                                      ? 1
                                      : 2;
                                  const spacing = 12.0;
                                  final width =
                                      (constraints.maxWidth -
                                          spacing * (columns - 1)) /
                                      columns;
                                  return Wrap(
                                    spacing: spacing,
                                    runSpacing: spacing,
                                    children: [
                                      for (final definition in definitions)
                                        SizedBox(
                                          width: width,
                                          child: TextFormField(
                                            key: ValueKey(
                                              'nutrient-input-${definition.code}',
                                            ),
                                            controller:
                                                _additionalNutrientControllers[definition
                                                    .code],
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: Colors.black87,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            keyboardType:
                                                const TextInputType.numberWithOptions(
                                                  decimal: true,
                                                ),
                                            decoration: _buildInputDecoration(
                                              '${definition.nameTh} (${definition.unit})',
                                              Icons.science_outlined,
                                            ),
                                            validator: _optionalNumberValidator,
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      child: const Text(
                        'ยกเลิก',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'บันทึก',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String labelText, IconData icon) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(
        color: Color(0xFF6B7280),
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: const TextStyle(
        color: Color(0xFF9CA3AF),
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
      floatingLabelStyle: const TextStyle(
        color: Colors.black87,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(icon, color: Colors.black54, size: 18),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}

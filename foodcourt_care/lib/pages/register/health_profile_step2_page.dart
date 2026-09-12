import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/widgets/auth_button.dart';
import '../../features/auth/presentation/widgets/auth_text_field.dart';
import '../../features/auth/presentation/widgets/error_dialog.dart';
import '../../features/health/domain/models/allergen.dart';
import '../../features/health/presentation/providers/health_provider.dart';
import '../../features/health/presentation/widgets/searchable_health_chips.dart';
import '../../theme/app_theme.dart';

class HealthProfileStep2Page extends ConsumerStatefulWidget {
  const HealthProfileStep2Page({super.key});

  @override
  ConsumerState<HealthProfileStep2Page> createState() =>
      _HealthProfileStep2PageState();
}

class _HealthProfileStep2PageState
    extends ConsumerState<HealthProfileStep2Page> {
  final _dietaryController = TextEditingController();

  final List<Allergen> _selectedAllergens = [];
  final List<Allergen> _customAllergens = [];
  String _selectedGoal = 'เพื่อสุขภาพที่ดี';
  bool _isInitialized = false;
  bool _didHydrateAllergenSelection = false;
  List<int> _profileAllergenIds = [];

  final List<String> _goals = [
    'เพื่อสุขภาพที่ดี',
    'ลดน้ำหนัก',
    'เพิ่มน้ำหนัก',
    'สร้างกล้ามเนื้อ',
  ];

  String _normalizeGoal(String? value) {
    final goal = value?.trim() ?? '';
    if (_goals.contains(goal)) return goal;

    return switch (goal) {
      'ควบคุมน้ำหนัก/ลดน้ำหนัก' => 'ลดน้ำหนัก',
      _ => 'เพื่อสุขภาพที่ดี',
    };
  }

  @override
  void dispose() {
    _dietaryController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    ref
        .read(healthOnboardingProvider.notifier)
        .updateStep2(
          allergens: _selectedAllergens,
          healthGoal: _selectedGoal,
          dietaryPreferences: _dietaryController.text.trim(),
        );

    final success = await ref
        .read(healthOnboardingProvider.notifier)
        .saveProfile();

    if (mounted) {
      if (success) {
        // Success dialog and navigate to Home page
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
                SizedBox(width: 8),
                Text('บันทึกข้อมูลสำเร็จ'),
              ],
            ),
            content: const Text(
              'ตั้งค่าข้อมูลสุขภาพของคุณเรียบร้อยแล้ว แอปพลิเคชันพร้อมแนะนำอาหารที่เหมาะกับคุณ',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.go('/home');
                },
                child: const Text(
                  'เข้าสู่หน้าแรก',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      } else {
        ErrorDialog.show(
          context,
          title: 'บันทึกข้อมูลล้มเหลว',
          message:
              'ไม่สามารถบันทึกข้อมูลสุขภาพได้ กรุณาตรวจสอบการเชื่อมต่ออินเทอร์เน็ต',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(healthProfileProvider);
    final allergensAsync = ref.watch(allergensProvider);
    final onboardingState = ref.watch(healthOnboardingProvider);

    // Initialize values from active health profile if available
    profileAsync.whenData((profile) {
      if (profile != null && !_isInitialized) {
        try {
          final notesStr = profile['notes'] as String? ?? '{}';
          final notesMap = jsonDecode(notesStr) as Map<String, dynamic>;

          _selectedGoal = _normalizeGoal(notesMap['health_goal']?.toString());
          _dietaryController.text =
              notesMap['dietary_preferences']?.toString() ?? '';

          if (notesMap.containsKey('allergens')) {
            _profileAllergenIds = List<int>.from(
              notesMap['allergens'] as List? ?? [],
            );
          }
        } catch (_) {}

        _isInitialized = true;
      }
    });

    final allergens = allergensAsync.value ?? [];
    if (_isInitialized &&
        !_didHydrateAllergenSelection &&
        allergensAsync.hasValue) {
      final selectedIds = _selectedAllergens
          .map((allergen) => allergen.id)
          .toSet();
      _selectedAllergens.addAll(
        allergens.where(
          (allergen) =>
              _profileAllergenIds.contains(allergen.id) &&
              !selectedIds.contains(allergen.id),
        ),
      );
      _didHydrateAllergenSelection = true;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'ข้อมูลสุขภาพ (ขั้นตอนที่ 2/2)',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppTheme.textDarkGray,
            size: 20,
          ),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ข้อมูลการแพ้อาหารและความต้องการ',
                style: TextStyle(
                  color: AppTheme.textDarkGray,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'โปรดระบุวัตถุดิบที่คุณแพ้และเป้าหมายสุขภาพ เพื่อระบบจะแจ้งเตือนและคัดกรองเมนูที่เป็นอันตรายออกโดยอัตโนมัติ',
                style: TextStyle(color: AppTheme.textMediumGray, fontSize: 14),
              ),
              const SizedBox(height: 24),
              const Text(
                'การแพ้อาหาร (เลือกวัตถุดิบที่คุณแพ้)',
                style: TextStyle(
                  color: AppTheme.textDarkGray,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              allergensAsync.when(
                data: (allergens) {
                  final available = <int, Allergen>{
                    for (final allergen in allergens) allergen.id: allergen,
                    for (final allergen in _customAllergens)
                      allergen.id: allergen,
                  }.values.toList();
                  return SearchableHealthChips<Allergen>(
                    items: available,
                    labelOf: (allergen) => allergen.name,
                    isSelected: (allergen) => _selectedAllergens.any(
                      (selected) => selected.id == allergen.id,
                    ),
                    onSelectionChanged: (allergen, selected) {
                      setState(() {
                        _selectedAllergens.removeWhere(
                          (current) => current.id == allergen.id,
                        );
                        if (selected) _selectedAllergens.add(allergen);
                      });
                    },
                    onClearAll: () {
                      setState(_selectedAllergens.clear);
                    },
                    onCreate: (name) async {
                      try {
                        final allergen = await ref
                            .read(healthOnboardingProvider.notifier)
                            .createAllergen(name);
                        if (!context.mounted) return null;
                        setState(() {
                          _customAllergens.removeWhere(
                            (current) => current.id == allergen.id,
                          );
                          _customAllergens.add(allergen);
                        });
                        return allergen;
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'เพิ่มรายการแพ้อาหารไม่สำเร็จ: $error',
                              ),
                            ),
                          );
                        }
                        return null;
                      }
                    },
                    searchHint:
                        'ค้นหาหรือเพิ่ม รายการแพ้อาหาร เช่น กุ้ง หรือนม',
                    addLabel: 'เพิ่มรายการแพ้อาหาร',
                    selectedColor: Colors.red,
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
                error: (err, stack) => Text(
                  'เกิดข้อผิดพลาดในการโหลดสารก่อภูมิแพ้: $err',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'รายการที่เพิ่มเองจะใช้ชื่อรายการตรวจเทียบกับชื่อวัตถุดิบในสูตรอาหาร',
                style: TextStyle(color: AppTheme.textMediumGray, fontSize: 12),
              ),
              const SizedBox(height: 28),
              const Text(
                'เป้าหมายการบริโภค / สุขภาพ',
                style: TextStyle(
                  color: AppTheme.textDarkGray,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedGoal,
                    isExpanded: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppTheme.textMediumGray,
                    ),
                    items: _goals
                        .map(
                          (val) => DropdownMenuItem<String>(
                            value: val,
                            child: Text(val),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedGoal = val;
                        });
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 28),
              AuthTextField(
                label: 'ข้อจำกัดด้านอาหารอื่น ๆ (ถ้ามี)',
                hint: 'เช่น ไม่ใส่กระเทียม, เจ, ทานคีโต',
                prefixIcon: Icons.description_outlined,
                controller: _dietaryController,
              ),
              const SizedBox(height: 40),
              AuthButton(
                label: 'บันทึกข้อมูลสุขภาพ',
                onPressed: _handleSave,
                isLoading: onboardingState.isLoading,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

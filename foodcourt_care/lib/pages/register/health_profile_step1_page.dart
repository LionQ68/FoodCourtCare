import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/widgets/auth_button.dart';
import '../../features/auth/presentation/widgets/auth_text_field.dart';
import '../../features/auth/presentation/widgets/error_dialog.dart';
import '../../features/health/domain/models/disease.dart';
import '../../features/health/presentation/providers/health_provider.dart';
import '../../features/health/presentation/widgets/searchable_health_chips.dart';
import '../../theme/app_theme.dart';

class HealthProfileStep1Page extends ConsumerStatefulWidget {
  const HealthProfileStep1Page({super.key});

  @override
  ConsumerState<HealthProfileStep1Page> createState() =>
      _HealthProfileStep1PageState();
}

class _HealthProfileStep1PageState
    extends ConsumerState<HealthProfileStep1Page> {
  final _formKey = GlobalKey<FormState>();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _birthdayController = TextEditingController();

  DateTime? _selectedDate;
  int? _calculatedAge;
  String _selectedGender = 'prefer_not_to_say';
  String _selectedActivityLevel = 'moderately_active';
  double _selectedBudget = 150.0;
  final List<Disease> _selectedDiseases = [];
  final List<Disease> _customDiseases = [];
  bool _isInitialized = false;
  bool _didHydrateDiseaseSelection = false;
  List<int> _profileDiseaseIds = [];
  String _ckdStage = 'unknown';
  String _ckdAlbuminuriaStage = 'unknown';
  String _dialysisStatus = 'none';

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _birthdayController.dispose();
    super.dispose();
  }

  void _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    setState(() {
      _calculatedAge = age;
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              onSurface: AppTheme.textDarkGray,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _birthdayController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
      _calculateAge(picked);
    }
  }

  void _handleContinue() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ErrorDialog.show(
        context,
        title: 'กรอกข้อมูลไม่ครบ',
        message: 'กรุณาเลือกวันเกิดของคุณ',
      );
      return;
    }

    final height = double.tryParse(_heightController.text) ?? 170.0;
    final weight = double.tryParse(_weightController.text) ?? 60.0;

    ref
        .read(healthOnboardingProvider.notifier)
        .updateStep1(
          height: height,
          weight: weight,
          birthday: _selectedDate!,
          gender: _selectedGender,
          activityLevel: _selectedActivityLevel,
          diseases: _selectedDiseases,
          ckdStage: _ckdStage,
          ckdAlbuminuriaStage: _ckdAlbuminuriaStage,
          dialysisStatus: _dialysisStatus,
          budget: _selectedBudget,
        );

    context.push('/health-profile-2');
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(healthProfileProvider);
    final diseasesAsync = ref.watch(diseasesProvider);

    // Initialize values from active health profile if available
    profileAsync.whenData((profile) {
      if (profile != null && !_isInitialized) {
        _heightController.text = profile['height']?.toString() ?? '';
        _weightController.text = profile['weight']?.toString() ?? '';
        _selectedGender = profile['gender']?.toString() ?? 'prefer_not_to_say';
        _selectedActivityLevel =
            profile['activity_level']?.toString() ?? 'moderately_active';

        try {
          final diseaseProfiles = profile['disease_profiles'] as List? ?? [];
          _profileDiseaseIds = diseaseProfiles
              .whereType<Map>()
              .map((raw) => int.tryParse(raw['disease_id']?.toString() ?? ''))
              .whereType<int>()
              .toList();
          for (final raw in diseaseProfiles.whereType<Map>()) {
            if (raw['slug']?.toString() == 'kidney') {
              _ckdStage = raw['stage_code']?.toString() ?? 'unknown';
              _ckdAlbuminuriaStage =
                  raw['secondary_stage_code']?.toString() ?? 'unknown';
              _dialysisStatus = raw['dialysis_status']?.toString() ?? 'none';
            }
          }
          final notesStr = profile['notes'] as String? ?? '{}';
          final notesMap = jsonDecode(notesStr) as Map<String, dynamic>;

          if (notesMap.containsKey('birthday')) {
            final birthday = DateTime.tryParse(
              notesMap['birthday']?.toString() ?? '',
            );
            if (birthday != null) {
              _selectedDate = birthday;
              _birthdayController.text =
                  "${birthday.day.toString().padLeft(2, '0')}/${birthday.month.toString().padLeft(2, '0')}/${birthday.year}";

              final now = DateTime.now();
              int age = now.year - birthday.year;
              if (now.month < birthday.month ||
                  (now.month == birthday.month && now.day < birthday.day)) {
                age--;
              }
              _calculatedAge = age;
            }
          }
          if (notesMap.containsKey('budget')) {
            _selectedBudget =
                double.tryParse(notesMap['budget']?.toString() ?? '150.0') ??
                150.0;
          }
          if (notesMap.containsKey('diseases')) {
            final legacyIds = List<int>.from(
              notesMap['diseases'] as List? ?? [],
            );
            if (_profileDiseaseIds.isEmpty) _profileDiseaseIds = legacyIds;
          }
        } catch (_) {}

        _isInitialized = true;
      }
    });

    final diseases = diseasesAsync.value ?? [];
    if (_isInitialized &&
        !_didHydrateDiseaseSelection &&
        diseasesAsync.hasValue) {
      final selectedIds = _selectedDiseases
          .map((disease) => disease.id)
          .toSet();
      _selectedDiseases.addAll(
        diseases.where(
          (disease) =>
              _profileDiseaseIds.contains(disease.id) &&
              !selectedIds.contains(disease.id),
        ),
      );
      _didHydrateDiseaseSelection = true;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'ข้อมูลสุขภาพ (ขั้นตอนที่ 1/2)',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ตั้งค่าข้อมูลสุขภาพของคุณ',
                  style: TextStyle(
                    color: AppTheme.textDarkGray,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'ข้อมูลนี้จะใช้เพื่อคำนวณดัชนีมวลกาย (BMI) และจำกัดการแนะนำอาหารที่มีโซเดียม/น้ำตาลสูงตามภาวะโรคของคุณ',
                  style: TextStyle(
                    color: AppTheme.textMediumGray,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: AuthTextField(
                        label: 'ส่วนสูง (ซม.)',
                        hint: 'เช่น 175',
                        prefixIcon: Icons.height_rounded,
                        controller: _heightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'กรุณากรอกส่วนสูง';
                          }
                          final parsed = double.tryParse(value);
                          if (parsed == null || parsed <= 0) {
                            return 'ส่วนสูงไม่ถูกต้อง';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: AuthTextField(
                        label: 'น้ำหนัก (กก.)',
                        hint: 'เช่น 65',
                        prefixIcon: Icons.monitor_weight_outlined,
                        controller: _weightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'กรุณากรอกน้ำหนัก';
                          }
                          final parsed = double.tryParse(value);
                          if (parsed == null || parsed <= 0) {
                            return 'น้ำหนักไม่ถูกต้อง';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: AuthTextField(
                        label: 'วันเกิด',
                        hint: 'เลือกวัน/เดือน/ปีเกิด',
                        prefixIcon: Icons.calendar_month_outlined,
                        controller: _birthdayController,
                        readOnly: true,
                        onTap: () => _selectDate(context),
                      ),
                    ),
                    if (_calculatedAge != null) ...[
                      const SizedBox(width: 16),
                      Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.3),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'อายุ $_calculatedAge ปี',
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final genderField = _buildDropdownField(
                      label: 'เพศ',
                      value: _selectedGender,
                      items: const {
                        'male': 'ชาย',
                        'female': 'หญิง',
                        'other': 'อื่น ๆ',
                        'prefer_not_to_say': 'ไม่ประสงค์ระบุ',
                      },
                      onChanged: (value) {
                        setState(() => _selectedGender = value);
                      },
                    );
                    final activityField = _buildDropdownField(
                      label: 'ระดับกิจกรรม',
                      value: _selectedActivityLevel,
                      items: const {
                        'sedentary': 'เคลื่อนไหวน้อย',
                        'lightly_active': 'กิจกรรมเบา 1–3 วัน/สัปดาห์',
                        'moderately_active': 'ปานกลาง 3–5 วัน/สัปดาห์',
                        'very_active': 'มาก 6–7 วัน/สัปดาห์',
                        'extra_active': 'หนักมาก/ใช้แรงงาน',
                      },
                      onChanged: (value) {
                        setState(() => _selectedActivityLevel = value);
                      },
                    );

                    if (constraints.maxWidth >= 680) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: genderField),
                          const SizedBox(width: 16),
                          Expanded(child: activityField),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        genderField,
                        const SizedBox(height: 20),
                        activityField,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Text(
                  'โรคประจำตัว (เลือกได้มากกว่า 1 ข้อ)',
                  style: TextStyle(
                    color: AppTheme.textDarkGray,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                diseasesAsync.when(
                  data: (diseases) {
                    final available = <int, Disease>{
                      for (final disease in diseases) disease.id: disease,
                      for (final disease in _customDiseases)
                        disease.id: disease,
                    }.values.toList();
                    return SearchableHealthChips<Disease>(
                      items: available,
                      labelOf: (disease) => disease.name,
                      isSelected: (disease) => _selectedDiseases.any(
                        (selected) => selected.id == disease.id,
                      ),
                      onSelectionChanged: (disease, selected) {
                        setState(() {
                          _selectedDiseases.removeWhere(
                            (current) => current.id == disease.id,
                          );
                          if (selected) _selectedDiseases.add(disease);
                        });
                      },
                      onClearAll: () {
                        setState(_selectedDiseases.clear);
                      },
                      onCreate: (name) async {
                        try {
                          final disease = await ref
                              .read(healthOnboardingProvider.notifier)
                              .createDisease(name);
                          if (!context.mounted) return null;
                          setState(() {
                            _customDiseases.removeWhere(
                              (current) => current.id == disease.id,
                            );
                            _customDiseases.add(disease);
                          });
                          return disease;
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'เพิ่มโรคประจำตัวไม่สำเร็จ: $error',
                                ),
                              ),
                            );
                          }
                          return null;
                        }
                      },
                      searchHint: 'ค้นหาหรือเพิ่ม โรคประจำตัว เช่น เบาหวาน',
                      addLabel: 'เพิ่มโรคประจำตัว',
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
                    'เกิดข้อผิดพลาดในการโหลดโรคประจำตัว: $err',
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 10),
                if (_selectedDiseases.any(
                  (disease) => disease.slug == 'kidney',
                )) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'รายละเอียดโรคไต (KDIGO 2024)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        _buildDropdownField(
                          label: 'ระยะการทำงานของไต',
                          value: _ckdStage,
                          items: const {
                            'unknown': 'ยังไม่ทราบระยะ',
                            'G1': 'G1',
                            'G2': 'G2',
                            'G3a': 'G3a',
                            'G3b': 'G3b',
                            'G4': 'G4',
                            'G5': 'G5 (ยังไม่ฟอกไต)',
                            'G5D': 'G5D (ฟอกไต)',
                          },
                          onChanged: (value) => setState(() {
                            _ckdStage = value;
                            if (value == 'G5D' && _dialysisStatus == 'none') {
                              _dialysisStatus = 'unknown';
                            }
                          }),
                        ),
                        const SizedBox(height: 12),
                        _buildDropdownField(
                          label: 'ระดับอัลบูมินในปัสสาวะ',
                          value: _ckdAlbuminuriaStage,
                          items: const {
                            'unknown': 'ยังไม่ทราบ',
                            'A1': 'A1',
                            'A2': 'A2',
                            'A3': 'A3',
                          },
                          onChanged: (value) =>
                              setState(() => _ckdAlbuminuriaStage = value),
                        ),
                        const SizedBox(height: 12),
                        _buildDropdownField(
                          label: 'สถานะการฟอกไต',
                          value: _dialysisStatus,
                          items: const {
                            'none': 'ยังไม่ฟอกไต',
                            'hemodialysis': 'ฟอกเลือดด้วยเครื่อง',
                            'peritoneal_dialysis': 'ล้างไตทางช่องท้อง',
                            'unknown': 'ยังไม่ทราบ',
                          },
                          onChanged: (value) =>
                              setState(() => _dialysisStatus = value),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'โพแทสเซียมและฟอสฟอรัสต้องอาศัยผลตรวจและคำแนะนำจากทีมรักษา ระบบจะไม่จำกัดอัตโนมัติจากระยะเพียงอย่างเดียว',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const Text(
                  'โรคที่เพิ่มเองจะถูกบันทึกไว้ แต่ระบบจะไม่เดาเกณฑ์ความปลอดภัยจนกว่าจะมีข้อมูลรองรับ',
                  style: TextStyle(
                    color: AppTheme.textMediumGray,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 40),
                AuthButton(label: 'ดำเนินการต่อ', onPressed: _handleContinue),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required Map<String, String> items,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textDarkGray,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.containsKey(value) ? value : items.keys.first,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppTheme.textMediumGray,
              ),
              items: items.entries
                  .map(
                    (entry) => DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                  )
                  .toList(),
              onChanged: (nextValue) {
                if (nextValue != null) onChanged(nextValue);
              },
            ),
          ),
        ),
      ],
    );
  }
}

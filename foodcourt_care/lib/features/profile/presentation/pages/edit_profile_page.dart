import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import '../../../../theme/app_theme.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../health/presentation/providers/health_provider.dart';
import '../../../health/infrastructure/repositories/health_repository_impl.dart';
import '../providers/profile_provider.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _birthdayController;
  late TextEditingController _passwordController;
  late TextEditingController _confirmPasswordController;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _selectedAvatar = '';
  DateTime? _selectedBirthday;
  PlatformFile? _pickedFile;
  Uint8List? _pickedBytes;
  bool _isSaving = false;

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.size > 5 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ขนาดรูปภาพต้องไม่เกิน 5 MB'),
                backgroundColor: Colors.redAccent,
              ),
            );
          }
          return;
        }

        setState(() {
          _pickedFile = file;
          _pickedBytes = file.bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการเลือกไฟล์: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider);
    final currentAvatar = ref.read(userAvatarProvider);
    final currentPhone = ref.read(userPhoneProvider);

    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: currentPhone);
    _birthdayController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _selectedAvatar = currentAvatar ?? '';

    // Load birthday from healthProfileProvider if available
    final healthData = ref.read(healthProfileProvider).value;
    if (healthData != null) {
      try {
        final notesStr = healthData['notes'] as String? ?? '{}';
        final Map<String, dynamic> notes = jsonDecode(notesStr);
        final birthdayStr = notes['birthday'] as String?;
        if (birthdayStr != null && birthdayStr.isNotEmpty) {
          _selectedBirthday = DateTime.tryParse(birthdayStr);
          if (_selectedBirthday != null) {
            _birthdayController.text =
                "${_selectedBirthday!.day.toString().padLeft(2, '0')}/${_selectedBirthday!.month.toString().padLeft(2, '0')}/${_selectedBirthday!.year}";
          }
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _birthdayController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthday(BuildContext context) async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 100);
    final lastDate = now;

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthday ?? DateTime(now.year - 25),
      firstDate: firstDate,
      lastDate: lastDate,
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
        _selectedBirthday = picked;
        _birthdayController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
    }
  }

  void _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    MultipartFile? avatarFile;
    if (_pickedBytes != null && _pickedFile != null) {
      avatarFile = MultipartFile.fromBytes(
        _pickedBytes!,
        filename: _pickedFile!.name,
      );
    }

    final success = await ref
        .read(profileProvider.notifier)
        .updateProfile(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          // Do not write the normalized display URL back to the database.
          // A new avatar is sent only through avatarFile.
          avatar: null,
          avatarFile: avatarFile,
          password: _passwordController.text.isNotEmpty
              ? _passwordController.text
              : null,
        );

    if (success) {
      // Save birthday to health profile if set
      if (_selectedBirthday != null) {
        try {
          final healthRepo = ref.read(healthRepositoryProvider);
          final healthData = ref.read(healthProfileProvider).value ?? {};

          final double weight =
              double.tryParse(healthData['weight']?.toString() ?? '60.0') ??
              60.0;
          final double height =
              double.tryParse(healthData['height']?.toString() ?? '170.0') ??
              170.0;

          final now = DateTime.now();
          int age = now.year - _selectedBirthday!.year;
          if (now.month < _selectedBirthday!.month ||
              (now.month == _selectedBirthday!.month &&
                  now.day < _selectedBirthday!.day)) {
            age--;
          }

          final birthdayStr =
              "${_selectedBirthday!.year}-${_selectedBirthday!.month.toString().padLeft(2, '0')}-${_selectedBirthday!.day.toString().padLeft(2, '0')}";
          final String notesStr = healthData['notes'] as String? ?? '{}';
          Map<String, dynamic> notesMap = {};
          try {
            notesMap = jsonDecode(notesStr);
          } catch (_) {}

          notesMap['birthday'] = birthdayStr;
          final updatedNotes = jsonEncode(notesMap);

          await healthRepo.saveHealthProfile(
            age: age,
            weight: weight,
            height: height,
            notes: updatedNotes,
          );

          // Save locally to Hive box to bypass backend profile_photo/notes serialization bugs
          final user = ref.read(authProvider);
          if (user != null) {
            final box = Hive.box('user_health_profile_box');
            await box.put('notes_${user.id}', updatedNotes);
          }

          ref.invalidate(healthProfileProvider);
        } catch (_) {}
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('บันทึกข้อมูลส่วนตัวเรียบร้อยแล้ว'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
        context.pop();
      }
    } else if (mounted) {
      final err =
          ref.read(profileProvider).errorMessage ??
          'เกิดข้อผิดพลาดในการบันทึกข้อมูล';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: Colors.redAccent),
      );
    }

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
    }
  }

  Widget _buildStoredAvatar() {
    final resolved = ImagePathResolver.resolve(
      _selectedAvatar,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );

    if (resolved == null) {
      return const Icon(Icons.person, size: 50, color: AppTheme.textLightGray);
    }

    if (ImagePathResolver.isRemote(resolved)) {
      return Image.network(
        resolved,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.person, size: 50, color: AppTheme.textLightGray),
      );
    }

    return Image.asset(
      resolved,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.person, size: 50, color: AppTheme.textLightGray),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final state = ref.watch(profileProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('เข้าสู่ระบบเพื่อแก้ไขโปรไฟล์')),
      );
    }

    final isLoading = state.isLoading || _isSaving;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'แก้ไขข้อมูลส่วนตัว',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main Avatar Preview and Custom File Upload Button
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFF3F4F6),
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: _pickedBytes != null
                                ? Image.memory(_pickedBytes!, fit: BoxFit.cover)
                                : _buildStoredAvatar(),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: AppTheme.primaryColor,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('เลือกรูปภาพจากเครื่อง'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              const SizedBox(height: 24),

              // 2. Email Address (ReadOnly)
              _buildLabel('อีเมล (แก้ไขไม่ได้)'),
              const SizedBox(height: 6),
              TextFormField(
                initialValue: user.email,
                readOnly: true,
                style: const TextStyle(
                  color: AppTheme.textMediumGray,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  fillColor: const Color(0xFFF1F5F9),
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Name Input Field
              _buildLabel('ชื่อ-นามสกุล'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDarkGray,
                ),
                decoration: _buildInputDecoration('กรอกชื่อนามสกุลของคุณ'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'กรุณากรอกชื่อ-นามสกุล';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 4. Phone Input Field
              _buildLabel('เบอร์โทรศัพท์'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDarkGray,
                ),
                decoration: _buildInputDecoration('กรอกเบอร์โทรศัพท์'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'กรุณากรอกเบอร์โทรศัพท์';
                  }
                  if (val.trim().length < 10) {
                    return 'เบอร์โทรศัพท์ต้องมีอย่างน้อย 10 หลัก';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 5. Birthday Picker Input Field
              _buildLabel('วันเกิด'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _birthdayController,
                readOnly: true,
                onTap: () => _selectBirthday(context),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDarkGray,
                ),
                decoration: _buildInputDecoration(
                  'เลือกวันเกิดของคุณ',
                  suffix: const Icon(
                    Icons.calendar_today_outlined,
                    color: AppTheme.textLightGray,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 6. Password Input Field (Optional)
              _buildLabel('รหัสผ่านใหม่ (ระบุเมื่อต้องการเปลี่ยนเท่านั้น)'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDarkGray,
                ),
                decoration: _buildInputDecoration(
                  'รหัสผ่านขั้นต่ำ 6 หลัก',
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppTheme.textLightGray,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (val) {
                  if (val != null && val.isNotEmpty && val.length < 6) {
                    return 'รหัสผ่านต้องมีความยาวอย่างน้อย 6 ตัวอักษร';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 7. Confirm Password Input Field
              _buildLabel('ยืนยันรหัสผ่านใหม่'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDarkGray,
                ),
                decoration: _buildInputDecoration(
                  'กรอกรหัสผ่านใหม่อีกครั้ง',
                  suffix: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppTheme.textLightGray,
                      size: 20,
                    ),
                    onPressed: () => setState(
                      () => _obscureConfirmPassword = !_obscureConfirmPassword,
                    ),
                  ),
                ),
                validator: (val) {
                  if (_passwordController.text.isNotEmpty &&
                      val != _passwordController.text) {
                    return 'รหัสผ่านยืนยันไม่ตรงกับรหัสผ่านที่ตั้งไว้';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 36),

              // 8. Save Changes Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'บันทึกข้อมูลส่วนตัว',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDarkGray,
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppTheme.textLightGray, fontSize: 12),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      fillColor: Colors.white,
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
    );
  }
}

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import '../../../theme/app_theme.dart';
import '../../../core/api/api_client.dart';
import '../../../features/menu/domain/models/category.dart';

class VendorRegisterPage extends ConsumerStatefulWidget {
  const VendorRegisterPage({super.key});

  @override
  ConsumerState<VendorRegisterPage> createState() => _VendorRegisterPageState();
}

class _VendorRegisterPageState extends ConsumerState<VendorRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;
  bool _isLoading = false;

  // Step 1: Account Information
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Step 2: Shop Information
  final _shopNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _buildingController = TextEditingController();
  final _boothNumberController = TextEditingController();
  final _openingTimeController = TextEditingController(text: '08:00');
  final _closingTimeController = TextEditingController(text: '18:00');
  String? _selectedCategoryId;

  // Step 3: Shop Images
  PlatformFile? _logoFile;
  Uint8List? _logoBytes;
  PlatformFile? _coverFile;
  Uint8List? _coverBytes;

  List<FoodCategory> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.dio.get('/categories');
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('data')) {
        final list = data['data'] as List;
        final loadedCategories = list
            .map((e) => FoodCategory.fromJson(e as Map<String, dynamic>))
            .toList();

        setState(() {
          _categories = loadedCategories;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ไม่สามารถโหลดหมวดหมู่อาหารได้: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _shopNameController.dispose();
    _descriptionController.dispose();
    _buildingController.dispose();
    _boothNumberController.dispose();
    _openingTimeController.dispose();
    _closingTimeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isLogo) async {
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
          if (isLogo) {
            _logoFile = file;
            _logoBytes = file.bytes;
          } else {
            _coverFile = file;
            _coverBytes = file.bytes;
          }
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

  void _removeImage(bool isLogo) {
    setState(() {
      if (isLogo) {
        _logoFile = null;
        _logoBytes = null;
      } else {
        _coverFile = null;
        _coverBytes = null;
      }
    });
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;
    if (_logoFile == null || _logoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณาเลือกโลโก้ร้านค้า'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    if (_coverFile == null || _coverBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณาเลือกภาพปกหน้าของร้าน'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final apiClient = ref.read(apiClientProvider);

      final formData = FormData.fromMap({
        'name': _ownerNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'password': _passwordController.text,
        'shop_name': _shopNameController.text.trim(),
        'category_id': _selectedCategoryId,
        'description': _descriptionController.text.trim(),
        'building': _buildingController.text.trim(),
        'booth_number': _boothNumberController.text.trim(),
        'opening_time': _openingTimeController.text.trim(),
        'closing_time': _closingTimeController.text.trim(),
        'logo': MultipartFile.fromBytes(_logoBytes!, filename: _logoFile!.name),
        'cover': MultipartFile.fromBytes(
          _coverBytes!,
          filename: _coverFile!.name,
        ),
      });

      final response = await apiClient.dio.post(
        '/vendor/register',
        data: formData,
      );

      if (mounted) {
        if (response.statusCode == 201 || response.data['success'] == true) {
          context.go('/vendor/register/success');
        } else {
          throw Exception(
            response.data['message'] ?? 'การสมัครสมาชิกร้านค้าล้มเหลว',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString().replaceAll('Exception: ', '');
        if (e is DioException) {
          errorMsg = ref.read(apiClientProvider).handleDioError(e);
        }
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'สมัครร้านค้าล้มเหลว',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(errorMsg),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'ตกลง',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _nextStep() {
    if (_currentStep == 0) {
      // Validate Step 1
      if (!_formKey.currentState!.validate()) return;
      setState(() => _currentStep = 1);
    } else if (_currentStep == 1) {
      // Validate Step 2
      if (!_formKey.currentState!.validate()) return;
      setState(() => _currentStep = 2);
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categories;

    if (_selectedCategoryId == null && categories.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedCategoryId == null) {
          setState(() {
            _selectedCategoryId = categories.first.id;
          });
        }
      });
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text(
          'สมัครเป็นร้านอาหารพันธมิตร',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppTheme.textDarkGray,
            size: 20,
          ),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              )
            : Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Step Progress Indicator
                    _buildStepProgressIndicator(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24.0),
                        physics: const BouncingScrollPhysics(),
                        child: _buildStepContent(categories),
                      ),
                    ),
                    _buildStepNavigationButtons(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildStepProgressIndicator() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
      child: Row(
        children: [
          _buildStepNode(0, 'บัญชีผู้ใช้'),
          _buildStepLine(0),
          _buildStepNode(1, 'ข้อมูลร้าน'),
          _buildStepLine(1),
          _buildStepNode(2, 'รูปภาพร้าน'),
        ],
      ),
    );
  }

  Widget _buildStepNode(int index, String label) {
    final isActive = _currentStep == index;
    final isDone = _currentStep > index;

    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: isDone
                ? Colors.green
                : isActive
                ? AppTheme.primaryColor
                : const Color(0xFFE5E7EB),
            child: isDone
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: isActive ? Colors.white : AppTheme.textMediumGray,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive
                  ? AppTheme.primaryColor
                  : isDone
                  ? Colors.green
                  : AppTheme.textLightGray,
              fontWeight: isActive || isDone
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepLine(int index) {
    final isDone = _currentStep > index;
    return Container(
      width: 32,
      height: 2,
      color: isDone ? Colors.green : const Color(0xFFE5E7EB),
    );
  }

  Widget _buildStepContent(List<dynamic> categories) {
    switch (_currentStep) {
      case 0:
        return _buildAccountSection();
      case 1:
        return _buildShopSection(categories);
      case 2:
        return _buildImagesSection();
      default:
        return Container();
    }
  }

  Widget _buildAccountSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('ข้อมูลผู้ลงทะเบียน (เจ้าของร้าน)'),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'ชื่อ-นามสกุล เจ้าของร้าน',
          hint: 'เช่น นายสมชาย ดีงาม',
          controller: _ownerNameController,
          validator: (value) => value == null || value.isEmpty
              ? 'กรุณากรอกชื่อผู้ลงทะเบียน'
              : null,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'อีเมลผู้ใช้งาน (ใช้เพื่อเข้าสู่ระบบ)',
          hint: 'เช่น owner@myrestaurant.com',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            if (value == null || value.isEmpty) return 'กรุณากรอกอีเมล';
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
              return 'รูปแบบอีเมลไม่ถูกต้อง';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'เบอร์โทรศัพท์ติดต่อ',
          hint: 'เช่น 0812345678',
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          validator: (value) =>
              value == null || value.isEmpty ? 'กรุณากรอกเบอร์โทรศัพท์' : null,
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          label: 'รหัสผ่านเข้าใช้งาน (อย่างน้อย 8 ตัวอักษร)',
          hint: 'รหัสผ่านใหม่',
          controller: _passwordController,
          obscure: _obscurePassword,
          onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
          validator: (value) => value == null || value.length < 8
              ? 'รหัสผ่านต้องมีความยาวไม่น้อยกว่า 8 ตัวอักษร'
              : null,
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          label: 'ยืนยันรหัสผ่านอีกครั้ง',
          hint: 'ระบุรหัสผ่านให้ตรงกัน',
          controller: _confirmPasswordController,
          obscure: _obscureConfirmPassword,
          onToggle: () => setState(
            () => _obscureConfirmPassword = !_obscureConfirmPassword,
          ),
          validator: (value) {
            if (value != _passwordController.text) {
              return 'รหัสผ่านยืนยันไม่ตรงกับรหัสผ่านด้านบน';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildShopSection(List<dynamic> categories) {
    final hasSelected = categories.any((cat) => cat.id == _selectedCategoryId);
    final dropdownValue = hasSelected ? _selectedCategoryId : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('ข้อมูลสถานที่ประกอบการและประเภทร้านอาหาร'),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'ชื่อร้านอาหาร',
          hint: 'เช่น กะเพราแท้สูตรโบราณ',
          controller: _shopNameController,
          validator: (value) => value == null || value.isEmpty
              ? 'กรุณากรอกชื่อร้านค้าอาหาร'
              : null,
        ),
        const SizedBox(height: 16),
        _buildDropdownField(
          label: 'หมวดหมู่อาหารหลัก',
          value: dropdownValue,
          items: categories.map((cat) {
            return DropdownMenuItem<String>(
              value: cat.id,
              child: Text(cat.name, style: const TextStyle(fontSize: 13)),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedCategoryId = val),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'คำแนะนำ/คำอธิบายร้านค้าสั้นๆ (ถ้ามี)',
          hint:
              'เช่น ร้านกะเพรารสจัดจ้าน คัดเลือกวัตถุดิบเพื่อสุขภาพแคลอรี่ต่ำ...',
          controller: _descriptionController,
          maxLines: 3,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                label: 'อาคาร / โซนอาหาร',
                hint: 'เช่น อาคาร A',
                controller: _buildingController,
                validator: (value) =>
                    value == null || value.isEmpty ? 'ระบุสถานที่ตั้ง' : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildTextField(
                label: 'หมายเลขบูธ / ล็อกขาย',
                hint: 'เช่น ล็อก B05',
                controller: _boothNumberController,
                validator: (value) =>
                    value == null || value.isEmpty ? 'ระบุหมายเลขบูธ' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                label: 'เวลาเปิดร้าน',
                hint: '08:00',
                controller: _openingTimeController,
                keyboardType: TextInputType.datetime,
                validator: (value) =>
                    value == null || value.isEmpty ? 'ระบุเวลาเปิด' : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildTextField(
                label: 'เวลาปิดร้าน',
                hint: '18:00',
                controller: _closingTimeController,
                keyboardType: TextInputType.datetime,
                validator: (value) =>
                    value == null || value.isEmpty ? 'ระบุเวลาปิด' : null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildImagesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          'รูปภาพเอกลักษณ์ประกอบร้านค้า (ขนาดรูปละไม่เกิน 5 MB)',
        ),
        const SizedBox(height: 24),
        _buildInputLabel('1. โลโก้ร้านค้า (Shop Logo)'),
        const SizedBox(height: 8),
        _buildImagePickerBox(isLogo: true, file: _logoFile, bytes: _logoBytes),
        const SizedBox(height: 24),
        _buildInputLabel('2. ภาพหน้าปก/บรรยากาศร้านค้า (Cover Image)'),
        const SizedBox(height: 8),
        _buildImagePickerBox(
          isLogo: false,
          file: _coverFile,
          bytes: _coverBytes,
        ),
      ],
    );
  }

  Widget _buildImagePickerBox({
    required bool isLogo,
    PlatformFile? file,
    Uint8List? bytes,
  }) {
    final double height = isLogo ? 120 : 160;

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: bytes != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(bytes, fit: BoxFit.cover),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: CircleAvatar(
                      backgroundColor: Colors.black.withValues(alpha: 0.5),
                      child: IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => _removeImage(isLogo),
                      ),
                    ),
                  ),
                ],
              )
            : InkWell(
                onTap: () => _pickImage(isLogo),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 36,
                      color: AppTheme.textLightGray,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'คลิกเพื่อเลือกไฟล์รูปภาพจากคอมพิวเตอร์ของคุณ',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'รองรับ JPG, PNG, WEBP ขนาดไม่เกิน 5 MB',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textLightGray,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDarkGray,
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDarkGray,
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 13),
          decoration: _buildInputDecoration(hint),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          style: const TextStyle(fontSize: 13),
          decoration: _buildInputDecoration(hint).copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppTheme.textMediumGray,
                size: 20,
              ),
              onPressed: onToggle,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputLabel(label),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          decoration: _buildInputDecoration('เลือกหมวดหมู่อาหาร'),
        ),
      ],
    );
  }

  InputDecoration _buildInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppTheme.textLightGray, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16.0,
        vertical: 14.0,
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Widget _buildStepNavigationButtons() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _previousStep,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  side: const BorderSide(color: AppTheme.primaryColor),
                ),
                child: const Text(
                  'ย้อนกลับ',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _currentStep == 2 ? _submitRegistration : _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _currentStep == 2 ? 'ลงทะเบียนส่งคำขอ' : 'ถัดไป',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

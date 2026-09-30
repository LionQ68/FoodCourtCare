import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/vendor/presentation/providers/vendor_profile_provider.dart';
import '../../features/vendor/domain/models/vendor_profile.dart';
import '../../theme/app_theme.dart';
import '../../core/api/api_client.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/image_path_resolver.dart';
import '../../features/menu/domain/models/category.dart';

class VendorSettingsPage extends ConsumerStatefulWidget {
  const VendorSettingsPage({super.key});

  @override
  ConsumerState<VendorSettingsPage> createState() => _VendorSettingsPageState();
}

class _VendorSettingsPageState extends ConsumerState<VendorSettingsPage> {
  bool _isOpen = true;
  String _openHour = '09:00';
  String _closeHour = '20:00';

  late TextEditingController _shopNameController;
  late TextEditingController _descController;
  late TextEditingController _phoneController;
  late TextEditingController _buildingController;
  late TextEditingController _boothNumberController;
  final _paymentAccountNameController = TextEditingController();
  final _paymentAccountNumberController = TextEditingController();
  String? _paymentBankCode;

  int? _initializedVendorId;

  // Category selection state
  List<FoodCategory> _categories = [];
  int? _selectedCategoryId;

  // Image files picking state
  PlatformFile? _logoFile;
  Uint8List? _logoBytes;
  String? _logoUrl;

  PlatformFile? _coverFile;
  Uint8List? _coverBytes;
  String? _coverImageUrl;

  PlatformFile? _paymentQrFile;
  Uint8List? _paymentQrBytes;
  String? _paymentQrUrl;

  @override
  void initState() {
    super.initState();
    _shopNameController = TextEditingController();
    _descController = TextEditingController();
    _phoneController = TextEditingController();
    _buildingController = TextEditingController();
    _boothNumberController = TextEditingController();
    _loadCategories();
    // Fetch fresh vendor profile data on entering settings
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(vendorProfileProvider.notifier).fetchProfile();
    });
  }

  @override
  void dispose() {
    _paymentAccountNameController.dispose();
    _paymentAccountNumberController.dispose();
    _shopNameController.dispose();
    _descController.dispose();
    _phoneController.dispose();
    _buildingController.dispose();
    _boothNumberController.dispose();
    super.dispose();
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

  Future<void> _pickImage(bool isLogo) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        withData: true,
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
            _logoUrl = null;
            if (file.bytes != null) {
              ref.read(vendorProfileProvider.notifier).selectedLogo =
                  VendorProfileUpload(bytes: file.bytes!, filename: file.name);
            }
          } else {
            _coverFile = file;
            _coverBytes = file.bytes;
            _coverImageUrl = null;
            if (file.bytes != null) {
              ref.read(vendorProfileProvider.notifier).selectedCover =
                  VendorProfileUpload(bytes: file.bytes!, filename: file.name);
            }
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

  Future<void> _pickPaymentQr() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.size > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ขนาดรูป QR Code ต้องไม่เกิน 5 MB'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }

      if (file.bytes == null) return;
      setState(() {
        _paymentQrFile = file;
        _paymentQrBytes = file.bytes;
        _paymentQrUrl = null;
      });
      ref.read(vendorProfileProvider.notifier).selectedPaymentQr =
          VendorProfileUpload(bytes: file.bytes!, filename: file.name);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ไม่สามารถเลือกรูป QR Code ได้: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _resetPaymentQr() async {
    if (_paymentQrFile != null) {
      setState(() {
        _paymentQrFile = null;
        _paymentQrBytes = null;
        _paymentQrUrl = 'public/payment-qr/default_vendor_payment_qr.jpg';
      });
      ref.read(vendorProfileProvider.notifier).selectedPaymentQr = null;
      return;
    }

    final success = await ref
        .read(vendorProfileProvider.notifier)
        .resetPaymentQr();
    if (success && mounted) {
      setState(() {
        _paymentQrUrl = 'public/payment-qr/default_vendor_payment_qr.jpg';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กลับมาใช้ QR Code เริ่มต้นแล้ว'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _removeImage(bool isLogo) async {
    if (isLogo && _logoFile != null) {
      setState(() {
        _logoFile = null;
        _logoBytes = null;
        _logoUrl = null;
      });
      ref.read(vendorProfileProvider.notifier).selectedLogo = null;
      return;
    }
    if (!isLogo && _coverFile != null) {
      setState(() {
        _coverFile = null;
        _coverBytes = null;
        _coverImageUrl = null;
      });
      ref.read(vendorProfileProvider.notifier).selectedCover = null;
      return;
    }

    final bool confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(isLogo ? 'ลบโลโก้ร้านค้า' : 'ลบภาพหน้าปก'),
            content: Text(
              isLogo
                  ? 'คุณต้องการลบโลโก้ร้านค้านี้ใช่หรือไม่?'
                  : 'คุณต้องการลบภาพหน้าปกนี้ใช่หรือไม่?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('ยกเลิก'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'ลบออก',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    final notifier = ref.read(vendorProfileProvider.notifier);
    final success = isLogo
        ? await notifier.deleteLogo()
        : await notifier.deleteCover();

    if (success && mounted) {
      setState(() {
        if (isLogo) {
          _logoUrl = '';
        } else {
          _coverImageUrl = '';
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ลบรูปภาพเรียบร้อยแล้ว'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ไม่สามารถลบรูปภาพได้'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _saveSettings() async {
    if (_shopNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณากรอกชื่อร้านค้า'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final notifier = ref.read(vendorProfileProvider.notifier);
    if (_logoBytes != null && _logoFile != null) {
      notifier.selectedLogo = VendorProfileUpload(
        bytes: _logoBytes!,
        filename: _logoFile!.name,
      );
    }
    if (_coverBytes != null && _coverFile != null) {
      notifier.selectedCover = VendorProfileUpload(
        bytes: _coverBytes!,
        filename: _coverFile!.name,
      );
    }
    if (_paymentQrBytes != null && _paymentQrFile != null) {
      notifier.selectedPaymentQr = VendorProfileUpload(
        bytes: _paymentQrBytes!,
        filename: _paymentQrFile!.name,
      );
    }

    final success = await notifier.saveProfile(
      shopName: _shopNameController.text.trim(),
      description: _descController.text.trim(),
      phone: _phoneController.text.trim(),
      building: _buildingController.text.trim(),
      boothNumber: _boothNumberController.text.trim(),
      paymentAccountName: _paymentAccountNameController.text.trim(),
      paymentAccountNumber: _paymentAccountNumberController.text.replaceAll(
        RegExp(r'[ -]'),
        '',
      ),
      paymentBankCode: _paymentBankCode ?? '',
      opensAt: _openHour,
      closesAt: _closeHour,
    );

    if (success && mounted) {
      final updatedProfile = ref.read(vendorProfileProvider).value;
      setState(() {
        _logoFile = null;
        _logoBytes = null;
        _coverFile = null;
        _coverBytes = null;
        _paymentQrFile = null;
        _paymentQrBytes = null;
        if (updatedProfile != null) {
          _logoUrl = updatedProfile.logo;
          _coverImageUrl = updatedProfile.coverImage;
          _paymentQrUrl = updatedProfile.paymentQr;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('บันทึกการตั้งค่าร้านค้าสำเร็จ'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (mounted) {
      final errorState = ref.read(vendorProfileProvider);
      final errorMsg =
          errorState.error?.toString() ?? 'เกิดข้อผิดพลาดในการบันทึกข้อมูล';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(vendorProfileProvider);
    final user = ref.watch(authProvider);
    final profile = profileState.value;

    if (profile != null) {
      if (_initializedVendorId != profile.id) {
        _shopNameController.text = profile.shopName;
        _descController.text = profile.description;
        _phoneController.text = profile.phone;
        _buildingController.text = profile.building;
        _boothNumberController.text = profile.boothNumber;
        _openHour = profile.opensAt;
        _closeHour = profile.closesAt;
        _logoUrl = profile.logo;
        _coverImageUrl = profile.coverImage;
        _paymentQrUrl = profile.paymentQr;
        _paymentAccountNameController.text = profile.paymentAccountName;
        _paymentAccountNumberController.text = profile.paymentAccountNumber;
        _paymentBankCode = profile.paymentBankCode.isEmpty
            ? null
            : profile.paymentBankCode;
        _selectedCategoryId = profile.categoryId;
        _initializedVendorId = profile.id;
      } else {
        if (_logoFile == null && _logoUrl != '') {
          _logoUrl = profile.logo;
        }
        if (_coverFile == null && _coverImageUrl != '') {
          _coverImageUrl = profile.coverImage;
        }
        if (_paymentQrFile == null && _paymentQrUrl != '') {
          _paymentQrUrl = profile.paymentQr;
        }
        if (_selectedCategoryId == null || _selectedCategoryId == 0) {
          _selectedCategoryId = profile.categoryId;
        }
      }
    }

    if (profileState.isLoading && _initializedVendorId == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'ตั้งค่าร้านค้า (Vendor Settings)',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 900;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Column (Store status, Hours, Profile details)
                Expanded(
                  flex: isWide ? 6 : 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Store Availability Card
                      _buildSectionTitle('สถานะร้านค้าในฟู้ดคอร์ท'),
                      const SizedBox(height: 12),
                      _buildAvailabilityCard(profile),
                      const SizedBox(height: 24),

                      // 2. Contact and Description details card
                      _buildSectionTitle('ข้อมูลทั่วไปและเวลาทำการ'),
                      const SizedBox(height: 12),
                      _buildStoreDetailsCard(user, profile),

                      if (!isWide) ...[
                        const SizedBox(height: 24),
                        _buildRightColumn(),
                      ],
                    ],
                  ),
                ),
                if (isWide) const SizedBox(width: 24),
                // Right Column (Banner, Cover profile images)
                if (isWide) Expanded(flex: 4, child: _buildRightColumn()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDarkGray,
      ),
    );
  }

  Widget _buildAvailabilityCard(VendorProfile? profile) {
    final status = profile?.status.toLowerCase() ?? 'pending';
    final isApproved = status == 'approved';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'เปิดรับออเดอร์ในปัจจุบัน',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: AppTheme.textDarkGray,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _isOpen && isApproved
                      ? Colors.green.withValues(alpha: 0.08)
                      : Colors.redAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isOpen && isApproved
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.redAccent.withValues(alpha: 0.15),
                  ),
                ),
                child: Text(
                  !isApproved
                      ? 'รอการอนุมัติแอดมิน'
                      : _isOpen
                      ? 'ร้านค้าพร้อมจำหน่ายอาหาร'
                      : 'ปิดร้านค้าชั่วคราว',
                  style: TextStyle(
                    color: _isOpen && isApproved
                        ? Colors.green
                        : Colors.redAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          Switch(
            value: _isOpen && isApproved,
            activeTrackColor: const Color(0xFF22C55E),
            activeThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFEF4444),
            inactiveThumbColor: Colors.white,
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            onChanged: !isApproved
                ? null
                : (val) {
                    setState(() {
                      _isOpen = val;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _isOpen
                              ? 'เปิดร้านค้าเรียบร้อยแล้ว'
                              : 'ปิดการรับออเดอร์แล้ว',
                        ),
                        backgroundColor: _isOpen
                            ? const Color(0xFF22C55E)
                            : const Color(0xFFEF4444),
                      ),
                    );
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildStoreDetailsCard(dynamic user, VendorProfile? profile) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. ชื่อร้านค้า
          const Text(
            'ชื่อร้านค้า',
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textMediumGray,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _shopNameController,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2. หมวดหมู่ร้าน (Editable Dropdown)
          const Text(
            'หมวดหมู่ร้านอาหาร',
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textMediumGray,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            initialValue:
                _categories.any(
                  (cat) => int.tryParse(cat.id) == _selectedCategoryId,
                )
                ? _selectedCategoryId
                : null,
            dropdownColor: Colors.white,
            style: const TextStyle(fontSize: 12.5, color: Colors.black),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
            ),
            items: _categories.map((cat) {
              final parsedId = int.tryParse(cat.id);
              return DropdownMenuItem<int>(
                value: parsedId,
                child: Text(cat.name),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedCategoryId = val;
                });
                ref.read(vendorProfileProvider.notifier).selectedCategoryId =
                    val;
              }
            },
          ),
          const SizedBox(height: 16),

          // 3. อีเมล (Read Only)
          const Text(
            'อีเมลติดต่อร้านค้า (แก้ไขไม่ได้)',
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textMediumGray,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: TextEditingController(
              text: profile?.ownerEmail ?? user?.email ?? '',
            ),
            enabled: false,
            style: const TextStyle(fontSize: 12.5, color: Colors.grey),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              fillColor: const Color(0xFFF9FAFB),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 4. อาคาร & 5. หมายเลขบูธ
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'อาคาร / โซนอาหาร',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMediumGray,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _buildingController,
                      style: const TextStyle(fontSize: 12.5),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'หมายเลขบูธ',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMediumGray,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _boothNumberController,
                      style: const TextStyle(fontSize: 12.5),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 6. เวลาเปิด & 7. เวลาปิด
          _buildProfileRow(
            'เวลาเปิดทำการ',
            _openHour,
            isEditable: true,
            onTap: () => _selectTime(true),
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),
          _buildProfileRow(
            'เวลาปิดทำการ',
            _closeHour,
            isEditable: true,
            onTap: () => _selectTime(false),
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),

          // 8. เบอร์โทร
          const Text(
            'เบอร์โทรศัพท์ติดต่อ',
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textMediumGray,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _phoneController,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 9. รายละเอียดร้าน
          const Text(
            'รายละเอียดคำอธิบายร้านค้า',
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textMediumGray,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _descController,
            style: const TextStyle(fontSize: 12.5),
            maxLines: 2,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Save settings button
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: _saveSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'บันทึกการตั้งค่าร้านค้า',
                style: TextStyle(
                  fontSize: 13,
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

  Widget _buildRightColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('โลโก้ร้านอาหาร (Shop Logo)'),
        const SizedBox(height: 12),
        _buildImagePickerBox(
          isLogo: true,
          file: _logoFile,
          bytes: _logoBytes,
          networkUrl: _logoUrl,
        ),
        const SizedBox(height: 24),
        _buildSectionTitle('ภาพหน้าปกและบรรยากาศร้านอาหาร'),
        const SizedBox(height: 12),
        _buildImagePickerBox(
          isLogo: false,
          file: _coverFile,
          bytes: _coverBytes,
          networkUrl: _coverImageUrl,
        ),
        const SizedBox(height: 24),
        _buildSectionTitle('QR Code รับชำระเงิน'),
        const SizedBox(height: 6),
        const Text(
          'ลูกค้าจะใช้ QR Code นี้เพื่อโอนเงินเข้าร้านของคุณ',
          style: TextStyle(fontSize: 10.5, color: AppTheme.textMediumGray),
        ),
        const SizedBox(height: 12),
        _buildPaymentQrPickerBox(),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'บัญชีรับเงินของร้าน',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _paymentAccountNameController,
                decoration: const InputDecoration(
                  labelText: 'ชื่อเจ้าของบัญชี (ตรงกับสลิป)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _paymentBankCode,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'ธนาคารผู้รับ',
                  border: OutlineInputBorder(),
                ),
                items:
                    const {
                          '004': 'กสิกรไทย',
                          '014': 'ไทยพาณิชย์',
                          '002': 'กรุงเทพ',
                          '006': 'กรุงไทย',
                          '025': 'กรุงศรีอยุธยา',
                          '011': 'ทหารไทยธนชาต',
                          '030': 'ออมสิน',
                          '034': 'ธ.ก.ส.',
                          '069': 'เกียรตินาคินภัทร',
                          '022': 'ซีไอเอ็มบี',
                          '024': 'ยูโอบี',
                        }.entries
                        .map(
                          (bank) => DropdownMenuItem(
                            value: bank.key,
                            child: Text(bank.value),
                          ),
                        )
                        .toList(),
                onChanged: (value) => setState(() => _paymentBankCode = value),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _paymentAccountNumberController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'เลขบัญชีเต็ม (ไม่ใส่ xxx)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'ข้อมูลต้องตรงกับ QR ของร้าน บันทึกด้วยปุ่มบันทึกการตั้งค่าร้านค้า\nโหมดชั่วคราว: ตรวจข้อมูลจากรูปสลิป ยังไม่ได้ยืนยันเงินเข้ากับธนาคาร',
                style: TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentQrPickerBox() {
    Widget image;
    if (_paymentQrBytes != null) {
      image = Image.memory(_paymentQrBytes!, fit: BoxFit.contain);
    } else if (_paymentQrUrl != null && _paymentQrUrl!.isNotEmpty) {
      final resolved = ImagePathResolver.resolve(
        _paymentQrUrl,
        apiBaseUrl: AppConfig.apiBaseUrl,
      );
      image = ImagePathResolver.isAsset(resolved)
          ? Image.asset(
              resolved!,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _defaultPaymentQrImage(),
            )
          : Image.network(
              resolved ?? _defaultPaymentQrUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.qr_code_2_rounded,
                  size: 96,
                  color: AppTheme.textLightGray,
                ),
              ),
            );
    } else {
      image = _defaultPaymentQrImage();
    }

    return Container(
      width: double.infinity,
      height: 300,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          InkWell(onTap: _pickPaymentQr, child: image),
          Positioned(
            right: 8,
            top: 8,
            child: Row(
              children: [
                _qrActionButton(Icons.edit_rounded, _pickPaymentQr),
                const SizedBox(width: 6),
                _qrActionButton(Icons.restart_alt_rounded, _resetPaymentQr),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _defaultPaymentQrUrl => ImagePathResolver.resolve(
    'public/payment-qr/default_vendor_payment_qr.jpg',
    apiBaseUrl: AppConfig.apiBaseUrl,
  )!;

  Widget _defaultPaymentQrImage() {
    return Image.network(
      _defaultPaymentQrUrl,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Center(
        child: Icon(
          Icons.qr_code_2_rounded,
          size: 96,
          color: AppTheme.textLightGray,
        ),
      ),
    );
  }

  Widget _qrActionButton(IconData icon, VoidCallback onPressed) {
    return Material(
      color: Colors.black.withValues(alpha: 0.58),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: icon == Icons.edit_rounded
            ? 'เปลี่ยน QR Code'
            : 'ใช้ QR Code เริ่มต้น',
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 19),
      ),
    );
  }

  Widget _buildImagePickerBox({
    required bool isLogo,
    PlatformFile? file,
    Uint8List? bytes,
    String? networkUrl,
  }) {
    final double height = isLogo ? 120 : 160;
    final resolvedNetworkUrl = ImagePathResolver.resolve(
      networkUrl,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: bytes != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  InkWell(
                    onTap: () => _pickImage(isLogo),
                    child: Image.memory(bytes, fit: BoxFit.cover),
                  ),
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
            : (resolvedNetworkUrl != null && resolvedNetworkUrl.isNotEmpty)
            ? Stack(
                fit: StackFit.expand,
                children: [
                  InkWell(
                    onTap: () => _pickImage(isLogo),
                    child: ImagePathResolver.isAsset(resolvedNetworkUrl)
                        ? Image.asset(
                            resolvedNetworkUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => const Center(
                              child: Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        : Image.network(
                            resolvedNetworkUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => const Center(
                              child: Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                  ),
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
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 36,
                      color: AppTheme.textLightGray,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isLogo ? 'เลือกโลโก้ร้านค้า' : 'เลือกภาพหน้าปกร้านค้า',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMediumGray,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'JPG, PNG, WEBP ขนาดไม่เกิน 5 MB',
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

  Widget _buildProfileRow(
    String label,
    String val, {
    bool isEditable = false,
    VoidCallback? onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppTheme.textMediumGray,
          ),
        ),
        InkWell(
          onTap: isEditable ? onTap : null,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
            child: Row(
              children: [
                Text(
                  val,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textDarkGray,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isEditable) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.edit_rounded,
                    size: 13,
                    color: AppTheme.primaryColor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _selectTime(bool isOpenTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isOpenTime
          ? const TimeOfDay(hour: 9, minute: 0)
          : const TimeOfDay(hour: 20, minute: 0),
    );
    if (picked != null) {
      final timeStr =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isOpenTime) {
          _openHour = timeStr;
        } else {
          _closeHour = timeStr;
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตเวลาทำการเป็น $timeStr น. เรียบร้อยแล้ว'),
            backgroundColor: AppTheme.primaryColor,
          ),
        );
      }
    }
  }
}

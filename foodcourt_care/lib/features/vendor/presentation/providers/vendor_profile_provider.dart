import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/vendor_profile.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'vendor_admin_provider.dart';

class VendorProfileUpload {
  final Uint8List bytes;
  final String filename;

  const VendorProfileUpload({required this.bytes, required this.filename});

  MultipartFile toMultipartFile() =>
      MultipartFile.fromBytes(bytes, filename: filename);
}

class VendorProfileNotifier extends AsyncNotifier<VendorProfile> {
  Object? selectedLogo;
  Object? selectedCover;
  Object? selectedPaymentQr;
  int? selectedCategoryId;

  @override
  Future<VendorProfile> build() async {
    // Watch authProvider to trigger automatic rebuild when user changes (e.g. login/logout)
    ref.watch(authProvider);
    final repo = ref.watch(vendorAdminRepositoryProvider);
    final profile = await repo.getProfile();
    selectedCategoryId = profile.categoryId;
    return profile;
  }

  Future<void> fetchProfile() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(vendorAdminRepositoryProvider);
      final profile = await repo.getProfile();
      selectedCategoryId = profile.categoryId;
      return profile;
    });
  }

  Future<bool> saveProfile({
    required String shopName,
    String? description,
    String? phone,
    String? building,
    String? boothNumber,
    String? paymentAccountName,
    String? paymentAccountNumber,
    String? paymentBankCode,
    required String opensAt,
    required String closesAt,
  }) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    final currentProfile = state.value;
    if (currentProfile == null) return false;

    final data = <String, dynamic>{
      'shop_name': shopName,
      'description': description ?? '',
      'phone': phone ?? '',
      'building': building ?? '',
      'booth_number': boothNumber ?? '',
      'opens_at': opensAt,
      'closes_at': closesAt,
      'payment_account_name': ?paymentAccountName,
      'payment_account_number': ?paymentAccountNumber,
      'payment_bank_code': ?paymentBankCode,
    };

    if (selectedCategoryId != null &&
        selectedCategoryId != currentProfile.categoryId) {
      data['category_id'] = selectedCategoryId;
    }

    if (selectedLogo != null) {
      data['logo'] = _requestValue(selectedLogo!);
    }

    if (selectedCover != null) {
      data['cover_image'] = _requestValue(selectedCover!);
    }

    if (selectedPaymentQr != null) {
      data['payment_qr'] = _requestValue(selectedPaymentQr!);
    }

    state = const AsyncValue.loading();
    try {
      final updated = await repo.updateProfile(data);
      state = AsyncValue.data(updated);

      // Reset selected states on success
      selectedLogo = null;
      selectedCover = null;
      selectedPaymentQr = null;
      selectedCategoryId = updated.categoryId;

      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }

  Object _requestValue(Object selected) {
    return selected is VendorProfileUpload
        ? selected.toMultipartFile()
        : selected;
  }

  Future<bool> deleteLogo() async {
    selectedLogo = '';
    final profile = state.value;
    if (profile != null) {
      return await saveProfile(
        shopName: profile.shopName,
        description: profile.description,
        phone: profile.phone,
        building: profile.building,
        boothNumber: profile.boothNumber,
        opensAt: profile.opensAt,
        closesAt: profile.closesAt,
      );
    }
    return false;
  }

  Future<bool> deleteCover() async {
    selectedCover = '';
    final profile = state.value;
    if (profile != null) {
      return await saveProfile(
        shopName: profile.shopName,
        description: profile.description,
        phone: profile.phone,
        building: profile.building,
        boothNumber: profile.boothNumber,
        opensAt: profile.opensAt,
        closesAt: profile.closesAt,
      );
    }
    return false;
  }

  Future<bool> resetPaymentQr() async {
    selectedPaymentQr = '';
    final profile = state.value;
    if (profile == null) return false;

    return saveProfile(
      shopName: profile.shopName,
      description: profile.description,
      phone: profile.phone,
      building: profile.building,
      boothNumber: profile.boothNumber,
      opensAt: profile.opensAt,
      closesAt: profile.closesAt,
    );
  }
}

final vendorProfileProvider =
    AsyncNotifierProvider<VendorProfileNotifier, VendorProfile>(() {
      return VendorProfileNotifier();
    });

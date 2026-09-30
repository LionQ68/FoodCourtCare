import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/vendor/domain/models/vendor_profile.dart';
import 'package:foodcourt_care/features/vendor/presentation/providers/vendor_profile_provider.dart';

void main() {
  test('vendor profile prefers public image URLs returned by the API', () {
    final profile = VendorProfile.fromJson({
      'id': 2,
      'shop_name': 'ร้านทดสอบ',
      'logo': 'vendors/logo.png',
      'logo_url': 'http://127.0.0.1:8000/storage/vendors/logo.png',
      'cover_image': 'vendors/cover.png',
      'cover_image_url': 'http://127.0.0.1:8000/storage/vendors/cover.png',
      'payment_qr': 'vendors/payment-qr/code.png',
      'payment_qr_url':
          'http://127.0.0.1:8000/storage/vendors/payment-qr/code.png',
    });

    expect(profile.logo, 'http://127.0.0.1:8000/storage/vendors/logo.png');
    expect(
      profile.coverImage,
      'http://127.0.0.1:8000/storage/vendors/cover.png',
    );
    expect(
      profile.paymentQr,
      'http://127.0.0.1:8000/storage/vendors/payment-qr/code.png',
    );
  });

  test('selected image can create a fresh multipart file for every save', () {
    final upload = VendorProfileUpload(
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'logo.png',
    );

    final first = upload.toMultipartFile();
    final second = upload.toMultipartFile();

    expect(first, isNot(same(second)));
    expect(first.filename, 'logo.png');
    expect(second.filename, 'logo.png');
  });
}

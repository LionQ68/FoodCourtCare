class ImagePathResolver {
  const ImagePathResolver._();

  static String? resolve(String? path, {required String apiBaseUrl}) {
    if (path == null) return null;

    var normalized = path.trim().replaceAll('\\', '/');
    if (normalized.isEmpty) return null;

    final backendOrigin = _backendOrigin(apiBaseUrl);
    if (isRemote(normalized)) {
      final uri = Uri.tryParse(normalized);
      final backendUri = Uri.tryParse(backendOrigin);
      if (uri != null &&
          backendUri != null &&
          uri.origin == backendUri.origin &&
          uri.path.startsWith('/storage/')) {
        final mediaPath = uri.path.substring('/storage/'.length);
        return '$backendOrigin/api/media/$mediaPath';
      }

      return normalized;
    }

    normalized = normalized.replaceFirst(RegExp(r'^/+'), '');

    if (normalized.startsWith('storage/')) {
      return '$backendOrigin/api/media/${normalized.substring(8).replaceFirst(RegExp(r'^/+'), '')}';
    }

    if (normalized.startsWith('public/')) {
      if (normalized == 'public/payment-qr/default_vendor_payment_qr.jpg') {
        return '$backendOrigin/api/payment-qr/default';
      }

      return '$backendOrigin/${normalized.substring(7).replaceFirst(RegExp(r'^/+'), '')}';
    }

    if (normalized.startsWith('menus/') ||
        normalized.startsWith('ingredients/') ||
        normalized.startsWith('avatars/') ||
        normalized.startsWith('vendors/') ||
        normalized.startsWith('media/')) {
      return '$backendOrigin/api/media/$normalized';
    }

    final segments = normalized
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .toList();

    if (segments.isNotEmpty && segments.first.toLowerCase() == 'assets') {
      var prefixLength = 0;
      var hasImagesSegment = false;
      for (final segment in segments) {
        final lower = segment.toLowerCase();
        if (lower != 'assets' && lower != 'images') break;
        hasImagesSegment = hasImagesSegment || lower == 'images';
        prefixLength++;
      }

      if (hasImagesSegment && prefixLength < segments.length) {
        return 'assets/images/${segments.skip(prefixLength).join('/')}';
      }
      return segments.join('/');
    }

    if (segments.length > 1 && segments.first.toLowerCase() == 'images') {
      return 'assets/images/${segments.skip(1).join('/')}';
    }

    if (segments.length == 1) {
      return 'assets/images/${segments.first}';
    }

    return normalized;
  }

  static bool isRemote(String? path) {
    final normalized = path?.trim().toLowerCase() ?? '';
    return normalized.startsWith('http://') ||
        normalized.startsWith('https://');
  }

  static bool isAsset(String? path) {
    return path?.trim().toLowerCase().startsWith('assets/') ?? false;
  }

  static String _backendOrigin(String apiBaseUrl) {
    final uri = Uri.parse(apiBaseUrl.trim());
    var path = uri.path.replaceFirst(RegExp(r'/api/?$'), '');
    if (path == '/') path = '';
    return uri
        .replace(path: path, query: null, fragment: null)
        .toString()
        .replaceFirst(RegExp(r'/$'), '');
  }
}

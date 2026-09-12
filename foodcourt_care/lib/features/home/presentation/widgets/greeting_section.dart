import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cart/presentation/providers/cart_provider.dart';

class GreetingSection extends ConsumerWidget {
  final VoidCallback? onNotificationTap;

  const GreetingSection({super.key, this.onNotificationTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final userName = user?.name ?? 'ผู้ใช้งานฟู้ดคอร์ต';
    final avatarPath = user?.profilePhoto;

    final cartState = ref.watch(cartProvider);
    final cartItemsCount = cartState.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.2),
                    width: 2.5,
                  ),
                ),
                child: ClipOval(child: _buildAvatar(avatarPath)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'สวัสดีคุณ',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textMediumGray,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              Semantics(
                button: true,
                label: 'ปุ่มไปหน้าตะกร้าสินค้า มีสินค้า $cartItemsCount ชิ้น',
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.softShadow,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => context.push('/cart'),
                      borderRadius: BorderRadius.circular(24),
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.shopping_cart_outlined,
                              color: AppTheme.textDarkGray,
                              size: 24,
                            ),
                            if (cartItemsCount > 0)
                              Positioned(
                                top: -6,
                                right: -6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    '$cartItemsCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: 'ปุ่มเปิดการแจ้งเตือน',
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.softShadow,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onNotificationTap,
                      borderRadius: BorderRadius.circular(24),
                      child: const Padding(
                        padding: EdgeInsets.all(10.0),
                        child: Stack(
                          children: [
                            Icon(
                              Icons.notifications_none_outlined,
                              color: AppTheme.textDarkGray,
                              size: 24,
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: CircleAvatar(
                                radius: 4.5,
                                backgroundColor: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String? path) {
    const double size = 46.0;
    final resolved = ImagePathResolver.resolve(
      path,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    if (resolved != null) {
      if (ImagePathResolver.isRemote(resolved)) {
        return Semantics(
          label: 'รูปโปรไฟล์ผู้ใช้',
          image: true,
          child: Image.network(
            resolved,
            width: size,
            height: size,
            fit: BoxFit.cover,
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          ),
        );
      }
      return Semantics(
        label: 'รูปโปรไฟล์ผู้ใช้',
        image: true,
        child: Image.asset(
          resolved,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallback(),
        ),
      );
    }
    return _buildFallback();
  }

  Widget _buildFallback() {
    const double size = 46.0;
    return Semantics(
      label: 'รูปโปรไฟล์ผู้ใช้',
      image: true,
      child: Container(
        width: size,
        height: size,
        color: AppTheme.primaryColor,
        child: const Icon(Icons.person, color: Colors.white, size: 24),
      ),
    );
  }
}

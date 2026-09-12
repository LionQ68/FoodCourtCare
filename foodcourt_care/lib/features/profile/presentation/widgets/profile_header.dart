import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';

class ProfileHeader extends StatelessWidget {
  final dynamic user;
  final String? avatar;
  final String phone;
  final VoidCallback onEditPressed;

  const ProfileHeader({
    super.key,
    required this.user,
    required this.avatar,
    required this.phone,
    required this.onEditPressed,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAvatar = ImagePathResolver.resolve(
      avatar,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    final initial = user.name.toString().trim().isEmpty
        ? '?'
        : user.name.toString().trim().substring(0, 1).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: const Color(0xFFFFF7ED), width: 1.5),
      ),
      child: Row(
        children: [
          // Hero avatar animation with premium border
          Hero(
            tag: 'user_avatar',
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFF7ED),
                border: Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.2),
                  width: 3,
                ),
              ),
              child: ClipOval(
                child: resolvedAvatar != null
                    ? (ImagePathResolver.isRemote(resolvedAvatar)
                          ? Image.network(
                              resolvedAvatar,
                              fit: BoxFit.cover,
                              webHtmlElementStrategy:
                                  WebHtmlElementStrategy.prefer,
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                );
                              },
                            )
                          : Image.asset(
                              resolvedAvatar,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                );
                              },
                            ))
                    : Center(
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 18),

          // User info details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textLightGray,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone_iphone_rounded,
                        color: AppTheme.primaryColor,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        phone,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMediumGray,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Edit Profile action button
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFEDD5), width: 1),
            ),
            child: IconButton(
              onPressed: onEditPressed,
              icon: const Icon(
                Icons.edit_outlined,
                color: AppTheme.primaryColor,
                size: 20,
              ),
              tooltip: 'แก้ไขโปรไฟล์',
            ),
          ),
        ],
      ),
    );
  }
}

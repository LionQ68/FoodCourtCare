import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class GreetingSection extends StatelessWidget {
  final String userName;
  final String avatarPath;
  final VoidCallback? onNotificationTap;

  const GreetingSection({
    super.key,
    this.userName = 'สมศักดิ์ รักดี',
    this.avatarPath = 'assets/images/user_avatar.jpg',
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left Side: Profile & Greeting
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.primaryColor.withOpacity(0.2),
                    width: 2.5,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    avatarPath,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 46,
                        height: 46,
                        color: AppTheme.primaryColor,
                        child: const Icon(Icons.person, color: Colors.white, size: 24),
                      );
                    },
                  ),
                ),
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
          // Right Side: Notification Icon in Card with Shadow
          Container(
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
        ],
      ),
    );
  }
}

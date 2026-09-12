import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/setting_tile.dart';
import '../widgets/logout_dialog.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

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
          'ตั้งค่าการใช้งาน',
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          const SizedBox(height: 16),

          // 1. Account Section
          _buildSectionHeader('บัญชีและความปลอดภัย'),
          _buildSettingsCard(
            children: [
              SettingTile(
                leadingIcon: Icons.lock_reset_rounded,
                title: 'เปลี่ยนรหัสผ่าน',
                subtitle: 'เปลี่ยนรหัสผ่านใหม่เพื่อความปลอดภัยในการเข้าใช้งาน',
                onTap: () => context.push('/profile/edit'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. Appearance Section (Light, Dark, System)
          _buildSectionHeader('การแสดงผลและธีมแอป'),
          _buildSettingsCard(
            children: [
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.dark_mode_outlined, color: AppTheme.primaryColor, size: 20),
                ),
                title: const Text(
                  'ธีมการแสดงผล',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                ),
                subtitle: Text(
                  _getThemeModeLabel(settings.themeMode),
                  style: const TextStyle(fontSize: 11, color: AppTheme.textLightGray),
                ),
                trailing: PopupMenuButton<ThemeMode>(
                  icon: const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.textMediumGray),
                  onSelected: (mode) => notifier.setThemeMode(mode),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: ThemeMode.light, child: Text('โหมดสว่าง (Light Mode)', style: TextStyle(fontSize: 13))),
                    const PopupMenuItem(value: ThemeMode.dark, child: Text('โหมดมืด (Dark Mode)', style: TextStyle(fontSize: 13))),
                    const PopupMenuItem(value: ThemeMode.system, child: Text('ธีมตามระบบ (System Theme)', style: TextStyle(fontSize: 13))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Language Selector
          _buildSectionHeader('ภาษาของแอปพลิเคชัน'),
          _buildSettingsCard(
            children: [
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.translate_rounded, color: AppTheme.primaryColor, size: 20),
                ),
                title: const Text(
                  'ภาษาเริ่มต้น',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                ),
                subtitle: Text(
                  settings.language == 'th' ? 'ภาษาไทย (Thai)' : 'English (EN)',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textLightGray),
                ),
                trailing: PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.textMediumGray),
                  onSelected: (lang) => notifier.setLanguage(lang),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'th', child: Text('ภาษาไทย', style: TextStyle(fontSize: 13))),
                    const PopupMenuItem(value: 'en', child: Text('English', style: TextStyle(fontSize: 13))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 4. Notifications Section (Push & Email)
          _buildSectionHeader('ตั้งค่าการแจ้งเตือน'),
          _buildSettingsCard(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined, color: AppTheme.primaryColor),
                activeThumbColor: AppTheme.primaryColor,
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.3),
                title: const Text('การแจ้งเตือนบนหน้าจอ (Push Notifications)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('รับการอัปเดตสถานะคิวและการจัดทำอาหารทันที', style: TextStyle(fontSize: 11, color: AppTheme.textLightGray)),
                value: settings.pushNotifications,
                onChanged: (val) => notifier.setPushNotifications(val),
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6), indent: 56),
              SwitchListTile(
                secondary: const Icon(Icons.mail_outline_rounded, color: AppTheme.primaryColor),
                activeThumbColor: AppTheme.primaryColor,
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.3),
                title: const Text('การแจ้งเตือนทางอีเมล (Email Notifications)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('รับใบเสร็จและสรุปข้อมูลคำสั่งซื้อทางอีเมลของคุณ', style: TextStyle(fontSize: 11, color: AppTheme.textLightGray)),
                value: settings.emailNotifications,
                onChanged: (val) => notifier.setEmailNotifications(val),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 5. About Section
          _buildSectionHeader('เกี่ยวกับแอปพลิเคชัน'),
          _buildSettingsCard(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: AppTheme.textMediumGray),
                title: const Text('เวอร์ชันแอปพลิเคชัน', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                trailing: const Text('v2.5.0-stable', style: TextStyle(fontSize: 12, color: AppTheme.textLightGray, fontWeight: FontWeight.bold)),
                onTap: () {},
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              ListTile(
                leading: const Icon(Icons.assignment_outlined, color: AppTheme.textMediumGray),
                title: const Text('ข้อกำหนดและเงื่อนไขการใช้บริการ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textLightGray),
                onTap: () => _showStaticHtmlDialog(context, 'ข้อกำหนดการใช้บริการ', 'นี่คือหน้ารายละเอียดข้อกำหนดการใช้บริการแอปพลิเคชัน FoodCourtCare และการส่งมอบอาหารตามระเบียบรักษาความปลอดภัย'),
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              ListTile(
                leading: const Icon(Icons.security_outlined, color: AppTheme.textMediumGray),
                title: const Text('นโยบายความเป็นส่วนตัว', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textLightGray),
                onTap: () => _showStaticHtmlDialog(context, 'นโยบายความเป็นส่วนตัว', 'นโยบายปกป้องคุ้มครองข้อมูลการสั่งซื้อ สถิติแคลอรี และประวัติข้อมูลสุขภาพของคุณภายใต้กฎหมาย พ.ร.บ. คุ้มครองข้อมูลส่วนบุคคล (PDPA)'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 6. Logout option inside settings page too
          _buildSettingsCard(
            children: [
              SettingTile(
                leadingIcon: Icons.logout_rounded,
                title: 'ออกจากระบบบัญชีผู้ใช้',
                titleColor: Colors.redAccent,
                leadingColor: Colors.redAccent,
                onTap: () => _showLogoutDialog(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: AppTheme.textMediumGray,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  String _getThemeModeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'โหมดสว่าง (Light Mode)';
      case ThemeMode.dark:
        return 'โหมดมืด (Dark Mode)';
      case ThemeMode.system:
        return 'ธีมตามระบบ (System Theme)';
    }
  }

  void _showStaticHtmlDialog(BuildContext context, String title, String body) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          content: Text(body, style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray)),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
              child: const Text('รับทราบ', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) {
        return LogoutDialog(
          onConfirm: () async {
            await ref.read(authProvider.notifier).logout();
            if (context.mounted) {
              context.go('/login');
            }
          },
        );
      },
    );
  }
}

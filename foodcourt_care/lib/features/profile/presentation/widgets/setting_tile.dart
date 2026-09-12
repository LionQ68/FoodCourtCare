import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class SettingTile extends StatelessWidget {
  final IconData leadingIcon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? leadingColor;
  final Color? titleColor;

  const SettingTile({
    super.key,
    required this.leadingIcon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.leadingColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (leadingColor ?? AppTheme.primaryColor).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(leadingIcon, color: leadingColor ?? AppTheme.primaryColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.bold,
          color: titleColor ?? AppTheme.textDarkGray,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: const TextStyle(fontSize: 11, color: AppTheme.textLightGray),
            )
          : null,
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: AppTheme.textLightGray),
      onTap: onTap,
    );
  }
}

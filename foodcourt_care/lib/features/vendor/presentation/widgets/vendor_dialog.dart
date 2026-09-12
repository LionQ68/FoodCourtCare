import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class VendorDialog extends StatelessWidget {
  final String title;
  final Widget content;
  final List<Widget>? actions;

  const VendorDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.textDarkGray,
        ),
      ),
      content: SingleChildScrollView(
        child: content,
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      actions: actions,
    );
  }
}

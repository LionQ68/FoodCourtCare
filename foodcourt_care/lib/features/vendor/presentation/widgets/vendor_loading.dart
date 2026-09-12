import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class VendorLoading extends StatelessWidget {
  final double height;
  final String? message;

  const VendorLoading({
    super.key,
    this.height = 200,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: AppTheme.primaryColor,
              strokeWidth: 3,
            ),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(
                message!,
                style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

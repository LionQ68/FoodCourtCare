import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/cache/cache_service.dart';
import 'core/router/app_router.dart';
import 'theme/app_theme.dart';
import 'features/notifications/presentation/foreground_notifications.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CacheService.init();
  runApp(const ProviderScope(child: FoodCourtCareApp()));
}

class FoodCourtCareApp extends StatelessWidget {
  const FoodCourtCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FoodCourtCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
      builder: (context, child) =>
          NotificationSession(child: child ?? const SizedBox.shrink()),
    );
  }
}

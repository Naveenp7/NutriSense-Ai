import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/core/navigation/app_router.dart';
import 'package:nutrisense_ai/services/notification_service.dart';
import 'package:nutrisense_ai/services/theme_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 1. MUST initialize Firebase before anything else
    await Firebase.initializeApp();
    await dotenv.load(fileName: ".env");
    debugPrint("NutriSense AI: Core Services Ready.");
  } catch (e) {
    debugPrint("NutriSense AI: Boot Error: $e");
  }

  runApp(
    const ProviderScope(
      child: NutriSenseApp(),
    ),
  );

  // 2. Initialize secondary services in background
  _initializeBackgroundServices();
}

Future<void> _initializeBackgroundServices() async {
  try {
    await NotificationService.init();
    await NotificationService.scheduleDailyLunchReminder();
    debugPrint("NutriSense AI: Background Services Ready.");
  } catch (e) {
    debugPrint("NutriSense AI: BG Init Error: $e");
  }
}

class NutriSenseApp extends ConsumerWidget {
  const NutriSenseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      title: 'NutriSense AI',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
    );
  }
}

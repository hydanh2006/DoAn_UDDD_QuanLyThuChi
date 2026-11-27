import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'package:doan_appqlthuchi/core/services/notification_service.dart';
import 'package:doan_appqlthuchi/core/services/theme_service.dart';
import 'package:doan_appqlthuchi/features/reminder/data/services/reminder_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/services/budget_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/services/wallet_service.dart';
import 'package:doan_appqlthuchi/features/auth/presentation/pages/login_page.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/pages/main_layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Khởi tạo hệ thống
  await NotificationService().init();
  await ReminderService().loadReminders();
  await BudgetService().loadBudgets();
  await WalletService().loadWallets();
  await ThemeService().loadTheme();

  final prefs = await SharedPreferences.getInstance();
  final bool isLoggedIn = prefs.getBool('is_logged_in') ?? false;

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({Key? key, this.isLoggedIn = false}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp(
          title: 'Quản Lý Chi Tiêu',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeService.lightTheme,
          darkTheme: ThemeService.darkTheme,
          home: isLoggedIn ? const MainLayout() : const LoginPage(),
        );
      },
    );
  }
}

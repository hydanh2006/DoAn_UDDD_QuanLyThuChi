import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_colors.dart';
import 'user_session_service.dart';

class ThemeService {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal() {
    loadTheme();
  }

  static const String _themeKey = 'app_is_dark_mode';
  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);
  final ValueNotifier<String?> backgroundImageNotifier =
      ValueNotifier<String?>(null);

  bool get isDarkMode => themeModeNotifier.value == ThemeMode.dark;
  bool get hasBackgroundImage {
    final path = backgroundImageNotifier.value;
    return path != null && path.isNotEmpty && File(path).existsSync();
  }

  Future<void> loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool(_themeKey) ?? false;
      themeModeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
      final bgKey = UserSessionService().userKey('app_bg_image');
      backgroundImageNotifier.value = prefs.getString(bgKey);
    } catch (_) {}
  }

  Future<void> setBackgroundImage(String? path) async {
    backgroundImageNotifier.value = path;
    try {
      final prefs = await SharedPreferences.getInstance();
      final bgKey = UserSessionService().userKey('app_bg_image');
      if (path == null || path.isEmpty) {
        await prefs.remove(bgKey);
      } else {
        await prefs.setString(bgKey, path);
      }
    } catch (_) {}
  }

  Future<void> toggleTheme(bool isDark) async {
    themeModeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, isDark);
    } catch (_) {}
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Inter',
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
      ),
      cardColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.darkBackground,
      fontFamily: 'Inter',
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
      ),
      cardColor: AppColors.darkCard,
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.darkCard,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkCard,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
    );
  }
}

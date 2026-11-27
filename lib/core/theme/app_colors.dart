import 'package:flutter/material.dart';
import '../services/theme_service.dart';

class AppColors {
  static const Color background = Color(0xFFF8F9FA); // Nền xám nhạt
  static const Color primary = Color(0xFF5E5CE6); // Tím chủ đạo
  static const Color income = Color(0xFF34C759); // Xanh thu nhập
  static const Color expense = Color(0xFFFF3B30); // Đỏ chi tiêu
  static const Color textPrimary = Color(0xFF1A1A2E); // Chữ đen đậm
  static const Color textSecondary = Color(0xFF8E8E93); // Chữ xám

  // Dark mode colors
  static const Color darkBackground = Color(0xFF121218);
  static const Color darkCard = Color(0xFF1E1E2C);
  static const Color darkTextPrimary = Color(0xFFF5F5F7);
  static const Color darkBorder = Color(0xFF2E2E42);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bg(BuildContext context) =>
      isDark(context) ? darkBackground : background;

  static Color scaffoldBg(BuildContext context) =>
      ThemeService().hasBackgroundImage ? Colors.transparent : bg(context);

  static Color card(BuildContext context) =>
      isDark(context) ? darkCard : Colors.white;

  static Color txtPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : textPrimary;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : Colors.grey.shade200;
}

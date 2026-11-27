import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doan_appqlthuchi/core/services/cloud_sync_service.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';

const List<IconData> kCategoryIcons = [
  Icons.restaurant,
  Icons.home,
  Icons.shopping_bag,
  Icons.directions_car,
  Icons.account_balance_wallet,
  Icons.favorite,
  Icons.school,
  Icons.receipt,
  Icons.local_cafe,
  Icons.movie,
  Icons.flight,
  Icons.medical_services,
  Icons.sports_esports,
  Icons.pets,
  Icons.savings,
  Icons.card_giftcard,
];

const List<Color> kCategoryColors = [
  Color(0xFFF97316), // Cam
  Color(0xFF3B82F6), // Xanh dương
  Color(0xFF10B981), // Xanh lá
  Color(0xFFEC4899), // Hồng
  Color(0xFF8B5CF6), // Tím
  Color(0xFF14B8A6), // Xanh ngọc
  Color(0xFFEAB308), // Vàng
  Color(0xFFEF4444), // Đỏ
];

class CategoryItem {
  String name;
  String type; // 'Thu nhập' hoặc 'Chi phí'
  IconData icon;
  Color color;

  CategoryItem({
    required this.name,
    required this.type,
    required this.icon,
    this.color = const Color(0xFF3B82F6),
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'type': type,
        'iconCode': icon.codePoint,
        'colorValue': color.toARGB32(),
      };

  factory CategoryItem.fromMap(Map<String, dynamic> map) {
    final code = map['iconCode'];
    final matchedIcon = kCategoryIcons.firstWhere(
      (ic) => ic.codePoint == code,
      orElse: () => Icons.category,
    );
    final defaultColor = (map['type'] == 'Thu nhập')
        ? const Color(0xFF10B981)
        : const Color(0xFF3B82F6);
    return CategoryItem(
      name: map['name'] ?? '',
      type: map['type'] ?? 'Chi phí',
      icon: matchedIcon,
      color: map['colorValue'] != null
          ? Color(map['colorValue'] as int)
          : defaultColor,
    );
  }
}

class CategoryService {
  static final CategoryService _instance = CategoryService._internal();
  factory CategoryService() => _instance;
  CategoryService._internal();

  final ValueNotifier<List<CategoryItem>> categoriesNotifier =
      ValueNotifier<List<CategoryItem>>([]);

  List<CategoryItem> get categories => categoriesNotifier.value;

  List<CategoryItem> get _defaultCategories => [
        CategoryItem(
          name: 'Ăn uống',
          type: 'Chi phí',
          icon: Icons.restaurant,
          color: const Color(0xFFF97316),
        ),
        CategoryItem(
          name: 'Mua sắm',
          type: 'Chi phí',
          icon: Icons.shopping_bag,
          color: const Color(0xFFEC4899),
        ),
        CategoryItem(
          name: 'Di chuyển',
          type: 'Chi phí',
          icon: Icons.directions_car,
          color: const Color(0xFF14B8A6),
        ),
        CategoryItem(
          name: 'Tiền nhà',
          type: 'Chi phí',
          icon: Icons.home,
          color: const Color(0xFF8B5CF6),
        ),
        CategoryItem(
          name: 'Lương',
          type: 'Thu nhập',
          icon: Icons.account_balance_wallet,
          color: const Color(0xFF10B981),
        ),
        CategoryItem(
          name: 'Thưởng',
          type: 'Thu nhập',
          icon: Icons.card_giftcard,
          color: const Color(0xFFEAB308),
        ),
      ];

  Future<List<CategoryItem>> loadCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final key = UserSessionService().userKey('app_categories');

    final cloudDoc = await CloudSyncService().loadUserDoc('categories');
    if (cloudDoc != null && cloudDoc['items'] is List) {
      try {
        final loaded = (cloudDoc['items'] as List)
            .map((e) => CategoryItem.fromMap(e as Map<String, dynamic>))
            .toList();
        categoriesNotifier.value = loaded;
        await prefs.setString(
            key, jsonEncode(loaded.map((e) => e.toMap()).toList()));
        return loaded;
      } catch (_) {}
    }

    final raw = prefs.getString(key);
    List<CategoryItem> loaded = _defaultCategories;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        loaded = decoded
            .map((e) => CategoryItem.fromMap(e as Map<String, dynamic>))
            .toList();
        await CloudSyncService().saveUserDoc(
            'categories', {'items': loaded.map((e) => e.toMap()).toList()});
      } catch (_) {}
    }
    categoriesNotifier.value = loaded;
    return loaded;
  }

  Future<void> saveCategories(List<CategoryItem> list) async {
    categoriesNotifier.value = List<CategoryItem>.from(list);
    final prefs = await SharedPreferences.getInstance();
    final key = UserSessionService().userKey('app_categories');
    final maps = list.map((e) => e.toMap()).toList();
    await prefs.setString(key, jsonEncode(maps));
    await CloudSyncService().saveUserDoc('categories', {'items': maps});
  }

  /// Ánh xạ tên danh mục cá nhân sang CategoryType để tương thích với Ngân sách & Thống kê
  CategoryType mapToCategoryType(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('ăn') ||
        lower.contains('uống') ||
        lower.contains('cà phê') ||
        lower.contains('food')) {
      return CategoryType.Food;
    }
    if (lower.contains('nhà') ||
        lower.contains('thuê') ||
        lower.contains('điện') ||
        lower.contains('nước') ||
        lower.contains('rent')) {
      return CategoryType.Rent;
    }
    if (lower.contains('mua') ||
        lower.contains('sắm') ||
        lower.contains('shop')) {
      return CategoryType.Shopping;
    }
    if (lower.contains('lương') ||
        lower.contains('thưởng') ||
        lower.contains('salary')) {
      return CategoryType.Salary;
    }
    if (lower.contains('giải trí') ||
        lower.contains('phim') ||
        lower.contains('game') ||
        lower.contains('du lịch')) {
      return CategoryType.Entertainment;
    }
    return CategoryType.Other;
  }
}

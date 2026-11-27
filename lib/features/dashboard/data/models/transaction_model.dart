import 'package:flutter/material.dart';
import 'package:doan_appqlthuchi/core/services/category_service.dart';

enum CategoryType { Food, Rent, Shopping, Salary, Entertainment, Other }

class TransactionModel {
  final String id;
  String title;
  double amount;
  bool isIncome; // true = Thu nhập, false = Chi phí
  CategoryType category;
  DateTime date;
  String? imagePath; // Đường dẫn ảnh đính kèm (hóa đơn, biên lai, ảnh minh họa)
  String? customCategoryName; // Tên danh mục cá nhân từ Hồ sơ
  int? customCategoryIconCode;
  int? customCategoryColorValue;
  String? walletId; // ID ví thanh toán liên kết
  String? walletName; // Tên ví thanh toán liên kết

  TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.date,
    this.imagePath,
    this.customCategoryName,
    this.customCategoryIconCode,
    this.customCategoryColorValue,
    this.walletId,
    this.walletName,
  });

  // Chuyển đổi thành Map để lưu lên Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'amount': amount,
      'isIncome': isIncome,
      'category': category.name,
      'date': date.millisecondsSinceEpoch,
      'imagePath': imagePath,
      'customCategoryName': customCategoryName,
      'customCategoryIconCode': customCategoryIconCode,
      'customCategoryColorValue': customCategoryColorValue,
      'walletId': walletId,
      'walletName': walletName,
    };
  }

  // Khởi tạo TransactionModel từ Document Firestore
  factory TransactionModel.fromMap(String id, Map<String, dynamic> map) {
    return TransactionModel(
      id: id,
      title: map['title'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      isIncome: map['isIncome'] ?? false,
      category: CategoryType.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => CategoryType.Other,
      ),
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] ?? 0),
      imagePath: map['imagePath'],
      customCategoryName: map['customCategoryName'],
      customCategoryIconCode: map['customCategoryIconCode'],
      customCategoryColorValue: map['customCategoryColorValue'],
      walletId: map['walletId'],
      walletName: map['walletName'],
    );
  }

  String get categoryDisplayName {
    if (customCategoryName != null && customCategoryName!.isNotEmpty) {
      return customCategoryName!;
    }
    switch (category) {
      case CategoryType.Food:
        return 'Ăn uống';
      case CategoryType.Rent:
        return 'Tiền thuê nhà';
      case CategoryType.Shopping:
        return 'Mua sắm';
      case CategoryType.Salary:
        return 'Lương';
      case CategoryType.Entertainment:
        return 'Giải trí';
      default:
        return 'Khác';
    }
  }

  // Hàm lấy Icon
  IconData get categoryIcon {
    if (customCategoryIconCode != null) {
      return kCategoryIcons.firstWhere(
        (ic) => ic.codePoint == customCategoryIconCode,
        orElse: () => Icons.category,
      );
    }
    switch (category) {
      case CategoryType.Food:
        return Icons.fastfood;
      case CategoryType.Rent:
        return Icons.home;
      case CategoryType.Shopping:
        return Icons.shopping_bag;
      case CategoryType.Salary:
        return Icons.attach_money;
      case CategoryType.Entertainment:
        return Icons.movie;
      default:
        return Icons.category;
    }
  }

  // Hàm lấy màu cho Icon
  Color get categoryColor {
    if (customCategoryColorValue != null) {
      return Color(customCategoryColorValue!);
    }
    switch (category) {
      case CategoryType.Food:
        return Colors.orange;
      case CategoryType.Rent:
        return Colors.blue;
      case CategoryType.Shopping:
        return Colors.purple;
      case CategoryType.Salary:
        return Colors.green;
      case CategoryType.Entertainment:
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }
}

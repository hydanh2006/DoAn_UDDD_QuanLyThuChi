import 'package:flutter/material.dart';

enum CategoryType { Food, Rent, Shopping, Salary, Entertainment, Other }

class TransactionModel {
  final String id;
  String title;
  double amount;
  bool isIncome; // true = Thu nhập, false = Chi phí
  CategoryType category;
  DateTime date;

  TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.date,
  });

  // Chuyển đổi thành Map để lưu lên Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'amount': amount,
      'isIncome': isIncome,
      'category': category.name,
      'date': date.millisecondsSinceEpoch,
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
    );
  }

  // Hàm lấy Icon
  IconData get categoryIcon {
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

import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';

class BudgetModel {
  final String id;
  final CategoryType category;
  final double limitAmount;
  final String period;
  final DateTime startDate;
  final DateTime endDate;
  final int warningPercent;

  BudgetModel({
    required this.id,
    required this.category,
    required this.limitAmount,
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.warningPercent,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category.name,
      'limitAmount': limitAmount,
      'period': period,
      'startDate': startDate.millisecondsSinceEpoch,
      'endDate': endDate.millisecondsSinceEpoch,
      'warningPercent': warningPercent,
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] ?? '',
      category: CategoryType.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => CategoryType.Other,
      ),
      limitAmount: (map['limitAmount'] as num?)?.toDouble() ?? 0.0,
      period: map['period'] ?? 'Hàng tháng',
      startDate: DateTime.fromMillisecondsSinceEpoch(map['startDate'] ?? 0),
      endDate: DateTime.fromMillisecondsSinceEpoch(map['endDate'] ?? 0),
      warningPercent: map['warningPercent'] ?? 80,
    );
  }
}

import 'package:flutter/material.dart';

class WalletModel {
  final String id;
  final String name;
  final double balance;
  final String type; // 'Tiền mặt', 'Ngân hàng', 'Ví điện tử'
  final int colorValue;

  WalletModel({
    required this.id,
    required this.name,
    required this.balance,
    required this.type,
    this.colorValue = 0xFF2196F3,
  });

  Color get color => Color(colorValue);

  IconData get icon {
    switch (type) {
      case 'Ngân hàng':
        return Icons.account_balance;
      case 'Ví điện tử':
        return Icons.account_balance_wallet;
      default:
        return Icons.payments;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'balance': balance,
      'type': type,
      'colorValue': colorValue,
    };
  }

  factory WalletModel.fromMap(Map<String, dynamic> map) {
    return WalletModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      type: map['type'] ?? 'Tiền mặt',
      colorValue: map['colorValue'] ?? 0xFF2196F3,
    );
  }

  WalletModel copyWith({
    String? id,
    String? name,
    double? balance,
    String? type,
    int? colorValue,
  }) {
    return WalletModel(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      type: type ?? this.type,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}

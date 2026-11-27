import 'package:flutter/material.dart';

class NotificationModel {
  final String id;
  final String title;
  final String content;
  final String time;
  final DateTime createdAt;
  final IconData icon;
  bool isRead;

  NotificationModel({
    String? id,
    required this.title,
    required this.content,
    required this.time,
    DateTime? createdAt,
    required this.icon,
    this.isRead = false,
  })  : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        createdAt = createdAt ?? DateTime.now();

  static IconData _getIconFromName(String? name) {
    switch (name) {
      case 'warning':
        return Icons.warning_amber_rounded;
      case 'alarm':
        return Icons.alarm;
      case 'check':
        return Icons.check_circle_outline;
      case 'pie_chart':
        return Icons.pie_chart_outline;
      case 'swap_horiz':
        return Icons.swap_horiz;
      default:
        return Icons.notifications_active;
    }
  }

  static String _getNameFromIcon(IconData icon) {
    if (icon == Icons.warning_amber_rounded || icon == Icons.warning_rounded) {
      return 'warning';
    }
    if (icon == Icons.alarm) return 'alarm';
    if (icon == Icons.check_circle_outline) return 'check';
    if (icon == Icons.pie_chart_outline) return 'pie_chart';
    if (icon == Icons.swap_horiz) return 'swap_horiz';
    return 'default';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'time': time,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'iconName': _getNameFromIcon(icon),
      'isRead': isRead,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'],
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      time: map['time'] ?? 'Vừa xong',
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      icon: _getIconFromName(map['iconName']),
      isRead: map['isRead'] ?? false,
    );
  }
}

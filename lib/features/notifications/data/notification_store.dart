import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doan_appqlthuchi/core/services/cloud_sync_service.dart';
import 'package:doan_appqlthuchi/core/services/notification_service.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import 'notification_model.dart';

class NotificationStore {
  static final NotificationStore _instance = NotificationStore._internal();
  factory NotificationStore() => _instance;
  NotificationStore._internal() {
    loadNotifications();
  }

  String get _storageKey => UserSessionService().userKey('app_notifications_list');
  final ValueNotifier<List<NotificationModel>> notificationsNotifier =
      ValueNotifier<List<NotificationModel>>([]);

  List<NotificationModel> get notifications => notificationsNotifier.value;

  /// Tải thông báo từ SharedPreferences
  Future<void> loadNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_storageKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonString);
        final list = decoded
            .map((item) => NotificationModel.fromMap(item as Map<String, dynamic>))
            .toList();
        notificationsNotifier.value = list;
        await _syncAdminBroadcast();
        return;
      }
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }

    // Dữ liệu ban đầu nếu chưa có
    notificationsNotifier.value = [
      NotificationModel(
        title: "Chào mừng bạn đến với ứng dụng",
        time: "Hôm nay",
        content: "Ứng dụng sẽ tự động nhắc nhở khi đến hạn thanh toán và khi chi tiêu vượt ngân sách.",
        icon: Icons.notifications_active,
        isRead: false,
      ),
    ];
    _saveToPrefs();
    await _syncAdminBroadcast();
  }

  Future<void> _syncAdminBroadcast() async {
    final broadcast = await CloudSyncService().fetchLatestBroadcast();
    if (broadcast == null) return;
    final bId = broadcast['id']?.toString() ?? '';
    if (bId.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final seenKey = UserSessionService().userKey('last_broadcast_id');
    if (prefs.getString(seenKey) == bId) return;

    await prefs.setString(seenKey, bId);
    await addNotification(
      title: '📢 [Admin] ${broadcast['title'] ?? 'Thông báo hệ thống'}',
      content: broadcast['content']?.toString() ?? '',
      icon: Icons.campaign,
      showSystemNotification: true,
      notificationId: ('broadcast_$bId').hashCode.abs(),
    );
  }

  /// Thêm một thông báo mới và đồng thời hiển thị thông báo hệ thống lên điện thoại
  Future<void> addNotification({
    required String title,
    required String content,
    IconData icon = Icons.notifications_active,
    bool showSystemNotification = true,
    int? notificationId,
  }) async {
    final newNotification = NotificationModel(
      title: title,
      content: content,
      time: "Vừa xong",
      icon: icon,
      isRead: false,
      createdAt: DateTime.now(),
    );

    notificationsNotifier.value = [
      newNotification,
      ...notificationsNotifier.value,
    ];
    await _saveToPrefs();

    // Hiển thị thông báo thật lên thanh trạng thái của điện thoại
    if (showSystemNotification) {
      final id = notificationId ?? DateTime.now().millisecondsSinceEpoch % 100000;
      await NotificationService().showInstantNotification(
        id: id,
        title: title,
        body: content,
      );
    }
  }

  /// Đánh dấu tất cả đã đọc
  Future<void> markAllAsRead() async {
    for (var n in notificationsNotifier.value) {
      n.isRead = true;
    }
    notificationsNotifier.value = List.from(notificationsNotifier.value);
    await _saveToPrefs();
  }

  /// Đánh dấu 1 thông báo đã đọc
  Future<void> markAsRead(String id) async {
    final list = notificationsNotifier.value;
    final index = list.indexWhere((n) => n.id == id);
    if (index != -1) {
      list[index].isRead = true;
      notificationsNotifier.value = List.from(list);
      await _saveToPrefs();
    }
  }

  /// Xóa tất cả thông báo
  Future<void> clearAll() async {
    notificationsNotifier.value = [];
    await _saveToPrefs();
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> maps =
          notificationsNotifier.value.map((e) => e.toMap()).toList();
      await prefs.setString(_storageKey, jsonEncode(maps));
    } catch (e) {
      debugPrint('Error saving notifications: $e');
    }
  }
}

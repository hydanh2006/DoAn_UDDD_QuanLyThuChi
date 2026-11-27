import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doan_appqlthuchi/core/services/cloud_sync_service.dart';
import 'package:doan_appqlthuchi/core/services/notification_service.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import 'package:doan_appqlthuchi/features/notifications/data/notification_store.dart';
import '../models/reminder_model.dart';

class ReminderService {
  static final ReminderService _instance = ReminderService._internal();
  factory ReminderService() => _instance;
  ReminderService._internal();

  String get _storageKey => UserSessionService().userKey('app_reminders_list');
  final ValueNotifier<List<ReminderModel>> remindersNotifier =
      ValueNotifier<List<ReminderModel>>([]);

  List<ReminderModel> get reminders => remindersNotifier.value;

  /// Tải danh sách nhắc nhở từ Cloud / bộ nhớ máy
  Future<void> loadReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cloudDoc = await CloudSyncService().loadUserDoc('reminders');
      if (cloudDoc != null && cloudDoc['items'] is List) {
        final list = (cloudDoc['items'] as List)
            .map((e) => ReminderModel.fromMap(e as Map<String, dynamic>))
            .toList();
        for (var r in list) {
          r.updateStatusBasedOnDate();
        }
        remindersNotifier.value = list;
        await prefs.setString(
            _storageKey, jsonEncode(list.map((e) => e.toMap()).toList()));
        await checkAndTriggerAlerts();
        return;
      }

      final String? jsonStr = prefs.getString(_storageKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        final list = decoded
            .map((e) => ReminderModel.fromMap(e as Map<String, dynamic>))
            .toList();

        // Cập nhật trạng thái quá hạn
        for (var r in list) {
          r.updateStatusBasedOnDate();
        }
        remindersNotifier.value = list;
        await CloudSyncService().saveUserDoc(
            'reminders', {'items': list.map((e) => e.toMap()).toList()});

        // Kiểm tra và bắn thông báo nếu có nhắc nhở đến hạn hoặc quá hạn
        await checkAndTriggerAlerts();
        return;
      }
    } catch (e) {
      debugPrint('Error loading reminders: $e');
    }

    // Dữ liệu mẫu chỉ tạo cho tài khoản mặc định admin lần đầu sử dụng
    if (UserSessionService().currentUsername == 'admin') {
      final defaultList = [
        ReminderModel(
          id: '1',
          title: 'Học phí',
          amount: 10000000,
          frequency: 'Một lần',
          reminderDate: DateTime.now().subtract(const Duration(days: 2)),
          dueDate: DateTime.now().subtract(const Duration(days: 1)),
          status: ReminderStatus.overdue,
        ),
        ReminderModel(
          id: '2',
          title: 'Internet',
          amount: 200000,
          frequency: 'Hàng tháng',
          reminderDate: DateTime.now(),
          dueDate: DateTime.now().add(const Duration(days: 2)),
          status: ReminderStatus.pending,
        ),
      ];
      remindersNotifier.value = defaultList;
      await _saveToPrefs();
      await checkAndTriggerAlerts();
    } else {
      remindersNotifier.value = [];
    }
  }

  /// Thêm hoặc cập nhật nhắc nhở + Lên lịch thông báo hệ thống
  Future<void> saveReminder(ReminderModel reminder) async {
    final list = List<ReminderModel>.from(remindersNotifier.value);
    final index = list.indexWhere((r) => r.id == reminder.id);
    if (index != -1) {
      list[index] = reminder;
    } else {
      list.insert(0, reminder);
    }
    remindersNotifier.value = list;
    await _saveToPrefs();

    // Lên lịch thông báo hệ thống nếu chưa thanh toán
    if (reminder.status != ReminderStatus.paid) {
      await _scheduleReminderNotification(reminder);
    }
  }

  /// Xóa nhắc nhở và hủy lịch thông báo
  Future<void> deleteReminder(String id) async {
    final list = List<ReminderModel>.from(remindersNotifier.value);
    list.removeWhere((r) => r.id == id);
    remindersNotifier.value = list;
    await _saveToPrefs();

    // Hủy thông báo đã lên lịch
    await NotificationService().cancelNotification(id.hashCode.abs());
  }

  /// Đánh dấu là đã thanh toán
  Future<void> markAsPaid(String id) async {
    final list = List<ReminderModel>.from(remindersNotifier.value);
    final index = list.indexWhere((r) => r.id == id);
    if (index != -1) {
      list[index].status = ReminderStatus.paid;
      remindersNotifier.value = list;
      await _saveToPrefs();

      // Hủy thông báo của nhắc nhở này
      await NotificationService().cancelNotification(id.hashCode.abs());

      // Ghi nhận thông báo vào hòm thư
      final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
      await NotificationStore().addNotification(
        title: "Đã thanh toán hóa đơn",
        content: "Bạn đã thanh toán ${list[index].title} (${formatCurrency.format(list[index].amount)}).",
        icon: Icons.check_circle_outline,
        showSystemNotification: false,
      );
    }
  }

  /// Lên lịch thông báo thật sự bằng NotificationService
  Future<void> _scheduleReminderNotification(ReminderModel reminder) async {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final dueDateStr = DateFormat('dd/MM/yyyy').format(reminder.dueDate);
    final notifId = reminder.id.hashCode.abs();

    // Đặt giờ thông báo lúc 8:00 sáng của ngày reminderDate (hoặc nếu là hôm nay thì sau 5 giây để test)
    DateTime targetTime = DateTime(
      reminder.reminderDate.year,
      reminder.reminderDate.month,
      reminder.reminderDate.day,
      8,
      0,
    );

    // Nếu ngày hẹn là hôm nay và đã qua 8h sáng, đặt thông báo sau 3 giây để người dùng thấy ngay
    final now = DateTime.now();
    if (reminder.reminderDate.year == now.year &&
        reminder.reminderDate.month == now.month &&
        reminder.reminderDate.day == now.day) {
      targetTime = now.add(const Duration(seconds: 3));
    }

    await NotificationService().scheduleNotification(
      id: notifId,
      title: "🔔 Nhắc nhở thanh toán: ${reminder.title}",
      body: "Khoản thanh toán ${formatCurrency.format(reminder.amount)} đến hạn vào ngày $dueDateStr. Vui lòng kiểm tra!",
      scheduledDate: targetTime,
    );
  }

  /// Quét kiểm tra các hóa đơn quá hạn hoặc đến hạn hôm nay để bắn thông báo ngay
  Future<void> checkAndTriggerAlerts() async {
    final now = DateTime.now();
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    for (var r in remindersNotifier.value) {
      if (r.status == ReminderStatus.paid) continue;

      final isOverdue = now.isAfter(r.dueDate.add(const Duration(days: 1)));
      final isDueToday = r.dueDate.year == now.year &&
          r.dueDate.month == now.month &&
          r.dueDate.day == now.day;

      if (isOverdue && r.status == ReminderStatus.overdue) {
        // Thông báo quá hạn
        await NotificationStore().addNotification(
          title: "⚠️ Hóa đơn quá hạn: ${r.title}",
          content: "Khoản ${r.title} trị giá ${formatCurrency.format(r.amount)} đã quá hạn thanh toán!",
          icon: Icons.warning_amber_rounded,
          showSystemNotification: true,
          notificationId: ('overdue_${r.id}').hashCode.abs(),
        );
      } else if (isDueToday && r.status == ReminderStatus.pending) {
        // Thông báo đến hạn hôm nay
        await NotificationStore().addNotification(
          title: "⏰ Đến hạn hôm nay: ${r.title}",
          content: "Hôm nay là hạn chót thanh toán ${r.title} (${formatCurrency.format(r.amount)}).",
          icon: Icons.alarm,
          showSystemNotification: true,
          notificationId: ('today_${r.id}').hashCode.abs(),
        );
      }
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final maps = remindersNotifier.value.map((e) => e.toMap()).toList();
      await prefs.setString(_storageKey, jsonEncode(maps));
      await CloudSyncService().saveUserDoc('reminders', {'items': maps});
    } catch (e) {
      debugPrint('Error saving reminders: $e');
    }
  }
}

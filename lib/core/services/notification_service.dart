import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Khởi tạo service, kênh thông báo và xin quyền
  Future<void> init() async {
    if (_isInitialized) return;

    // 1. Khởi tạo múi giờ cho timezone
    try {
      tz.initializeTimeZones();
    } catch (e) {
      debugPrint('Error initializing timezones: $e');
    }

    // 2. Cài đặt cho Android và iOS
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification clicked: ${response.payload}');
      },
    );

    // 3. Xin quyền thông báo trên Android 13+
    await _requestPermissions();

    _isInitialized = true;
  }

  Future<void> _requestPermissions() async {
    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
      await androidImplementation.requestExactAlarmsPermission();
    }
  }

  /// Chi tiết cấu hình kênh thông báo có âm thanh, rung, độ ưu tiên cao
  NotificationDetails _notificationDetails({
    String channelId = 'expense_alerts',
    String channelName = 'Nhắc nhở & Cảnh báo chi tiêu',
    String channelDescription =
        'Thông báo nhắc nhở hóa đơn đến hạn và cảnh báo vượt ngân sách',
  }) {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      styleInformation: const BigTextStyleInformation(''),
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  /// Hiển thị thông báo ngay lập tức trên thanh trạng thái
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _notificationDetails(),
      payload: payload,
    );
  }

  /// Lên lịch thông báo theo thời gian cụ thể (ví dụ ngày nhắc nhở / ngày đến hạn)
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    await init();

    final now = DateTime.now();
    // Nếu thời gian nhắc nhở đã qua hoặc là trong vòng 10 giây tới, hiện thông báo ngay
    if (scheduledDate.isBefore(now) ||
        scheduledDate.difference(now).inSeconds < 10) {
      await showInstantNotification(
        id: id,
        title: title,
        body: body,
        payload: payload,
      );
      return;
    }

    try {
      final tz.TZDateTime tzScheduledDate =
          tz.TZDateTime.from(scheduledDate, tz.local);

      await _notificationsPlugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzScheduledDate,
        notificationDetails: _notificationDetails(),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error scheduling notification: $e. Fallback to instant show.');
    }
  }

  /// Hủy thông báo theo ID (khi người dùng xóa hoặc đã thanh toán nhắc nhở)
  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id: id);
  }

  /// Hủy tất cả thông báo đã lên lịch
  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }
}

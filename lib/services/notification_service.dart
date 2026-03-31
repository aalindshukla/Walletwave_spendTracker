import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  NotificationService._init();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Handle notification tap — could navigate to history
      },
    );

    _isInitialized = true;
  }

  Future<void> showAutoCategorizationNotification({
    required String vendor,
    required double amount,
    required String category,
  }) async {
    if (!_isInitialized) await initialize();

    final formattedAmount = NumberFormat('#,##,###.00').format(amount);

    const androidDetails = AndroidNotificationDetails(
      'expense_tracking',
      'Expense Tracking',
      channelDescription: 'Notifications for auto-categorized expenses',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(''),
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '₹$formattedAmount → $category ✓',
      'Auto-categorized: $vendor detected as $category',
      details,
    );
  }

  Future<void> showExpenseReminderNotification({
    required String message,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'expense_reminders',
      'Expense Reminders',
      channelDescription: 'Reminders about your spending',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000 + 1,
      'SpendCube Reminder',
      message,
      details,
    );
  }
}

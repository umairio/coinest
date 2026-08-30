import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../providers/finance_provider.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static const String _lastCheckKey = 'last_expense_check_date';

  Future<void> initialize() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(
        tz.getLocation('Asia/Karachi')); // Set your local timezone

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(initSettings);

    // Request notification permissions explicitly for Android 13 and above
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }

    // Schedule daily check
    _scheduleDailyCheck();
  }

  Future<void> _scheduleDailyCheck() async {
    // Schedule a daily check at 9 AM
    final now = DateTime.now();
    final scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      9, // 9 AM
      0, // 0 minutes
    );

    // If it's already past 9 AM, schedule for tomorrow
    if (now.isAfter(scheduledDate)) {
      scheduledDate.add(const Duration(days: 1));
    }

    final scheduledTZ = tz.TZDateTime.from(scheduledDate, tz.local);

    const androidDetails = AndroidNotificationDetails(
      'daily_check',
      'Daily Check',
      channelDescription: 'Daily check for expense tracking',
      importance: Importance.min,
      priority: Priority.low,
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.zonedSchedule(
      2, // Different ID for daily check
      'Daily Check',
      'Checking expenses...',
      scheduledTZ,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<bool> _hasExpensesForToday(FinanceProvider provider) async {
    final today = DateTime.now();
    final expenses = provider.currentMonthExpenses.where((expense) {
      return expense.date.year == today.year &&
          expense.date.month == today.month &&
          expense.date.day == today.day;
    }).toList();
    return expenses.isNotEmpty;
  }

  Future<void> _checkAndScheduleReminder(FinanceProvider provider) async {
    final prefs = await SharedPreferences.getInstance();
    final lastCheckDate = prefs.getString(_lastCheckKey);
    final today = DateTime.now().toIso8601String().split('T')[0];

    // Only check once per day
    if (lastCheckDate == today) {
      debugPrint('Already checked today');
      return;
    }

    // Check if user has added expenses for today
    final hasExpensesToday = await _hasExpensesForToday(provider);
    debugPrint('Has expenses today: $hasExpensesToday');

    if (hasExpensesToday) {
      debugPrint('User has already added expenses today. No reminder needed.');
      await prefs.setString(_lastCheckKey, today);
      return;
    }

    // Schedule the 10 PM reminder
    const androidDetails = AndroidNotificationDetails(
      'expense_reminder',
      'Expense Reminder',
      channelDescription: 'Daily reminder to add expenses',
      importance: Importance.max,
      priority: Priority.high,
      enableLights: true,
      color: Colors.red,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule notification for 10 PM today
    final now = DateTime.now();
    final scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      22, // 10 PM
      0, // 0 minutes
    );

    // If it's already past 10 PM, schedule for tomorrow
    if (now.isAfter(scheduledDate)) {
      scheduledDate.add(const Duration(days: 1));
    }

    debugPrint('Current time: ${now.toString()}');
    debugPrint('Scheduling notification for: ${scheduledDate.toString()}');

    // Create TZDateTime from the scheduled date
    final scheduledTZ = tz.TZDateTime.from(scheduledDate, tz.local);
    debugPrint('Scheduled TZ time: ${scheduledTZ.toString()}');

    try {
      // First cancel any existing notifications
      await _notifications.cancelAll();

      // Schedule the new notification
      await _notifications.zonedSchedule(
        1, // Using a different ID for the scheduled notification
        '📝 Daily Expense Reminder',
        'Don\'t forget to add your expenses for today!',
        scheduledTZ,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );

      await prefs.setString(_lastCheckKey, today);
      debugPrint('10 PM reminder scheduled successfully');
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
    }
  }

  Future<void> scheduleDailyReminder(FinanceProvider provider) async {
    await _checkAndScheduleReminder(provider);
  }

  Future<void> cancelReminder() async {
    await _notifications.cancelAll(); // Cancel all notifications
    debugPrint('All notifications cancelled');
  }
}

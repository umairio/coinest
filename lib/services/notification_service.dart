import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../providers/finance_provider.dart';

/// Daily reminders at 2 PM and 9 PM to add expenses. They are rescheduled whenever the
/// transactions change, so a day that already has an expense is skipped.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const reminderHours = [14, 21];

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();

  Future<void> initialize() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Karachi'));

    await _notifications.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ));
  }

  /// Returns false if the user has not allowed notifications.
  Future<bool> requestPermission() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// When the reminder for [hour] should next fire: today, or tomorrow if that
  /// time has passed or today already has an expense.
  static DateTime nextReminder(DateTime now, int hour,
      {required bool addedToday}) {
    final today = DateTime(now.year, now.month, now.day, hour);
    return addedToday || !now.isBefore(today)
        ? DateTime(now.year, now.month, now.day + 1, hour)
        : today;
  }

  /// Brings the scheduled reminder in line with the setting and the data.
  Future<void> scheduleDailyReminder(FinanceProvider provider) =>
      _queue = _queue.then((_) => _sync(provider)).catchError((Object e) {
        debugPrint('Error scheduling notification: $e');
      });

  Future<void> _sync(FinanceProvider provider) async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('notifications_enabled') ?? false)) {
      await _notifications.cancelAll();
      return;
    }
    if (provider.isLoading) return;

    final now = DateTime.now();
    final addedToday = provider.transactionsForExport
        .any((t) => t.isExpense && DateUtils.isSameDay(t.date, now));

    await _notifications.cancelAll();
    for (final hour in reminderHours) {
      await _notifications.zonedSchedule(
        hour,
        '📝 Daily Expense Reminder',
        'Don\'t forget to add your expenses for today!',
        tz.TZDateTime.from(
            nextReminder(now, hour, addedToday: addedToday), tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'expense_reminder',
            'Expense Reminder',
            channelDescription: 'Daily reminder to add expenses',
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  Future<void> cancelReminder() => _queue =
          _queue.then((_) => _notifications.cancelAll()).catchError((Object e) {
        debugPrint('Error cancelling notification: $e');
      });
}

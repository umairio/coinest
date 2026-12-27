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

  static const _titles = ['Coin it 🪙', 'Coin check', 'Nest your coins'];

  /// The lines for each reminder hour. Each weekday gets the next one.
  static const messages = {
    14: [
      'Are you coining or spending right now?',
      'Lunch done? Coin it before you forget.',
      'Your wallet moved. Did you coin it?',
      'Quick coin check: what did lunch cost?',
      'Coin it now, thank yourself later.',
    ],
    21: [
      'Need to coin your paycheck?',
      "Day's over. Did every coin find its nest?",
      'Uncoined spending detected. Probably.',
      "Before you sleep, coin today's damage.",
      'Your coins are waiting to be counted.',
      'Stay coinest with yourself. What did you spend?',
    ],
  };

  /// The title and line for the reminder on [date]. They move on each day.
  static (String, String) message(DateTime date, int hour) {
    final day = DateTime.utc(date.year, date.month, date.day)
        .difference(DateTime.utc(2026))
        .inDays;
    final lines = messages[hour]!;
    return (_titles[day % _titles.length], lines[day % lines.length]);
  }

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();

  Future<void> initialize() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Karachi'));

    await _notifications.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_coin'),
      iOS: DarwinInitializationSettings(),
    ));
  }

  /// Returns false if the user has not allowed notifications.
  Future<bool> requestPermission() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// When the reminder for [weekday] and [hour] should next fire. Today is
  /// skipped if that time has passed or today already has an expense.
  static DateTime nextReminder(DateTime now, int weekday, int hour,
      {required bool addedToday}) {
    var days = (weekday - now.weekday) % 7;
    if (days == 0 &&
        (addedToday ||
            !now.isBefore(DateTime(now.year, now.month, now.day, hour)))) {
      days = 7;
    }
    return DateTime(now.year, now.month, now.day + days, hour);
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
    // One weekly alarm per weekday and hour, so each can carry its own line
    // and they keep firing even if the app is not opened.
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      for (final hour in reminderHours) {
        final at = nextReminder(now, weekday, hour, addedToday: addedToday);
        final (title, body) = message(at, hour);
        await _notifications.zonedSchedule(
          weekday * 100 + hour,
          title,
          body,
          tz.TZDateTime.from(at, tz.local),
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
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }
  }

  Future<void> cancelReminder() => _queue =
          _queue.then((_) => _notifications.cancelAll()).catchError((Object e) {
        debugPrint('Error cancelling notification: $e');
      });
}

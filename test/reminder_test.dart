import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:coinest/services/notification_service.dart';

void main() {
  DateTime next(DateTime now, int weekday, int hour, {bool added = false}) =>
      NotificationService.nextReminder(now, weekday, hour, addedToday: added);

  test('reminds at 2 PM and 9 PM', () {
    expect(NotificationService.reminderHours, [14, 21]);
  });

  test('schedules each weekday, today only while the time is ahead', () {
    final now = DateTime(2026, 3, 5, 15); // a Thursday
    expect(next(now, DateTime.thursday, 14), DateTime(2026, 3, 12, 14));
    expect(next(now, DateTime.thursday, 21), DateTime(2026, 3, 5, 21));
    expect(next(now, DateTime.wednesday, 14), DateTime(2026, 3, 11, 14));
  });

  test('skips today once an expense is added', () {
    final now = DateTime(2026, 12, 31, 9); // a Thursday
    expect(next(now, DateTime.thursday, 14, added: true),
        DateTime(2027, 1, 7, 14));
    expect(
        next(now, DateTime.friday, 14, added: true), DateTime(2027, 1, 1, 14));
  });

  test('every line gets used', () {
    for (final hour in NotificationService.reminderHours) {
      final used = {
        for (var d = 1; d <= 30; d++)
          NotificationService.message(DateTime(2026, 3, d), hour).$2
      };
      expect(used, NotificationService.messages[hour]!.toSet());
    }
  });

  test('manifest declares the receivers scheduled notifications need', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('.ScheduledNotificationReceiver"'));
    expect(manifest, contains('.ScheduledNotificationBootReceiver"'));
  });
}

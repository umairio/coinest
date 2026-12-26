import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:coinest/services/notification_service.dart';

void main() {
  DateTime next(DateTime now, int hour, {bool added = false}) =>
      NotificationService.nextReminder(now, hour, addedToday: added);

  test('reminds at 2 PM and 9 PM', () {
    expect(NotificationService.reminderHours, [14, 21]);
  });

  test('reminds today while the time is still ahead', () {
    final now = DateTime(2026, 3, 5, 15);
    expect(next(now, 14), DateTime(2026, 3, 6, 14));
    expect(next(now, 21), DateTime(2026, 3, 5, 21));
  });

  test('moves to tomorrow once an expense is added', () {
    expect(next(DateTime(2026, 12, 31, 9), 14, added: true),
        DateTime(2027, 1, 1, 14));
  });

  test('manifest declares the receivers scheduled notifications need', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('.ScheduledNotificationReceiver"'));
    expect(manifest, contains('.ScheduledNotificationBootReceiver"'));
  });
}

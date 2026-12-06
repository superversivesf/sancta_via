import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:novena_companion/features/novenas/models/novena.dart';
import 'package:novena_companion/features/novenas/services/novena_notification_service.dart';

class MockFlutterLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class FakeNotificationDetails extends Fake implements NotificationDetails {}

class FakeTZDateTime extends Fake implements tz.TZDateTime {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockFlutterLocalNotificationsPlugin fakePlugin;
  tz.TZDateTime? capturedDate;

  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/New_York'));

    registerFallbackValue(FakeNotificationDetails());
    registerFallbackValue(FakeTZDateTime());
    registerFallbackValue(
      UILocalNotificationDateInterpretation.absoluteTime,
    );
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
    registerFallbackValue('fallback');
    registerFallbackValue(0);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fakePlugin = MockFlutterLocalNotificationsPlugin();
    capturedDate = null;

    when(() => fakePlugin.pendingNotificationRequests()).thenAnswer(
      (_) async => [],
    );

    when(
      () => fakePlugin.zonedSchedule(
        any(),
        any(),
        any(),
        any(),
        any(),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        payload: any(named: 'payload'),
        uiLocalNotificationDateInterpretation: any(
          named: 'uiLocalNotificationDateInterpretation',
        ),
      ),
    ).thenAnswer((invocation) async {
      capturedDate = invocation.positionalArguments[3] as tz.TZDateTime;
    });

    // Allow any cancellation without throwing (tag is optional).
    when(() => fakePlugin.cancel(any())).thenAnswer((_) async {});
  });

  ActiveNovena pastDueNovena() {
    // Starts yesterday so spiritualDay == 2 (both day 1 and 2 are accessible).
    // Reminder time is 5 minutes ago so day 1 is past-due; the service must
    // advance to the next future occurrence rather than firing immediately
    // in the past.
    final now = DateTime.now();
    var minute = now.minute - 5;
    var hour = now.hour;
    if (minute < 0) {
      minute += 60;
      hour = (hour - 1).clamp(0, 23);
    }
    return ActiveNovena(
      novenaId: 'past-due-novena',
      startDate: DateTime.now().subtract(const Duration(days: 1)),
      reminderTime: TimeOfDay(hour: hour, minute: minute),
      reminderFrequency: ReminderInterval.threeHours,
      completedDays: List<bool>.filled(9, false),
    );
  }

  ActiveNovena currentNovena() {
    // Starts now with a future reminder so scheduling succeeds immediately.
    final now = DateTime.now();
    var minute = now.minute + 5;
    var hour = now.hour;
    if (minute >= 60) {
      minute -= 60;
      hour = (hour + 1) % 24;
    }
    return ActiveNovena(
      novenaId: 'current-novena',
      startDate: DateTime.now(),
      reminderTime: TimeOfDay(hour: hour, minute: minute),
      reminderFrequency: ReminderInterval.threeHours,
      completedDays: List<bool>.filled(9, false),
    );
  }

  group('NovenaNotificationService', () {
    testWidgets(
      'scheduleNovenaNotifications skips past due and schedules next occurrence',
      (tester) async {
        final service = NovenaNotificationService(notifications: fakePlugin);
        service.setReadyForTest();

        await service.scheduleNovenaNotifications(
          pastDueNovena(),
          'Past Due Novena',
        );

        verify(
          () => fakePlugin.zonedSchedule(
            any(),
            any(),
            any(),
            any(),
            any(),
            androidScheduleMode: any(named: 'androidScheduleMode'),
            payload: any(named: 'payload'),
            uiLocalNotificationDateInterpretation: any(
              named: 'uiLocalNotificationDateInterpretation',
            ),
          ),
        ).called(greaterThanOrEqualTo(1));
        expect(capturedDate, isNotNull);
        expect(capturedDate!.isAfter(tz.TZDateTime.now(tz.local)), isTrue);
      },
    );

    test('cancelAll cancels pending novena notifications', () async {
      final service = NovenaNotificationService(notifications: fakePlugin);
      service.setReadyForTest();

      // Scheduling primes the fake; we only care that cancelAll fans out to
      // the plugin's cancel for each novena id.
      await service.scheduleNovenaNotifications(
        currentNovena(),
        'Current Novena',
      );
      await service.cancelAll();

      verify(() => fakePlugin.cancel(any())).called(greaterThanOrEqualTo(1));

      // cancelAllNovenaNotifications alias remains available for providers.
      await service.cancelAllNovenaNotifications();
      verify(() => fakePlugin.cancel(any())).called(greaterThanOrEqualTo(1));
    });
  });
}

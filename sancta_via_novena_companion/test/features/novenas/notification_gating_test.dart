// Notification scheduling gate tests (consult 2026-12-09, builder check
// WRONG 6): the settings toggles are the master switch
// (`baseSettings.notificationsEnabled`) plus the app toggle
// (`novenaNotificationsEnabled`). Both scheduling entry points must consult
// them, and turning a toggle OFF must cancel already-scheduled reminders.
//
// The gate is injected as a callback on the service; tests drive it without
// Riverpod.
import 'package:material_ui/material_ui.dart';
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
  int scheduledCount = 0;
  int cancelledCount = 0;

  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/New_York'));

    registerFallbackValue(FakeNotificationDetails());
    registerFallbackValue(FakeTZDateTime());
    registerFallbackValue(UILocalNotificationDateInterpretation.absoluteTime);
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
    registerFallbackValue('fallback');
    registerFallbackValue(0);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fakePlugin = MockFlutterLocalNotificationsPlugin();
    scheduledCount = 0;
    cancelledCount = 0;

    when(
      () => fakePlugin.pendingNotificationRequests(),
    ).thenAnswer((_) async => []);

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
    ).thenAnswer((_) async {
      scheduledCount++;
    });

    when(() => fakePlugin.cancel(any())).thenAnswer((_) async {
      cancelledCount++;
    });
    when(() => fakePlugin.cancelAll()).thenAnswer((_) async {
      cancelledCount++;
    });
  });

  ActiveNovena freshNovena() {
    final now = DateTime.now();
    var minute = now.minute + 5;
    var hour = now.hour;
    if (minute >= 60) {
      minute -= 60;
      hour = (hour + 1) % 24;
    }
    return ActiveNovena(
      novenaId: 'test-novena',
      startDate: DateTime.now(),
      reminderTime: TimeOfDay(hour: hour, minute: minute),
      reminderFrequency: ReminderInterval.threeHours,
      completedDays: List<bool>.filled(9, false),
    );
  }

  Future<NovenaNotificationService> readyService() async {
    final service = NovenaNotificationService(notifications: fakePlugin);
    service.setReadyForTest();
    return service;
  }

  testWidgets('gate OFF -> nothing scheduled, existing reminders cancelled', (
    tester,
  ) async {
    final service = await readyService();
    service.setNotificationsGate(() => false);
    // Simulate already-scheduled reminders so the cancel is observable.
    when(() => fakePlugin.pendingNotificationRequests()).thenAnswer(
      (_) async => List.generate(
        3,
        (i) => PendingNotificationRequest(i, 'r', 'r', '{}'),
      ),
    );

    final result = await service.scheduleNovenaNotifications(
      freshNovena(),
      'Test Novena',
    );

    expect(
      result.success,
      isFalse,
      reason: 'a disallowed schedule must fail rather than schedule',
    );
    expect(
      cancelledCount,
      greaterThan(0),
      reason: 'toggle-off must cancel already-scheduled reminders',
    );
    expect(scheduledCount, 0, reason: 'nothing may be scheduled while OFF');
  });

  testWidgets('gate ON -> schedule proceeds normally', (tester) async {
    final service = await readyService();
    service.setNotificationsGate(() => true);

    final result = await service.scheduleNovenaNotifications(
      freshNovena(),
      'Test Novena',
    );

    expect(result.success, isTrue);
    expect(scheduledCount, greaterThan(0));
  });

  testWidgets('progress update is gated too (WRONG 6 second entry point)', (
    tester,
  ) async {
    final service = await readyService();
    service.setNotificationsGate(() => false);

    await service.updateNotificationsForProgress(
      freshNovena(),
      'Test Novena',
      1,
    );

    expect(scheduledCount, 0, reason: 'progress path respects the gate too');
    expect(cancelledCount, greaterThan(0));
  });
}

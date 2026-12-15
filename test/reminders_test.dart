import 'package:certy/services/reminders.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final log = <MethodCall>[];
  final first = DateTime.utc(DateTime.now().year + 2, 4, 5);
  final reminder = AlertEvent(first, '오늘 접수 시작', '한국사능력검정시험');
  late ReminderService service;
  late bool allowed;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    service = ReminderService();
    allowed = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      log.add(call);
      return switch (call.method) {
        // iOS returns false when all permission requests are disabled.
        'initialize' => defaultTargetPlatform == TargetPlatform.android,
        'requestNotificationsPermission' ||
        'requestPermissions' ||
        'areNotificationsEnabled' => allowed,
        'checkPermissions' => {'isEnabled': allowed},
        _ => null,
      };
    });
  });

  tearDown(() {
    log.clear();
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'Android schedules only the nearest 60 future events at 09:00 KST',
    () async {
      final events = [
        for (int i = 68; i >= 0; i--)
          AlertEvent(first.add(Duration(days: i)), '일정 $i', '접수'),
        AlertEvent(DateTime.utc(2010), '지난 일정', '만료'),
      ];
      await service.replace(events);
      final scheduled = log.where((c) => c.method == 'zonedSchedule').toList();
      expect(log.take(3).map((c) => c.method), [
        'initialize',
        'cancelAllPendingNotifications',
        'areNotificationsEnabled',
      ]);
      expect(scheduled, hasLength(60));
      expect(scheduled.map((c) => c.arguments['id']).toSet(), hasLength(60));
      expect(scheduled.first.arguments['title'], '일정 0');
      expect(scheduled.last.arguments['title'], '일정 59');
      expect(scheduled.first.arguments['timeZoneName'], 'Asia/Seoul');
      expect(
        scheduled.first.arguments['scheduledDateTime'],
        contains('04-05T09:00:00'),
      );
      expect(
        scheduled.first.arguments['platformSpecifics']['scheduleMode'],
        'inexactAllowWhileIdle',
      );
      expect(events.first.title, '일정 68');
    },
  );

  test(
    'iOS initializes silently and only enable requests permission',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      allowed = false;
      await service.replace([reminder]);
      expect(log.map((c) => c.method), [
        'initialize',
        'cancelAllPendingNotifications',
        'checkPermissions',
      ]);
      final options = log.first.arguments;
      expect(options['requestSoundPermission'], isFalse);
      expect(options['requestAlertPermission'], isFalse);
      expect(options['requestBadgePermission'], isFalse);
      allowed = true;
      expect(await service.enable(), isTrue);
      expect(log.last.method, 'requestPermissions');
      await service.replace([reminder]);
      expect(log.last.method, 'zonedSchedule');
      expect(log.last.arguments['body'], reminder.body);
    },
  );

  test(
    'denied permission clears scheduled alerts without re-prompting',
    () async {
      allowed = false;
      expect(await service.enable(), isFalse);
      await service.replace([reminder]);
      expect(log.map((c) => c.method), [
        'initialize',
        'requestNotificationsPermission',
        'cancelAllPendingNotifications',
        'areNotificationsEnabled',
      ]);
    },
  );

  test('disabling notifications wins over a concurrent update', () async {
    await Future.wait([
      service.replace([reminder]),
      service.replace([]),
    ]);
    expect(log.last.method, 'cancelAll');
    expect(log.where((c) => c.method == 'initialize'), hasLength(1));
  });

  test('unsupported platforms never call the native plugin', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(service.supported, isFalse);
    expect(await service.enable(), isFalse);
    await service.replace([reminder]);
    expect(log, isEmpty);
  });
}

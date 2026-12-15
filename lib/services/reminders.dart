import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The date is a Korean calendar day. Any time component is ignored.
class AlertEvent {
  const AlertEvent(this.date, this.title, this.body);

  final DateTime date;
  final String title;
  final String body;
}

class ReminderService {
  static const _settings = InitializationSettings(
    android: AndroidInitializationSettings('ic_notification'),
    iOS: DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    ),
  );
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'certy_reminders',
      '자격증과 시험 일정',
      channelDescription: '자격증 만료일과 시험 접수 기간을 알려드립니다.',
      visibility: NotificationVisibility.private,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _initializing;
  Future<void> _pending = Future<void>.value();

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<bool> _initialize() async {
    tzdata.initializeTimeZones();
    final result = await _plugin.initialize(settings: _settings);
    // iOS reports false when initialization intentionally skips permissions.
    // Permission is checked separately when enabling or replacing reminders.
    return result == true ||
        (result != null && defaultTargetPlatform == TargetPlatform.iOS);
  }

  Future<bool> _ready() async {
    try {
      return await (_initializing ??= _initialize());
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }

  /// Only request permission after the user chooses to enable reminders.
  Future<bool> enable() async {
    if (!supported || !await _ready()) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _android?.requestNotificationsPermission() == true;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) == true;
  }

  /// Apply changes in order, including when a sync and a local edit overlap.
  Future<void> replace(List<AlertEvent> upcoming) {
    if (!supported) return Future<void>.value();
    final snapshot = List<AlertEvent>.of(upcoming);
    final operation = _pending.then((_) => _replace(snapshot));
    // Return failures to this caller without blocking the next replacement.
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> _replace(List<AlertEvent> events) async {
    if (!await _ready()) return;
    if (events.isEmpty) {
      await _plugin.cancelAll();
      return;
    }
    await _plugin.cancelAllPendingNotifications();
    final granted = defaultTargetPlatform == TargetPlatform.android
        ? await _android?.areNotificationsEnabled()
        : (await _ios?.checkPermissions())?.isEnabled;
    if (granted != true) return;

    final seoul = tz.getLocation('Asia/Seoul');
    final now = tz.TZDateTime.now(seoul);
    events.sort((a, b) => a.date.compareTo(b.date));
    var id = 0;
    for (final event in events) {
      final d = event.date;
      final at = tz.TZDateTime(seoul, d.year, d.month, d.day, 9);
      if (!at.isAfter(now)) continue;
      await _plugin.zonedSchedule(
        id: ++id,
        title: event.title,
        body: event.body,
        scheduledDate: at,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      // Leave headroom under the iOS pending notification limit of 64.
      if (id == 60) break;
    }
  }
}

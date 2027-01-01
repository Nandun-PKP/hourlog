import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final StreamController<int?> _onNotificationTapController =
      StreamController<int?>.broadcast();

  Stream<int?> get onNotificationTap => _onNotificationTapController.stream;

  static const String _hourlyChannelId = 'hourlog_hourly_reminders';
  static const String _summaryChannelId = 'hourlog_daily_summary';
  static const int _summaryNotificationId = 100;

  Future<void> init() async {
    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload != null && payload.startsWith('hour:')) {
          final hour = int.tryParse(payload.substring(5));
          _onNotificationTapController.add(hour);
        } else if (payload == 'summary') {
          _onNotificationTapController.add(-1);
        }
      },
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final payload = launchDetails!.notificationResponse?.payload;
      if (payload != null && payload.startsWith('hour:')) {
        final hour = int.tryParse(payload.substring(5));
        Future.delayed(const Duration(milliseconds: 500), () {
          _onNotificationTapController.add(hour);
        });
      }
    }
  }

  Future<bool> requestPermissions() async {
    final status = await Permission.notification.request();
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestExactAlarmsPermission();
    return status.isGranted;
  }

  Future<bool> isBatteryOptimizationDisabled() async {
    return await Permission.ignoreBatteryOptimizations.isGranted;
  }

  Future<void> requestDisableBatteryOptimization() async {
    await Permission.ignoreBatteryOptimizations.request();
  }

  bool _isQuietHour(int hour, int quietStart, int quietEnd) {
    if (quietStart == quietEnd) return false;
    if (quietStart < quietEnd) {
      return hour >= quietStart && hour < quietEnd;
    } else {
      // Overnight quiet hours, e.g. 23 to 6
      return hour >= quietStart || hour < quietEnd;
    }
  }

  Future<void> scheduleAll({
    required bool remindersEnabled,
    required int quietStartHour,
    required int quietEndHour,
    required bool summaryEnabled,
    required int summaryHour,
  }) async {
    await _plugin.cancelAll();

    if (remindersEnabled) {
      for (int hour = 0; hour < 24; hour++) {
        if (_isQuietHour(hour, quietStartHour, quietEndHour)) continue;
        await _scheduleDailyAtHour(
          id: hour,
          hour: hour,
          title: 'What did you do?',
          body: 'Tap to log ${hour.toString().padLeft(2, '0')}:00 in under 10 seconds.',
          channelId: _hourlyChannelId,
          channelName: 'Hourly Reminders',
          payload: 'hour:$hour',
        );
      }
    }

    if (summaryEnabled) {
      await _scheduleDailyAtHour(
        id: _summaryNotificationId,
        hour: summaryHour,
        title: 'Daily Summary Ready',
        body: 'Review your day and add a short reflection note.',
        channelId: _summaryChannelId,
        channelName: 'Daily Summary',
        payload: 'summary',
      );
    }
  }

  Future<void> _scheduleDailyAtHour({
    required int id,
    required int hour,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String payload,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, 0);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );
  }

  Future<void> showTestNotification() async {
    await _plugin.show(
      999,
      'What did you do?',
      'Test reminder! Tap to open Quick-Add.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _hourlyChannelId,
          'Hourly Reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: 'hour:${DateTime.now().hour}',
    );
  }
}

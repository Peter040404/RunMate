import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/running_event.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));
    } on ArgumentError {
      tz.setLocalLocation(tz.UTC);
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<void> requestPermission() async {
    await initialize();
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> scheduleEventReminder(RunningEvent event) async {
    await requestPermission();
    DateTime reminder = event.dateTime.subtract(const Duration(hours: 1));
    if (!reminder.isAfter(DateTime.now())) {
      reminder = event.dateTime.subtract(const Duration(minutes: 10));
    }
    if (!reminder.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: _id(event.id),
      title: 'RunMate event starting soon',
      body: '${event.title} at ${event.location} starts soon.',
      scheduledDate: tz.TZDateTime.from(reminder, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'community_events',
          'Community event reminders',
          channelDescription: 'Reminders for joined RunMate events',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: event.id,
    );
  }

  Future<void> cancelEventReminder(String eventId) async {
    await initialize();
    await _plugin.cancel(id: _id(eventId));
  }

  int _id(String value) => value.hashCode & 0x7fffffff;
}

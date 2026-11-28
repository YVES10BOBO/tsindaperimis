import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// The next [days] moments to remind the learner, at [minutes] after midnight.
/// Today is left out when its time has passed or today's goal is already done.
List<DateTime> reminderTimes(DateTime now, int minutes, bool doneToday,
    {int days = 14}) {
  final List<DateTime> times = <DateTime>[];
  for (int add = 0; times.length < days; add++) {
    final DateTime t = DateTime(
        now.year, now.month, now.day + add, minutes ~/ 60, minutes % 60);
    if (add == 0 && (doneToday || !t.isAfter(now))) continue;
    times.add(t);
  }
  return times;
}

/// Urwibutso rwa buri munsi: telefoni ubwayo irarutanga, nta seriveri
/// n'internet bikenewe.
///
/// Fourteen single reminders are planned ahead and planned again every time the
/// app is opened, so today's can be dropped once the goal is done.
class ReminderService {
  ReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const int _firstId = 100;
  static const int _days = 14;
  static bool _ready = false;
  static Future<void> _queue = Future<void>.value();

  /// The two kinds of notification the learner sees in the phone's settings.
  static const AndroidNotificationChannel _reminderChannel =
      AndroidNotificationChannel(
    'daily_reminder',
    'Urwibutso rwa buri munsi',
    description: 'Rukwibutsa intego yawe ya buri munsi',
  );

  /// High importance, so a message pops up at the top of the screen. The
  /// manifest names this channel for push messages too.
  static const AndroidNotificationChannel _messagesChannel =
      AndroidNotificationChannel(
    'messages',
    'Ubutumwa bwa Genda Neza',
    description: 'Amakuru mashya ya Genda Neza',
    importance: Importance.high,
  );

  /// Android lists a kind of notification in Settings only once the app has
  /// declared it, so both are declared when the app opens.
  static Future<void> createChannels() async {
    try {
      await _init();
      final AndroidFlutterLocalNotificationsPlugin? android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_reminderChannel);
      await android?.createNotificationChannel(_messagesChannel);
    } catch (error) {
      debugPrint('Notification channels not created: $error');
    }
  }

  static Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder')));
    _ready = true;
  }

  /// Asks Android to allow notifications. False when the learner refuses.
  static Future<bool> askPermission() async {
    try {
      await _init();
      final AndroidFlutterLocalNotificationsPlugin? android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;
      final bool? granted = await android.requestNotificationsPermission();
      return granted ?? await android.areNotificationsEnabled() ?? false;
    } catch (error) {
      debugPrint('Notification permission failed: $error');
      return false;
    }
  }

  /// Shows a push message that arrived while the app was open.
  static Future<void> showMessage(String title, String body) async {
    try {
      await _init();
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000) + 1000,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'messages',
            'Ubutumwa bwa Genda Neza',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    } catch (error) {
      debugPrint('Message could not be shown: $error');
    }
  }

  /// Replaces whatever was planned with the current choice.
  static Future<void> sync({
    required bool on,
    required int minutes,
    required bool doneToday,
    required int goal,
  }) {
    // One at a time, so two quick changes cannot mix their reminders.
    return _queue = _queue.then((_) async {
      try {
        await _init();
        for (int i = 0; i < _days; i++) {
          await _plugin.cancel(_firstId + i);
        }
        if (!on) return;
        final List<DateTime> times =
            reminderTimes(DateTime.now(), minutes, doneToday, days: _days);
        for (int i = 0; i < times.length; i++) {
          await _plugin.zonedSchedule(
            _firstId + i,
            'Genda Neza',
            'Intego ya none: subiza ibibazo $goal. Komeza witoze! 🔥',
            // An exact moment, so the phone's time zone is already counted.
            tz.TZDateTime.from(times[i], tz.UTC),
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'daily_reminder',
                'Urwibutso rwa buri munsi',
                channelDescription: 'Rukwibutsa intego yawe ya buri munsi',
              ),
            ),
            // No exact-alarm permission: a few minutes' difference is fine.
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          );
        }
      } catch (error) {
        debugPrint('Reminder scheduling failed: $error');
      }
    });
  }
}

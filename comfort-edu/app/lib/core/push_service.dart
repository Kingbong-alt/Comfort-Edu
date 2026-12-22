import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'config.dart';
import '../data/repo.dart';

class PushService {
  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(InitializationSettings(android: android, iOS: const DarwinInitializationSettings()));
    await FirebaseMessaging.instance.requestPermission();
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null && AppConfig.supabase.auth.currentUser != null) {
      await AppConfig.supabase.from('device_tokens').upsert({'user_id': Repo.uid, 'token': token, 'platform': Platform.isAndroid ? 'android' : 'ios'}, onConflict: 'token');
    }
    FirebaseMessaging.onMessage.listen((m) {
      _local.show(DateTime.now().millisecondsSinceEpoch ~/ 1000, m.notification?.title ?? 'COMFORT EDU', m.notification?.body ?? '',
        NotificationDetails(android: AndroidNotificationDetails('comfort_edu', 'Bildirishnomalar', importance: Importance.high, priority: Priority.high), iOS: const DarwinNotificationDetails()));
    });
    _ready = true;
  }

  static Future<void> scheduleLessonReminder(String id, String title, String body, DateTime start) async {
    if (start.isBefore(DateTime.now())) return;
    final when = start.subtract(const Duration(hours: 1));
    if (when.isBefore(DateTime.now())) return;
    await _local.schedule(id.hashCode, title, body, tz.TZDateTime.from(when, tz.local),
      const NotificationDetails(android: AndroidNotificationDetails('lesson_reminder', 'Dars eslatmasi', importance: Importance.high), iOS: DarwinNotificationDetails()));
  }
}

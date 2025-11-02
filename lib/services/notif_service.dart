// lib/services/notif_service.dart
import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotifService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// 🔹 Inisialisasi notifikasi (panggil di main.dart)
  static Future<void> init() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidInit);

    await _plugin.initialize(initSettings);
  }

  /// 🔹 Tampilkan notifikasi langsung (bisa dipanggil kapan saja)
  static Future<void> showInstantNotification({
    required String title,
    required String body,
    int id = 0,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'rental_channel',
      'Rental Notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const notifDetails = NotificationDetails(android: androidDetails);

    await _plugin.show(id, title, body, notifDetails);
  }

  /// 🔹 Jadwalkan notifikasi (misal muncul 10 detik lagi)
  static Future<void> scheduleNotification({
    required String title,
    required String body,
    int id = 1,
    Duration delay = const Duration(seconds: 10),
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'rental_channel',
      'Rental Notifications',
      importance: Importance.high,
      priority: Priority.high,
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.now(tz.local).add(delay),
      const NotificationDetails(android: androidDetails),
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}

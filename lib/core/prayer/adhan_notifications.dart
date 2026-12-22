import 'dart:io';
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'prayer_alert_settings.dart';

class AdhanNotifications {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool _exactAllowed = false;

  static Future<void> initialize({bool requestPermission = false}) async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }
    if (!_initialized) {
      await _plugin.initialize(
          settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false),
      ));
      _initialized = true;
    }
    if (!requestPermission) return;
    await requestAlertsPermission();
  }

  static Future<bool> requestAlertsPermission() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return false;
    await initialize();
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission() ?? false;
      if (!granted) return false;
      _exactAllowed = await android?.requestExactAlarmsPermission() ?? false;
      return true;
    } else {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
              alert: true, badge: false, sound: true) ??
          false;
    }
  }

  static Future<void> clearPending() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    await initialize();
    await _plugin.cancelAllPendingNotifications();
  }

  static Future<void> schedule({
    required double latitude,
    required double longitude,
    required tz.Location timezone,
    required bool deviceTimezone,
    required bool arabic,
    required bool dailyAdhan,
    required CalculationParameters calculationParameters,
  }) async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    await initialize();
    await _plugin.cancelAllPendingNotifications();
    final now = DateTime.now();
    final calendarDate = deviceTimezone ? now : tz.TZDateTime.now(timezone);
    for (var day = 0; day < 7; day++) {
      final date = deviceTimezone
          ? DateTime(
              calendarDate.year, calendarDate.month, calendarDate.day + day)
          : tz.TZDateTime(timezone, calendarDate.year, calendarDate.month,
              calendarDate.day + day);
      final times = PrayerTimes(
        coordinates: Coordinates(latitude, longitude),
        date: date,
        calculationParameters: calculationParameters,
      );
      final prayers = <(String, String, DateTime, bool)>[
        if (dailyAdhan) ...[
          ('الفجر', 'Fajr', times.fajr, true),
          ('الظهر', 'Dhuhr', times.dhuhr, true),
          ('العصر', 'Asr', times.asr, true),
          ('المغرب', 'Maghrib', times.maghrib, true),
          ('العشاء', 'Isha', times.isha, true),
        ],
      ];
      if (prayerAlertSettings.duha) {
        final time = times.sunrise.add(const Duration(minutes: 25));
        if (time.isBefore(times.dhuhr.subtract(const Duration(minutes: 15)))) {
          prayers.add(('الضحى', 'Duha', time, false));
        }
      }
      if (prayerAlertSettings.firstFajr) {
        prayers.add((
          'الأذان الأول للفجر',
          'First Fajr Adhan',
          times.fajr.subtract(
              Duration(minutes: prayerAlertSettings.firstFajrLeadMinutes)),
          true
        ));
      }
      if (prayerAlertSettings.qiyam) {
        final time = deviceTimezone
            ? DateTime(date.year, date.month, date.day,
                prayerAlertSettings.qiyamHour, prayerAlertSettings.qiyamMinute)
            : tz.TZDateTime(timezone, date.year, date.month, date.day,
                prayerAlertSettings.qiyamHour, prayerAlertSettings.qiyamMinute);
        prayers.add(('قيام الليل', 'Night prayer', time, false));
      }
      for (var index = 0; index < prayers.length; index++) {
        final prayer = prayers[index];
        if (!prayer.$3.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: day * 8 + index,
          title: arabic ? prayer.$1 : prayer.$2,
          body: arabic
              ? 'حان الآن موعد صلاة ${prayer.$1}'
              : 'It is time for ${prayer.$2}',
          scheduledDate: tz.TZDateTime.from(
              prayer.$3, deviceTimezone ? tz.local : timezone),
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              prayer.$4 ? 'adhan_cc0' : 'prayer_reminders_silent',
              prayer.$4 ? 'مواقيت الصلاة' : 'تذكير الصلاة',
              channelDescription: prayer.$4 ? 'تنبيه أذان قصير' : 'تذكير صامت',
              importance: Importance.max,
              priority: Priority.high,
              playSound: prayer.$4,
              sound: prayer.$4
                  ? const RawResourceAndroidNotificationSound('adhan_cc0')
                  : null,
            ),
            iOS: DarwinNotificationDetails(
                sound: prayer.$4 ? 'adhan_cc0.caf' : null,
                presentSound: prayer.$4),
          ),
          androidScheduleMode: _exactAllowed
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }
}

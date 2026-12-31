import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'adhan_plan.dart';
import 'prayer_alert_settings.dart';

/// What the phone currently allows, as shown in the adhan readiness check.
class AdhanStatus {
  const AdhanStatus({
    required this.notifications,
    required this.exactAlarms,
    required this.batteryUnrestricted,
    required this.alarmVolume,
    required this.playing,
    required this.hasQatami,
    required this.next,
  });

  final bool notifications, exactAlarms, batteryUnrestricted;
  final bool playing, hasQatami;

  /// From 0 (muted) to 1.
  final double alarmVolume;
  final DateTime? next;

  bool get ready => notifications && exactAlarms && alarmVolume > 0;
}

enum AlertSettingsPage { notifications, exactAlarms, battery, alarmVolume }

/// Delivers planned alerts: exact native alarms with a full adhan on Android,
/// local notifications on iOS.
class AdhanNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _channel = MethodChannel('islamy/adhan');
  static bool _initialized = false;

  @visibleForTesting
  static bool Function()? isAndroid;

  static bool get _android =>
      isAndroid?.call() ?? (!kIsWeb && Platform.isAndroid);
  static bool get _ios => isAndroid == null && !kIsWeb && Platform.isIOS;
  static bool get supportsFullAdhan => _android;

  static Future<void> initialize() async {
    if (_initialized || !(_android || _ios)) return;
    await _plugin.initialize(
        settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_islamy'),
      iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false),
    ));
    _initialized = true;
  }

  static Future<bool> requestAlertsPermission() async {
    if (!(_android || _ios)) return false;
    await initialize();
    if (_android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: false, sound: true) ??
        false;
  }

  /// Replaces everything scheduled before with [alerts].
  static Future<void> replaceAll(
      List<PlannedAlert> alerts, PrayerAlertSettings settings) async {
    if (_android) {
      await _channel.invokeMethod<void>('schedule', {
        'alerts': jsonEncode([for (final alert in alerts) alert.toJson()]),
        'voice': settings.voice.name,
        'ringInSilent': settings.ringInSilentMode,
      });
      return;
    }
    if (!_ios) return;
    await initialize();
    await _plugin.cancelAllPendingNotifications();
    for (final (index, alert) in soonestForIos(alerts).indexed) {
      await _plugin.zonedSchedule(
        id: index,
        title: alert.title,
        body: alert.body,
        scheduledDate: tz.TZDateTime.from(alert.time, tz.local),
        notificationDetails: NotificationDetails(
          iOS: DarwinNotificationDetails(
              sound: alert.adhan ? 'adhan_cc0.caf' : null,
              presentSound: alert.adhan,
              interruptionLevel: alert.adhan
                  ? InterruptionLevel.timeSensitive
                  : InterruptionLevel.active),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  /// Clears alerts left by versions that scheduled through the plugin, which
  /// would otherwise ring next to the native alarms.
  static Future<void> clearLegacyAndroidAlerts() async {
    if (!_android) return;
    await initialize();
    await _plugin.cancelAllPendingNotifications();
  }

  static Future<AdhanStatus?> status() async {
    if (!_android) return null;
    final raw = await _channel.invokeMapMethod<String, Object?>('status');
    if (raw == null) return null;
    final next = raw['next'] as int?;
    return AdhanStatus(
      notifications: raw['notifications'] == true,
      exactAlarms: raw['exact'] == true,
      batteryUnrestricted: raw['battery'] == true,
      alarmVolume: (raw['volume'] as num?)?.toDouble() ?? 1,
      playing: raw['playing'] == true,
      hasQatami: raw['qatami'] == true,
      next: next == null ? null : DateTime.fromMillisecondsSinceEpoch(next),
    );
  }

  static Future<void> preview(bool arabic, AdhanVoice voice) async {
    if (!_android) return;
    await _channel.invokeMethod<void>('preview', {
      'title': arabic ? 'تجربة صوت الأذان' : 'Adhan preview',
      'body': arabic ? 'اضغط إيقاف لإنهاء التجربة' : 'Tap stop to end',
      'voice': voice.name,
    });
  }

  static Future<void> stop() async {
    if (_android) await _channel.invokeMethod<void>('stop');
  }

  /// Rings through the real alarm path, so the user can lock the phone and
  /// see that the adhan arrives.
  static Future<void> ringIn(Duration delay, bool arabic) async {
    if (!_android) return;
    await _channel.invokeMethod<void>('test', {
      'seconds': delay.inSeconds,
      'title': arabic ? 'تجربة الأذان' : 'Adhan test',
      'body': arabic
          ? 'وصل المنبّه في موعده، الأذان جاهز'
          : 'The alarm arrived on time, your adhan is ready',
    });
  }

  static Future<void> openSettings(AlertSettingsPage page) async {
    if (!_android) return;
    await _channel.invokeMethod<void>('open', {'page': page.name});
  }
}

import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/prayer/adhan_notifications.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  final gaza = AlertPlace(31.5017, 34.4668, tz.getLocation('Asia/Gaza'),
      deviceTimezone: false);
  // Friday.
  final now = DateTime.utc(2026, 12, 25, 0, 30);

  late PrayerAlertSettings settings;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = PrayerAlertSettings();
    await settings.load();
  });

  List<PlannedAlert> plan({AlertPlace? place, bool arabic = true}) =>
      planAlerts(
        place: place,
        parameters: CalculationMethodParameters.egyptian(),
        settings: settings,
        arabic: arabic,
        now: now,
      );

  test('adhan keeps ringing for weeks without opening the app', () async {
    await settings.setDailyAdhan(true);
    final alerts = plan(place: gaza);
    expect(alerts.where((alert) => alert.adhan).length, 5 * alertPlanDays);
    expect(alertPlanDays, greaterThanOrEqualTo(30));
    for (var i = 1; i < alerts.length; i++) {
      expect(alerts[i].time.isBefore(alerts[i - 1].time), isFalse);
    }
    expect(alerts.first.title, contains('الفجر'));
  });

  test('each prayer can be silenced on its own', () async {
    await settings.setDailyAdhan(true);
    await settings.setPrayerEnabled(PrayerSlot.fajr, false);
    final alerts = plan(place: gaza, arabic: false);
    expect(alerts.length, 4 * alertPlanDays);
    expect(alerts.any((alert) => alert.title.contains('Fajr')), isFalse);

    final reopened = PrayerAlertSettings();
    await reopened.load();
    expect(reopened.isPrayerEnabled(PrayerSlot.fajr), isFalse);
    expect(reopened.isPrayerEnabled(PrayerSlot.isha), isTrue);
  });

  test('a pre-prayer reminder is silent and lands before its adhan', () async {
    await settings.setDailyAdhan(true);
    await settings.setPreReminder(10);
    final alerts = plan(place: gaza);
    final reminder = alerts.first;
    final adhan = alerts.firstWhere((alert) => alert.adhan);
    expect(reminder.adhan, isFalse);
    expect(adhan.time.difference(reminder.time), const Duration(minutes: 10));
  });

  test('the pre-prayer reminder counts minutes in correct Arabic', () async {
    await settings.setDailyAdhan(true);
    String body() => plan(place: gaza)
        .firstWhere((alert) => alert.kind == AlertKind.beforePrayer)
        .body;
    await settings.setPreReminder(5);
    expect(body(), contains('5 دقائق'));
    await settings.setPreReminder(15);
    expect(body(), contains('15 دقيقة'));
  });

  test('azkar and Friday reminders work before a city is chosen', () async {
    await settings.setMorningAzkar(true);
    await settings.setEveningAzkar(true);
    await settings.setFridayKahf(true);
    final alerts = plan();
    expect(alerts.where((a) => a.kind == AlertKind.morningAzkar).length,
        greaterThanOrEqualTo(alertPlanDays - 1));
    final fridays = alerts.where((a) => a.kind == AlertKind.kahf);
    expect(fridays, isNotEmpty);
    expect(fridays.every((a) => a.time.toLocal().weekday == DateTime.friday),
        isTrue);
    expect(alerts.any((alert) => alert.adhan), isFalse);
  });

  test('evening azkar follow Asr of the chosen city', () async {
    await settings.setEveningAzkar(true);
    final alert =
        plan(place: gaza).firstWhere((a) => a.kind == AlertKind.eveningAzkar);
    final asr = PrayerTimes(
      coordinates: const Coordinates(31.5017, 34.4668),
      date: tz.TZDateTime(tz.getLocation('Asia/Gaza'), 2026, 12, 25),
      calculationParameters: CalculationMethodParameters.egyptian(),
    ).asr;
    expect(alert.time.isAtSameMomentAs(asr.add(const Duration(minutes: 30))),
        isTrue);
  });

  test('Android always receives the whole plan as exact alarms', () async {
    // Regression: exact scheduling used to depend on a flag that was lost each
    // time the app restarted, which left every adhan up to an hour late.
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('islamy/adhan'),
            (call) async {
      calls.add(call);
      return null;
    });
    AdhanNotifications.isAndroid = () => true;
    addTearDown(() => AdhanNotifications.isAndroid = null);
    await settings.setDailyAdhan(true);
    await AdhanNotifications.replaceAll(plan(place: gaza), settings);
    final schedule = calls.singleWhere((call) => call.method == 'schedule');
    final arguments = schedule.arguments as Map<Object?, Object?>;
    final sent = jsonDecode(arguments['alerts']! as String) as List<dynamic>;
    expect(sent.length, 5 * alertPlanDays);
    expect((sent.first as Map)['adhan'], isTrue);
    expect(arguments['voice'], 'qatami');
  });

  test('iOS keeps the soonest alerts inside its pending limit', () async {
    await settings.setDailyAdhan(true);
    await settings.setPreReminder(15);
    final alerts = plan(place: gaza);
    final limited = soonestForIos(alerts);
    expect(limited.length, lessThanOrEqualTo(60));
    expect(limited.first, alerts.first);
  });
}

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/hijri/hijri_day.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    hijriSettings.offset = 0;
    twelveHourClock = false;
  });

  group('Hijri dates', () {
    test('round trip through a whole year', () {
      for (var i = 0; i < 400; i++) {
        final date = DateTime(2026, 12, 1 + i);
        expect(HijriDay.of(date).gregorian, date);
      }
    });

    test('the local sighting moves dates both ways', () {
      final date = DateTime(2026, 12, 24);
      expect(HijriDay.of(date), const HijriDay(1448, 7, 15));
      hijriSettings.offset = -1;
      expect(HijriDay.of(date), const HijriDay(1448, 7, 14));
      expect(HijriDay.of(date).gregorian, date);
    });

    test('Ramadan 1448 is counted down to', () {
      final start = HijriOccasion.ramadan.nextFrom(DateTime(2026, 12, 31));
      expect(HijriDay.of(start), const HijriDay(1448, 9, 1));
      expect(start.year, 2027);
      expect(start.month, 2);
      final after =
          HijriOccasion.ramadan.nextFrom(start.add(const Duration(days: 40)));
      expect(HijriDay.of(after).year, 1449);
    });
  });

  group('fasting', () {
    test('never recommended on Eid, the days after it, or in Ramadan', () {
      for (var i = 0; i < 720; i++) {
        final date = DateTime(2026, 12, 1 + i);
        final hijri = HijriDay.of(date);
        if (hijri.fastingForbidden || hijri.isRamadan) {
          expect(voluntaryFast(date, true), isNull, reason: '$date');
        }
      }
    });

    test('Arafah, Ashura, white days and weekdays', () {
      String? on(int month, int day) =>
          voluntaryFast(HijriDay(1448, month, day).gregorian, true);
      expect(on(12, 9), 'يوم عرفة');
      expect(on(1, 10), 'عاشوراء');
      expect(on(7, 14), 'الأيام البيض');
      expect(on(12, 13), isNull);
      // Monday 4 January 2027.
      expect(voluntaryFast(DateTime(2027, 1, 4), false), 'Monday');
      expect(voluntaryFast(DateTime(2027, 1, 5), false), isNull);
    });

    test('reminders arrive the evening before, suhoor only in Ramadan',
        () async {
      final settings = PrayerAlertSettings();
      await settings.load();
      await settings.setFasting(true);
      await settings.setSuhoor(true);
      final alerts = planAlerts(
        place: AlertPlace(31.5017, 34.4668, tz.getLocation('Asia/Gaza'),
            deviceTimezone: false),
        parameters: CalculationMethodParameters.egyptian(),
        settings: settings,
        arabic: true,
        now: DateTime.utc(2027, 1, 25, 6),
      );
      final suhoor = alerts.where((a) => a.kind == AlertKind.suhoor).toList();
      final fasting = alerts.where((a) => a.kind == AlertKind.fasting).toList();
      expect(suhoor, isNotEmpty);
      expect(suhoor.every((a) => HijriDay.of(a.time).isRamadan), isTrue);
      expect(suhoor.any((a) => a.adhan), isFalse);
      expect(fasting, isNotEmpty);
      for (final alert in fasting) {
        final day = tz.TZDateTime.from(alert.time, tz.getLocation('Asia/Gaza'));
        expect(day.hour, 20);
        expect(voluntaryFast(DateTime(day.year, day.month, day.day + 1), true),
            isNotNull);
      }
    });
  });

  group('calculation options', () {
    late PrayerService service;
    setUp(() async {
      service = PrayerService();
      await service.chooseCity(0);
    });
    tearDown(() => service.dispose());
    DateTime time(String name) =>
        service.schedule!.entries.firstWhere((entry) => entry.en == name).time;

    test('Hanafi Asr is later and the rest does not move', () async {
      final asr = time('Asr'), isha = time('Isha');
      await service.setHanafiAsr(true);
      expect(time('Asr').isAfter(asr), isTrue);
      expect(time('Isha'), isha);
    });

    test('mosque minutes move one prayer and survive a restart', () async {
      final maghrib = time('Maghrib'), fajr = time('Fajr');
      await service.setMinutes(PrayerSlot.maghrib, 3);
      expect(time('Maghrib').difference(maghrib).inMinutes, 3);
      expect(time('Fajr'), fajr);
      final reopened = PrayerService();
      await reopened.initialize();
      expect(reopened.minutesFor(PrayerSlot.maghrib), 3);
      reopened.dispose();
    });

    test('every method gives five prayers in order', () async {
      for (final method in PrayerCalculationMethod.values) {
        await service.chooseCalculationMethod(method);
        final times =
            service.schedule!.entries.map((entry) => entry.time).toList();
        for (var i = 1; i < times.length; i++) {
          expect(times[i].isAfter(times[i - 1]), isTrue, reason: method.name);
        }
      }
    });

    test('Umm al-Qura Isha is two hours after Maghrib in Ramadan', () {
      final umm = CalculationMethodParameters.ummAlQura();
      expect(
          parametersOn(umm, const HijriDay(1448, 9, 5).gregorian).ishaInterval,
          120);
      expect(
          parametersOn(umm, const HijriDay(1448, 8, 5).gregorian).ishaInterval,
          90);
    });

    test('far north keeps a usable night in June', () {
      final times = PrayerTimes(
          coordinates: Coordinates(59.33, 18.07),
          date: DateTime(2027, 6, 21),
          calculationParameters: service.parametersAt(59.33));
      expect(times.isha.isAfter(times.maghrib), isTrue);
      expect(times.fajr.isBefore(times.sunrise), isTrue);
    });

    test('the 12-hour clock', () {
      expect(clockText(16, 5), '16:05');
      twelveHourClock = true;
      expect(clockText(16, 5), startsWith('4:05 '));
      expect(clockText(0, 30), startsWith('12:30 '));
      expect(clockText(12, 0), startsWith('12:00 '));
    });
  });
}

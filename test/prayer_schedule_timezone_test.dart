import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('manual city rolls over at the city midnight', () {
    tzdata.initializeTimeZones();
    final city = tz.getLocation('America/Los_Angeles');
    final firstPrayer = tz.TZDateTime(city, 2026, 1, 1, 5).toUtc();
    final schedule = PrayerSchedule(
      [PrayerEntry('الفجر', 'Fajr', firstPrayer)],
      'لوس أنجلوس',
      'Los Angeles',
      city,
      false,
      firstPrayer.add(const Duration(days: 1)),
    );

    expect(schedule.isForDate(DateTime.utc(2026, 1, 2, 7, 59)), isTrue);
    expect(schedule.isForDate(DateTime.utc(2026, 1, 2, 8)), isFalse);
  });

  test('next prayer changes at the prayer boundary', () {
    tzdata.initializeTimeZones();
    final zone = tz.getLocation('Asia/Jerusalem');
    final schedule = PrayerSchedule(
      [
        PrayerEntry('الفجر', 'Fajr', DateTime.utc(2026, 1, 1, 4)),
        PrayerEntry('الشروق', 'Sunrise', DateTime.utc(2026, 1, 1, 5),
            adhan: false),
        PrayerEntry('الظهر', 'Dhuhr', DateTime.utc(2026, 1, 1, 10)),
      ],
      'القدس',
      'Jerusalem',
      zone,
      false,
      DateTime.utc(2026, 1, 2, 4),
    );
    expect(schedule.nextAt(DateTime.utc(2026, 1, 1, 3, 59)).en, 'Fajr');
    expect(schedule.nextAt(DateTime.utc(2026, 1, 1, 4)).en, 'Dhuhr');
    expect(schedule.nextAt(DateTime.utc(2026, 1, 1, 10)).time,
        DateTime.utc(2026, 1, 2, 4));
    expect(
        schedule.isTomorrow(
            DateTime.utc(2026, 1, 2, 4), DateTime.utc(2026, 1, 1, 21)),
        isTrue);
    expect(
        schedule.isTomorrow(
            DateTime.utc(2026, 1, 3, 4), DateTime.utc(2026, 1, 1, 21)),
        isFalse);
  });

  testWidgets('prayer service notifies at the next prayer transition',
      (tester) async {
    tzdata.initializeTimeZones();
    final zone = tz.getLocation('Etc/UTC');
    var now = DateTime.utc(2026, 1, 1, 3, 59);
    final service = PrayerService(now: () => now);
    service.schedule = PrayerSchedule(
      [
        PrayerEntry('الفجر', 'Fajr', DateTime.utc(2026, 1, 1, 4)),
        PrayerEntry('الظهر', 'Dhuhr', DateTime.utc(2026, 1, 1, 10)),
      ],
      'القدس',
      'Jerusalem',
      zone,
      false,
      DateTime.utc(2026, 1, 2, 4),
    );
    var updates = 0;
    service.addListener(() => updates++);
    await tester.pump(const Duration(minutes: 1));
    expect(updates, 1);
    now = DateTime.utc(2026, 1, 1, 4);
    await tester.pump(const Duration(minutes: 1));
    expect(updates, 2);
    now = DateTime.utc(2026, 1, 1, 4, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(updates, 2);
    service.dispose();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/home/presentation/widgets/day_arc.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();
  PrayerSchedule schedule() => PrayerSchedule(
        [
          PrayerEntry('الفجر', 'Fajr', DateTime(2026, 12, 23, 5, 9)),
          PrayerEntry('الشروق', 'Sunrise', DateTime(2026, 12, 23, 6, 36),
              adhan: false),
          PrayerEntry('الظهر', 'Dhuhr', DateTime(2026, 12, 23, 11, 38)),
          PrayerEntry('العصر', 'Asr', DateTime(2026, 12, 23, 14, 22)),
          PrayerEntry('المغرب', 'Maghrib', DateTime(2026, 12, 23, 16, 40)),
          PrayerEntry('العشاء', 'Isha', DateTime(2026, 12, 23, 18, 2)),
        ],
        'غزة',
        'Gaza',
        tz.local,
        true,
        DateTime(2026, 12, 24, 5, 9),
      );

  test('the wait is written the way it is spoken', () {
    expect(remainingText(const Duration(hours: 1, minutes: 24), true),
        'بعد ساعة و24 دقيقة');
    expect(remainingText(const Duration(hours: 2, minutes: 2), true),
        'بعد ساعتين ودقيقتين');
    expect(remainingText(const Duration(minutes: 5), true), 'بعد 5 دقائق');
    expect(remainingText(Duration.zero, true), 'الآن');
    expect(remainingText(const Duration(hours: 3), false), 'in 3 h');
  });

  test('the sky follows the prayers', () {
    DayPhase at(int hour, int minute) =>
        DayPhase.at(schedule(), DateTime(2026, 12, 23, hour, minute));
    expect(at(4, 0), DayPhase.night);
    expect(at(5, 30), DayPhase.dawn);
    expect(at(12, 0), DayPhase.day);
    expect(at(15, 0), DayPhase.goldenHour);
    expect(at(17, 0), DayPhase.dusk);
    expect(at(20, 0), DayPhase.night);
  });

  testWidgets('the day arc in Arabic', (tester) async {
    final avenir = FontLoader('Avenir')
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Medium.otf'))
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Heavy.otf'));
    final amiri = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf'));
    await Future.wait([avenir.load(), amiri.load()]);
    tester.view.physicalSize = const Size(393, 1240);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme
              .apply(fontFamily: 'Avenir', fontFamilyFallback: ['Amiri'])),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: ListView(padding: const EdgeInsets.all(18), children: [
            for (final time in [
              DateTime(2026, 12, 23, 8, 40),
              DateTime(2026, 12, 23, 15, 16),
              DateTime(2026, 12, 23, 20, 5),
            ]) ...[
              DayArc(
                  schedule: schedule(),
                  arabic: true,
                  now: () => time,
                  onTap: () {}),
              const SizedBox(height: 14),
            ],
          ]),
        ),
      ),
    ));
    expect(find.text('بعد ساعة و24 دقيقة'), findsOneWidget);
    await expectLater(
        find.byType(ListView), matchesGoldenFile('goldens/day_arc.png'));
  }, tags: 'golden');
}

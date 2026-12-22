import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/features/prayer/presentation/pages/prayer_times_page.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  testWidgets('prayer times fit a small iPhone at large text sizes',
      (tester) async {
    tzdata.initializeTimeZones();
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    prayerService.schedule = PrayerSchedule(
      [
        PrayerEntry('الفجر', 'Fajr', now.add(const Duration(hours: 1))),
        PrayerEntry('الشروق', 'Sunrise', now.add(const Duration(hours: 2)),
            adhan: false),
        PrayerEntry('الظهر', 'Dhuhr', now.add(const Duration(hours: 5))),
        PrayerEntry('العصر', 'Asr', now.add(const Duration(hours: 8))),
        PrayerEntry('المغرب', 'Maghrib', now.add(const Duration(hours: 11))),
        PrayerEntry('العشاء', 'Isha', now.add(const Duration(hours: 13))),
      ],
      'القدس',
      'Jerusalem',
      tz.getLocation('Asia/Jerusalem'),
      true,
      now.add(const Duration(days: 1)),
    );

    await tester.pumpWidget(GetMaterialApp(
      locale: const Locale('ar'),
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(3)),
        child: const PrayerTimesPage(),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    prayerService.schedule = null;
    prayerService.dispose();
  });
}

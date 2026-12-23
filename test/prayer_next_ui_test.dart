import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/prayer/presentation/pages/prayer_times_page.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  testWidgets('prayer page identifies tomorrow Fajr after the last prayer',
      (tester) async {
    final avenir = FontLoader('Avenir')
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Medium.otf'))
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Heavy.otf'));
    final cupertino = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf'));
    final material = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait([avenir.load(), material.load(), cupertino.load()]);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final now = DateTime(2026, 11, 17, 22);
    prayerService.schedule = PrayerSchedule(
      [
        PrayerEntry('الفجر', 'Fajr', DateTime(2026, 11, 17, 5)),
        PrayerEntry('الشروق', 'Sunrise', DateTime(2026, 11, 17, 6),
            adhan: false),
        PrayerEntry('الظهر', 'Dhuhr', DateTime(2026, 11, 17, 12)),
        PrayerEntry('العصر', 'Asr', DateTime(2026, 11, 17, 15)),
        PrayerEntry('المغرب', 'Maghrib', DateTime(2026, 11, 17, 18)),
        PrayerEntry('العشاء', 'Isha', DateTime(2026, 11, 17, 20)),
      ],
      'مدينة الاختبار',
      'Test City',
      tz.local,
      true,
      DateTime(now.year, now.month, now.day + 1, 5),
    );

    await tester.pumpWidget(GetMaterialApp(
      locale: const Locale('en'),
      theme: AppTheme.light.copyWith(
        platform: TargetPlatform.iOS,
        textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Avenir'),
        primaryTextTheme:
            AppTheme.light.primaryTextTheme.apply(fontFamily: 'Avenir'),
      ),
      home: PrayerTimesPage(now: () => now),
    ));
    await tester.pump();
    expect(find.text('Next prayer'), findsOneWidget);
    expect(find.text('Fajr  05:00'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(PrayerTimesPage),
        matchesGoldenFile('goldens/ios_prayer_schedule.png'));

    prayerService.schedule = null;
    prayerService.dispose();
    Get.reset();
    debugDefaultTargetPlatformOverride = null;
  }, tags: 'golden');
}

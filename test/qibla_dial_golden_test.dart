import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/qiblahCompass/domain/qibla.dart';
import 'package:islamy/features/qiblahCompass/presentation/pages/q_new.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();
  // Created here so its clock does not belong to a single test.
  prayerService.place = null;

  Future<void> compass(
      WidgetTester tester, ThemeData theme, String name) async {
    final avenir = FontLoader('Avenir')
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Medium.otf'))
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Heavy.otf'));
    final amiri = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait([avenir.load(), amiri.load(), icons.load()]);
    tester.view.physicalSize = const Size(393, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    prayerService.place = AlertPlace(
        31.7683, 35.2137, tz.getLocation('Asia/Jerusalem'),
        deviceTimezone: false);
    addTearDown(() {
      prayerService.place = null;
      Get.reset();
    });
    await tester.pumpWidget(GetMaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        theme: theme.copyWith(
            textTheme: theme.textTheme
                .apply(fontFamily: 'Avenir', fontFamilyFallback: ['Amiri'])),
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home:
            QiblaScreen(headings: (_, __) => Stream.value(const Heading(5)))));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(QiblaScreen), matchesGoldenFile('goldens/$name.png'));
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('the Arabic compass, light',
      (tester) => compass(tester, AppTheme.light, 'qibla_light'),
      tags: 'golden');
  testWidgets('the Arabic compass, dark',
      (tester) => compass(tester, AppTheme.dark, 'qibla_dark'),
      tags: 'golden');
}

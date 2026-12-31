import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/calendar/hijri_calendar_page.dart';
import 'package:islamy/features/prayer/presentation/pages/calculation_page.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/latin_font.dart';

void main() {
  prayerService.place = null;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, Widget page,
      {ThemeData? theme,
      String language = 'ar',
      Size size = const Size(393, 1150),
      double scale = 1}) async {
    final amiri = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await tester.runAsync(
        () => Future.wait([latinFont().load(), amiri.load(), icons.load()]));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(Get.reset);
    final base = theme ?? AppTheme.light;
    await tester.pumpWidget(GetMaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(language),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: base.copyWith(
            textTheme: base.textTheme
                .apply(fontFamily: 'Roboto', fontFamilyFallback: ['Amiri'])),
        home: page));
    await tester.pumpAndSettle();
  }

  HijriCalendarPage calendar() =>
      HijriCalendarPage(now: () => DateTime(2026, 12, 31, 10));

  testWidgets('Hijri calendar moves between months', (tester) async {
    await open(tester, calendar());
    expect(find.text('رجب 1448'), findsOneWidget);
    await tester.tap(find.byTooltip('الشهر التالي'));
    await tester.pumpAndSettle();
    expect(find.text('شعبان 1448'), findsOneWidget);
    await tester.tap(find.text('أول رمضان'));
    await tester.pumpAndSettle();
    expect(find.text('رمضان 1448'), findsOneWidget);
  });

  testWidgets('verse search opens from the mushaf tab', (tester) async {
    await open(tester, const QuranPage());
    for (var i = 0; i < 20 && find.byType(TextField).evaluate().isEmpty; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    await tester.enterText(find.byType(TextField), 'إياك نعبد');
    for (var i = 0; i < 80 && find.text('الآيات: 1').evaluate().isEmpty; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    expect(find.text('الآيات: 1'), findsOneWidget);
    expect(find.textContaining('الآية 5، صفحة 1'), findsOneWidget);
  });

  testWidgets('the page number opens any page and bookmarks it',
      (tester) async {
    await open(tester, const MushafReader(initialPage: 1));
    await tester.tap(find.text('1 / 604'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '900');
    await tester.pump();
    expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'انتقال'))
            .onPressed,
        isNull);
    await tester.enterText(find.byType(TextField), '٢٩٣');
    await tester.pump();
    await tester.tap(find.text('انتقال'));
    await tester.pumpAndSettle();
    expect(find.text('293 / 604'), findsOneWidget);
    await tester.tap(find.byTooltip('حفظ علامة هنا'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('حذف العلامة'), findsOneWidget);
  });

  for (final language in ['ar', 'en']) {
    testWidgets('large text fits a small phone ($language)', (tester) async {
      for (final page in [calendar(), const CalculationPage()]) {
        await open(tester, page,
            language: language, size: const Size(320, 640), scale: 2);
        final list = find.byType(Scrollable).first;
        for (var i = 0; i < 6; i++) {
          await tester.drag(list, const Offset(0, -500));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final (name, page, dark) in [
    ('hijri_calendar', calendar(), false),
    ('hijri_calendar_dark', calendar(), true),
    ('calculation', const CalculationPage(), false),
  ]) {
    testWidgets(name, (tester) async {
      await open(tester, page, theme: dark ? AppTheme.dark : AppTheme.light);
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }, tags: 'golden');
  }
}

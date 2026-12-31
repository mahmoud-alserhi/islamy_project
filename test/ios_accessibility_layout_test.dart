import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/core/localization_app/app_localizations.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/features/azkar/presentation/pages/azkar_page.dart';
import 'package:islamy/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:islamy/features/profile/presentation/pages/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Arabic iPhone layout supports enlarged text', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    Get.put(BottomNavController());
    Get.put(HomeController());

    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) => GetMaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: const MainShell(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Home overflowed');

    for (final index in [1, 2, 3, 0]) {
      Get.find<BottomNavController>().onItemTapped(index);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Tab $index overflowed');
    }

    prayerService.dispose();
    Get.delete<HomeController>(force: true);
    Get.reset();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Arabic tasbeeh fits a small iPhone with enlarged text',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (_, child) => GetMaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: TasbeehPage(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('إضافة تسبيحة'), findsOneWidget);
    final firstChip = find.byWidgetPredicate((widget) =>
        widget is Semantics && widget.properties.label == 'سُبْحَانَ اللَّه');
    expect(firstChip, findsOneWidget);
    expect(tester.widget<Semantics>(firstChip).properties.selected, isTrue);
    final firstTapTarget = find.descendant(
        of: firstChip, matching: find.byType(AnimatedContainer));
    expect(tester.getSize(firstTapTarget).height, greaterThanOrEqualTo(44));
    final secondChip = find.byWidgetPredicate((widget) =>
        widget is Semantics && widget.properties.label == 'الْحَمْدُ لِلَّه');
    await tester.tap(secondChip);
    await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(secondChip).properties.selected, isTrue);
    Get.reset();
  });

  testWidgets('Arabic azkar list fits a small iPhone with enlarged text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: AzkarPage(),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    Get.reset();
  });

  testWidgets('iPhone privacy details fit enlarged text', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(GetMaterialApp(
      locale: const Locale('ar'),
      theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
      home: const PrivacyPage(),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('تحليلات استخدام التطبيق'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
    Get.reset();
  });
}

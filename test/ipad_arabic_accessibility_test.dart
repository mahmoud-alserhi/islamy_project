import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/core/localization_app/app_localizations.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Arabic iPad portrait supports enlarged text', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(768, 1024);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    Get.put(BottomNavController());
    Get.put(HomeController(now: () => DateTime(2026, 11, 17, 9)));

    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (_, child) => GetMaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: const MainShell(),
      ),
    ));
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'Arabic home overflowed');

    for (final index in [1, 2, 3, 0]) {
      Get.find<BottomNavController>().onItemTapped(index);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull,
          reason: 'Arabic iPad tab $index overflowed');
    }

    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (_, child) => GetMaterialApp(
        locale: const Locale('ar'),
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: TasbeehPage(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Tasbeeh overflowed');
    final ring = find.byType(CircularProgressIndicator);
    expect(ring, findsOneWidget);
    expect(tester.getSize(ring).width,
        allOf(greaterThan(200), lessThanOrEqualTo(320)));

    prayerService.dispose();
    Get.delete<HomeController>(force: true);
    Get.reset();
    debugDefaultTargetPlatformOverride = null;
  });
}

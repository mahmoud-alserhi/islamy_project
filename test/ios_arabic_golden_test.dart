import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/core/localization_app/app_localizations.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/features/home/presentation/pages/home_page.dart';
import 'package:islamy/features/prayer/presentation/pages/prayer_times_page.dart';
import 'package:islamy/features/profile/presentation/pages/profile_page.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Arabic iPhone home and more keep an RTL hierarchy',
      (tester) async {
    final amiri = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf'));
    final cupertino = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf'));
    final material = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait([amiri.load(), cupertino.load(), material.load()]);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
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
        theme: AppTheme.light.copyWith(
          platform: TargetPlatform.iOS,
          textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Amiri'),
          primaryTextTheme:
              AppTheme.light.primaryTextTheme.apply(fontFamily: 'Amiri'),
        ),
        builder: (context, child) => CupertinoTheme(
          data: const CupertinoThemeData(
            textTheme: CupertinoTextThemeData(
              tabLabelTextStyle: TextStyle(fontFamily: 'Amiri', fontSize: 10),
            ),
          ),
          child: child!,
        ),
        home: const MainShell(),
      ),
    ));
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/images/logoApp.png'),
          tester.element(find.byType(HomePage)));
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(HomePage),
        matchesGoldenFile('goldens/ios_arabic_home.png'));

    Get.find<BottomNavController>().onItemTapped(1);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(QuranPage),
        matchesGoldenFile('goldens/ios_arabic_mushaf_index.png'));

    Get.find<BottomNavController>().onItemTapped(2);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(PrayerTimesPage),
        matchesGoldenFile('goldens/ios_arabic_prayer.png'));

    Get.find<BottomNavController>().onItemTapped(3);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(ProfilePage),
        matchesGoldenFile('goldens/ios_arabic_more.png'));
    debugDefaultTargetPlatformOverride = null;
    prayerService.dispose();
    Get.delete<HomeController>(force: true);
    Get.reset();
  }, tags: 'golden');
}

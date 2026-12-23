import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/features/home/presentation/pages/home_page.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';
import 'package:islamy/features/prayer/presentation/pages/prayer_times_page.dart';
import 'package:islamy/features/profile/presentation/pages/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('iPhone sized home layout', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final avenir = FontLoader('Avenir')
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Medium.otf'))
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Heavy.otf'));
    final amiri = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf'));
    final cupertinoIcons = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf'));
    final materialIcons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait([
      avenir.load(),
      amiri.load(),
      cupertinoIcons.load(),
      materialIcons.load(),
    ]);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.put(BottomNavController());
    Get.put(HomeController(now: () => DateTime(2026, 11, 17, 9)));
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) => GetMaterialApp(
        theme: AppTheme.light.copyWith(
          platform: TargetPlatform.iOS,
          textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Avenir'),
          primaryTextTheme:
              AppTheme.light.primaryTextTheme.apply(fontFamily: 'Avenir'),
        ),
        builder: (context, child) => CupertinoTheme(
          data: const CupertinoThemeData(
            textTheme: CupertinoTextThemeData(
              tabLabelTextStyle: TextStyle(fontFamily: 'Avenir', fontSize: 10),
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
    expect(find.text('Explore'), findsOneWidget);
    await expectLater(
        find.byType(HomePage), matchesGoldenFile('goldens/ios_home.png'));
    Get.find<BottomNavController>().onItemTapped(2);
    await tester.pump();
    await expectLater(find.byType(PrayerTimesPage),
        matchesGoldenFile('goldens/ios_prayer.png'));
    Get.find<BottomNavController>().onItemTapped(3);
    await tester.pump();
    await expectLater(
        find.byType(ProfilePage), matchesGoldenFile('goldens/ios_more.png'));
    Get.to(() => const MushafReader(initialPage: 1));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await precacheImage(
          const AssetImage('assets/data/quran/opening_pages/1.png'),
          tester.element(find.byType(MushafReader)));
    });
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
        find.byType(MushafReader), matchesGoldenFile('goldens/ios_mushaf.png'));
    tester
        .widget<PageView>(find.byType(PageView).last)
        .controller!
        .jumpToPage(2);
    await tester.pumpAndSettle();
    expect(find.text('3 / 604'), findsOneWidget);
    await tester.runAsync(() async {
      await precacheImage(
          const AssetImage('assets/data/quran/page_images_kfgqpc/3.png'),
          tester.element(find.byType(MushafReader)));
    });
    await tester.pump(const Duration(seconds: 1));
    await expectLater(find.byType(MushafReader),
        matchesGoldenFile('goldens/ios_mushaf_body.png'));
    debugDefaultTargetPlatformOverride = null;
    prayerService.dispose();
    Get.delete<HomeController>(force: true);
    Get.reset();
  }, tags: 'golden');
}

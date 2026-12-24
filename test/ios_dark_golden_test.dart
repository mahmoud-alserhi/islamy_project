import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/features/home/presentation/pages/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('iPhone home keeps contrast in dark mode', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final fonts = [
      FontLoader('Amiri')
        ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf')),
      FontLoader('Avenir')
        ..addFont(rootBundle.load('assets/font/AvenirLTStd-Medium.otf'))
        ..addFont(rootBundle.load('assets/font/AvenirLTStd-Heavy.otf')),
      FontLoader('packages/cupertino_icons/CupertinoIcons')
        ..addFont(rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf')),
      FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')),
    ];
    await Future.wait(fonts.map((font) => font.load()));
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    Get.put(BottomNavController());
    Get.put(HomeController(now: () => DateTime(2026, 11, 17, 9)));

    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (_, child) => GetMaterialApp(
        theme: AppTheme.dark.copyWith(
          platform: TargetPlatform.iOS,
          textTheme: AppTheme.dark.textTheme.apply(fontFamily: 'Avenir'),
          primaryTextTheme:
              AppTheme.dark.primaryTextTheme.apply(fontFamily: 'Avenir'),
        ),
        builder: (context, child) => CupertinoTheme(
          data: const CupertinoThemeData(
            brightness: Brightness.dark,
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
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(HomePage),
        matchesGoldenFile('goldens/ios_home_dark.png'));
    debugDefaultTargetPlatformOverride = null;
    prayerService.dispose();
    Get.delete<HomeController>(force: true);
    Get.reset();
  }, tags: 'golden');
}

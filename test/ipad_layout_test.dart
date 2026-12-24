import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/bottom_navigation.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('iPad landscape keeps primary lists readable', (tester) async {
    await (FontLoader('Amiri')
          ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf')))
        .load();
    final avenir = FontLoader('Avenir')
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Medium.otf'))
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Heavy.otf'));
    final cupertino = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf'));
    final material = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait([avenir.load(), cupertino.load(), material.load()]);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(1024, 768);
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
        theme: AppTheme.light.copyWith(
          platform: TargetPlatform.iOS,
          textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Avenir'),
          primaryTextTheme:
              AppTheme.light.primaryTextTheme.apply(fontFamily: 'Avenir'),
        ),
        home: const MainShell(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/images/logoApp.png'),
          tester.element(find.byType(MainShell)));
    });
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(CustomBottomNavigationBar), findsNothing);
    await expectLater(
        find.byType(MainShell), matchesGoldenFile('goldens/ipad_sidebar.png'));

    for (final index in [0, 1, 3]) {
      Get.find<BottomNavController>().onItemTapped(index);
      await tester.pumpAndSettle();
      final currentList = find.descendant(
        of: find.byType(ReadableContent).last,
        matching: find.byType(ListView),
      );
      expect(currentList, findsOneWidget);
      expect(tester.getSize(currentList).width, lessThanOrEqualTo(680));
      expect(tester.takeException(), isNull);
    }

    Get.find<BottomNavController>().onItemTapped(2);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
    prayerService.dispose();
    Get.delete<HomeController>(force: true);
    Get.reset();
  }, tags: 'golden');
}

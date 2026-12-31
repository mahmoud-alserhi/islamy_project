import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';
import 'package:islamy/core/prayer/prayer_service.dart';

void main() {
  testWidgets('switching tabs keeps the Quran section mounted', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.put(BottomNavController());
    Get.put(HomeController());
    await tester.pumpWidget(GetMaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: const MainShell()));
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    final navigation = Get.find<BottomNavController>();
    navigation.onItemTapped(1);
    await tester.pump();
    final quranState = tester.state(find.byType(QuranPage));
    navigation.onItemTapped(2);
    await tester.pump();
    navigation.onItemTapped(1);
    await tester.pump();
    expect(tester.state(find.byType(QuranPage)), same(quranState));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);
    prayerService.dispose();
    Get.delete<HomeController>(force: true);
    Get.reset();
  });
}

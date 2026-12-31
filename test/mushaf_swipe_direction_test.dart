import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('mushaf advances with a rightward swipe', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      home: MushafReader(initialPage: 2),
    ));
    await tester.pumpAndSettle();
    expect(find.text('2 / 604'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(find.text('3 / 604'), findsOneWidget);
    Get.reset();
  });

  testWidgets('continue reading updates after returning from the mushaf',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'mushaf_last_page': 1});

    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      home: QuranPage(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Page 1'), findsOneWidget);

    await tester.tap(find.text('Continue reading'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 604'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(300, 0));
    await tester.pumpAndSettle();
    Get.back();
    await tester.pumpAndSettle();
    expect(find.text('Page 2'), findsOneWidget);
    Get.reset();
  });

  testWidgets('opening a mushaf page saves it before any swipe',
      (tester) async {
    SharedPreferences.setMockInitialValues({'mushaf_last_page': 1});
    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      home: MushafReader(initialPage: 10),
    ));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('mushaf_last_page'), 10);
    Get.reset();
  });
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/themes/app_theme.dart';
import 'package:islamy/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('tasbeeh remains usable on iPhone with enlarged text',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: TasbeehPage(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Tap the ring to count'), findsOneWidget);
    expect(tester.takeException(), isNull);
    Get.reset();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('iPad tasbeeh keeps a focused reading width', (tester) async {
    final avenir = FontLoader('Avenir')
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Medium.otf'))
      ..addFont(rootBundle.load('assets/font/AvenirLTStd-Heavy.otf'));
    final amiri = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/font/Amiri-Regular.ttf'));
    final cupertino = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf'));
    final material = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait([avenir.load(), amiri.load(), material.load(), cupertino.load()]);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.light.copyWith(
        platform: TargetPlatform.iOS,
        textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Avenir'),
        primaryTextTheme:
            AppTheme.light.primaryTextTheme.apply(fontFamily: 'Avenir'),
      ),
      home: TasbeehPage(),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
        find.byType(TasbeehPage), matchesGoldenFile('goldens/ipad_tasbeeh.png'));
    Get.reset();
    debugDefaultTargetPlatformOverride = null;
  }, tags: 'golden');
}

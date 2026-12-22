import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/features/prayer/presentation/pages/prayer_widget_settings_page.dart';

void main() {
  testWidgets('widget options show an unavailable state when storage fails',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('islamy/unlock_reminder');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      home: PrayerWidgetSettingsPage(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Widget options are unavailable on this device.'),
        findsOneWidget);
    expect(find.text('Battery level'), findsNothing);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}

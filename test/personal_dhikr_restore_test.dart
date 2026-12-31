import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/features/azkar/presentation/pages/personal_reminders_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('saved dhikr screen survives damaged local data', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    SharedPreferences.setMockInitialValues({
      'personal_dhikr_reminders': '{damaged',
    });
    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      home: PersonalRemindersPage(),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('My dhikr'), findsOneWidget);
    expect(find.text('Add dua'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
    Get.reset();
  });

  testWidgets('saved dhikr deletion needs confirmation', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    SharedPreferences.setMockInitialValues({
      'personal_dhikr_reminders': '["My saved dhikr"]',
    });
    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      home: PersonalRemindersPage(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('My saved dhikr'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete saved dhikr'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.text('Delete dhikr?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('My saved dhikr'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete saved dhikr'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('My saved dhikr'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('personal_dhikr_reminders'), '[]');
    debugDefaultTargetPlatformOverride = null;
    Get.reset();
  });
}

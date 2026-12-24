import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/features/azkar/presentation/pages/azkar_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'daily azkar progress survives reopening; session progress resets',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      home: AzkarPage(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Morning Azkar'));
    await tester.pumpAndSettle();
    final counter = find.byWidgetPredicate((widget) =>
        widget is Semantics && widget.properties.label == 'Count this dhikr');
    expect(counter, findsWidgets);
    expect(tester.getSize(find.byType(FilledButton).first).height,
        greaterThanOrEqualTo(44));
    await tester.ensureVisible(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsWidgets);
    expect(
        find.byWidgetPredicate((widget) =>
            widget is Semantics &&
            widget.properties.label == 'Dhikr completed'),
        findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Morning Azkar'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('After Prayer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('After Prayer'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 3'), findsWidgets);
    Get.reset();
  });
}

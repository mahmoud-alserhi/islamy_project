import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('full mushaf page exposes Arabic text to VoiceOver',
      (tester) async {
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('ar'),
      home: MushafReader(initialPage: 1),
    ));
    await tester.pumpAndSettle();
    final pageSemantics = find.byWidgetPredicate((widget) =>
        widget is Semantics &&
        (widget.properties.attributedLabel?.string ?? '')
            .startsWith('صفحة 1. بِسْمِ'));
    expect(pageSemantics, findsOneWidget);
    final label =
        tester.widget<Semantics>(pageSemantics).properties.attributedLabel!;
    expect(label.attributes, isNotEmpty);
    semantics.dispose();
    Get.reset();
  });
}

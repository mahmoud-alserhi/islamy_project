import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/features/qiblahCompass/domain/qibla.dart';
import 'package:islamy/features/qiblahCompass/presentation/pages/q_new.dart'
    show QiblaScreen;
import 'package:islamy/features/qiblahCompass/presentation/widgets/qibla_dial.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  test('Qiblah guidance uses the shortest rotation in either direction', () {
    expect(qiblahGuidance(270, false), 'Turn 90 degrees clockwise');
    expect(qiblahGuidance(90, false), 'Turn 90 degrees counterclockwise');
    expect(qiblahGuidance(359, true), 'أنت متجه نحو القبلة');
  });

  test('static Qiblah fallback gives a true-north bearing', () {
    expect(qiblahBearing(31.7683, 35.2137), closeTo(157, 2));
    expect(qiblahBearing(51.5072, -0.1276), closeTo(119, 2));
  });

  test('turns take the short way across north', () {
    expect(shortestTurn(350, 10), closeTo(20, .001));
    expect(shortestTurn(10, 350), closeTo(-20, .001));
    expect(shortestTurn(0, 180).abs(), closeTo(180, .001));
    expect(kaabaDistance(31.5017, 34.4668), closeTo(1236, 15));
    expect(compassPoint(155, true), 'الجنوب الشرقي');
  });

  test('Android headings are corrected from magnetic to true north', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('islamy/adhan'),
        (call) async => call.method == 'declination' ? 5.0 : null);
    messenger
        .setMockStreamHandler(const EventChannel('hemanthraj/flutter_compass'),
            MockStreamHandler.inline(onListen: (_, sink) {
      sink.success(<double>[358, 0, 15]);
      sink.success(<double>[100, 0, 45]);
    }));
    final headings = await trueHeadings(31.5, 34.4).take(2).toList();
    expect(headings.first.degrees, closeTo(3, .001));
    expect(headings.first.reliable, isTrue);
    expect(headings.last.reliable, isFalse);
  });

  group('screen', () {
    // Created outside the fake clock, since it owns a periodic timer.
    setUpAll(() => prayerService.place = null);
    late StreamController<Heading> headings;
    final haptics = <String?>[];

    Future<void> open(WidgetTester tester) async {
      headings = StreamController<Heading>();
      prayerService.place = AlertPlace(
          31.7683, 35.2137, tz.getLocation('Asia/Jerusalem'),
          deviceTimezone: false);
      haptics.clear();
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String?);
        }
        return null;
      });
      await tester.pumpWidget(GetMaterialApp(
          locale: const Locale('ar'),
          home: QiblaScreen(headings: (_, __) => headings.stream)));
      addTearDown(() {
        prayerService.place = null;
        Get.reset();
      });
    }

    QiblaDial dial(WidgetTester tester) =>
        tester.widget<QiblaDial>(find.byType(QiblaDial));

    testWidgets('works from the chosen city and vibrates once when facing',
        (tester) async {
      await open(tester);
      headings.add(const Heading(100));
      await tester.pumpAndSettle();
      expect(find.text('أدر الهاتف يمينًا \u206657°\u2069'), findsOneWidget);
      expect(dial(tester).aligned, isFalse);

      headings.add(const Heading(157));
      await tester.pumpAndSettle();
      expect(find.text('أنت متجه نحو القبلة'), findsOneWidget);
      expect(dial(tester).aligned, isTrue);
      headings.add(const Heading(159));
      await tester.pumpAndSettle();
      expect(haptics.length, 1);

      headings.add(const Heading(200));
      await tester.pumpAndSettle();
      expect(find.text('أدر الهاتف يسارًا \u206643°\u2069'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a phone without a compass still gets the direction',
        (tester) async {
      await open(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('لا توجد بوصلة في هذا الهاتف'), findsOneWidget);
      expect(find.textContaining('الجنوب الشرقي'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
    });
  });
}

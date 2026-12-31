import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_log.dart';
import 'package:islamy/features/azkar/data/dhikr_strip.dart';
import 'package:islamy/features/khatma/khatma_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _bare(String text) => text
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED\u0640،]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('khatma', () {
    var today = DateTime(2026, 12, 23, 21);
    KhatmaPlan plan() => KhatmaPlan(now: () => today);
    setUp(() => today = DateTime(2026, 12, 23, 21));

    test('thirty days cover the whole mushaf', () async {
      final khatma = plan();
      await khatma.start(30);
      expect(khatma.nextPage, 1);
      expect(khatma.todayTarget, 21);
      var total = 0;
      for (var day = 0; day < 30; day++) {
        today = DateTime(2026, 12, 23 + day, 21);
        total += khatma.pagesLeftToday;
        await khatma.finishToday();
        expect(khatma.doneToday, isTrue);
      }
      expect(total, mushafPages);
      expect(khatma.finished, isTrue);
      expect(khatma.completed, 1);
    });

    test('a missed day is carried forward and the plan survives a restart',
        () async {
      final khatma = plan();
      await khatma.start(30);
      today = DateTime(2026, 12, 25, 6);
      final reopened = plan();
      await reopened.load();
      expect(reopened.dayNumber, 3);
      expect(reopened.pagesLeftToday, 61);
      expect(reopened.daysLeft, 28);
    });

    test('only the next unread page moves the plan', () async {
      final khatma = plan();
      await khatma.start(30);
      await khatma.pageTurned(300);
      expect(khatma.pagesRead, 0);
      await khatma.pageTurned(1);
      await khatma.pageTurned(2);
      await khatma.pageTurned(1);
      expect(khatma.pagesRead, 2);
    });
  });

  test('prayer log keeps marks and counts full days in a row', () async {
    final log = PrayerLog();
    final today = DateTime(2026, 3, 1);
    for (final day in [DateTime(2026, 2, 27), DateTime(2026, 2, 28)]) {
      for (final slot in PrayerSlot.values) {
        await log.toggle(day, slot);
      }
    }
    await log.toggle(today, PrayerSlot.fajr);
    expect(log.streak(today), 2);

    final reopened = PrayerLog();
    await reopened.load();
    expect(reopened.isPrayed(today, PrayerSlot.fajr), isTrue);
    expect(reopened.countOn(today), 1);
    expect(reopened.streak(today), 2);
    await reopened.toggle(today, PrayerSlot.fajr);
    expect(reopened.countOn(today), 0);
  });

  group('dhikr strip', () {
    test('sends the timing, the salawat and personal adhkar to Android',
        () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('islamy/unlock_reminder'), (call) async {
        calls.add(call);
        return call.method == 'permissionGranted' ? true : null;
      });
      DhikrStrip.isAndroid = () => true;
      addTearDown(() => DhikrStrip.isAndroid = null);
      final strip = DhikrStrip();
      await strip.load();
      expect((calls.last.arguments as Map)['enabled'], isFalse);

      await strip.add('ذكري الخاص');
      await strip.setEnabled(true);
      final sent = calls.lastWhere((c) => c.method == 'configure').arguments
          as Map<Object?, Object?>;
      expect(sent['enabled'], isTrue);
      expect(sent['intervalMinutes'], 5);
      expect(sent['seconds'], 15);
      final entries = (sent['entries']! as List).cast<String>();
      expect(entries, contains('ذكري الخاص'));
      expect(entries.map(_bare), contains('اللهم صل على سيدنا محمد'));
      expect(entries.toSet().length, entries.length);
    });

    test('Quranic adhkar match the bundled Quran text', () {
      const verses = {
        'لا إله إلا أنت سبحانك إني كنت من الظالمين': 21,
        'حسبنا الله ونعم الوكيل': 3,
        'رب زدني علما': 20,
        'ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار': 2,
      };
      final bareList = shortAdhkar.map(_bare).toList();
      for (final MapEntry(key: phrase, value: chapter) in verses.entries) {
        expect(bareList, contains(_bare(phrase)));
        final quran = _bare(jsonEncode(jsonDecode(
            File('assets/data/quran/chapters/ar/$chapter.json')
                .readAsStringSync())));
        String loose(String text) =>
            text.replaceAll('ا', '').replaceAll('ى', 'ي').replaceAll('ء', '');
        expect(loose(quran), contains(loose(_bare(phrase))), reason: phrase);
      }
    });

    test('Ayat al-Kursi in the morning azkar is the bundled verse', () {
      final chapter = jsonDecode(
              File('assets/data/quran/chapters/ar/2.json').readAsStringSync())
          as Map;
      final verse = (chapter['verses'] as List)
          .firstWhere((verse) => verse['id'] == 255)['text'] as String;
      final azkar =
          File('assets/data/azkar/azkar-sabah.json').readAsStringSync();
      expect(azkar, contains(verse.trim()));
    });
  });
}

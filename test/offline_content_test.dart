import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('offline Quran has 114 matched chapters and 6236 verses', () async {
    var verses = 0;
    for (var number = 1; number <= 114; number++) {
      final ar = jsonDecode(await rootBundle
              .loadString('assets/data/quran/chapters/ar/$number.json'))
          as Map<String, dynamic>;
      final en = jsonDecode(await rootBundle
              .loadString('assets/data/quran/chapters/en/$number.json'))
          as Map<String, dynamic>;
      expect(ar['id'], number);
      expect(en['id'], number);
      expect((ar['verses'] as List).length, (en['verses'] as List).length);
      verses += (ar['verses'] as List).length;
    }
    expect(verses, 6236);
    final tafsir = jsonDecode(
            await rootBundle.loadString('assets/data/tafseer/muyassar.json'))
        as List;
    expect(tafsir.length, 6236);
  });

  test('mushaf has 604 pages with resolvable layout tokens', () async {
    final meta = jsonDecode(
            await rootBundle.loadString('assets/data/quran/pages/meta.json'))
        as List;
    expect(meta.length, 114);
    final chapterLengths = <int, int>{};
    for (var chapter = 1; chapter <= 114; chapter++) {
      final data = jsonDecode(await rootBundle
              .loadString('assets/data/quran/chapters/en/$chapter.json'))
          as Map<String, dynamic>;
      chapterLengths[chapter] = (data['verses'] as List).length;
    }
    final tafsir = jsonDecode(
            await rootBundle.loadString('assets/data/tafseer/muyassar.json'))
        as List;
    final tafsirKeys = {
      for (final item in tafsir) '${item['number']}:${item['aya']}',
    };
    for (var page = 1; page <= 604; page++) {
      final number = page.toString().padLeft(3, '0');
      final data = jsonDecode(await rootBundle.loadString(
          'assets/data/quran/pages/page-$number.json')) as Map<String, dynamic>;
      expect(data['page'], page);
      final keys = <String>{};
      for (final verse in data['verses'] as List) {
        final chapter = verse['surah_number'] as int;
        final ayah = verse['ayah_number'] as int;
        expect(chapterLengths[chapter], isNotNull,
            reason: 'Page $page references an unknown surah');
        expect(ayah, inInclusiveRange(1, chapterLengths[chapter]!),
            reason: 'Page $page references a missing translation');
        expect(tafsirKeys.contains('$chapter:$ayah'), isTrue,
            reason: 'Page $page references a missing tafsir');
        for (final word in verse['words'] as List) {
          keys.add(
              '${verse['surah_number']}:${verse['ayah_number']}:${word['word_index']}');
        }
      }
      for (final line in data['lines'] as List) {
        if (line['type'] != 'ayah-line') continue;
        for (final token in line['tokens'] as List) {
          expect(keys.contains('${token['s']}:${token['a']}:${token['w']}'),
              isTrue,
              reason: 'Page $page has an unresolved word');
        }
      }
    }
  });

  test('opening, interior, and final Mushaf images are bundled offline',
      () async {
    for (final page in [1, 3, 304, 604]) {
      final folder = page <= 2 ? 'opening_pages' : 'page_images_kfgqpc';
      final bytes =
          await rootBundle.load('assets/data/quran/$folder/$page.png');
      expect(bytes.lengthInBytes, greaterThan(40000),
          reason: 'Page $page must be a complete high-resolution image');
    }
  });
}

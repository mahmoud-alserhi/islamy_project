import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/features/quran/data/mushaf_bookmarks.dart';
import 'package:islamy/features/quran/data/verse_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late final VerseIndex index;
  setUpAll(() {
    String read(String path) =>
        File('assets/data/quran/$path').readAsStringSync();
    index = VerseIndex.build([
      read('page_starts.json'),
      for (final language in ['ar', 'en'])
        for (var surah = 1; surah <= 114; surah++)
          read('chapters/$language/$surah.json'),
    ]);
  });

  (int, int) first(String query) {
    final verse = index.search(query).verses.first;
    return (verse.surah, verse.ayah);
  }

  test('covers every verse and its mushaf page', () {
    expect(index.verses.length, 6236);
    int page(int surah, int ayah) => index.verses
        .firstWhere((verse) => verse.surah == surah && verse.ayah == ayah)
        .page;
    expect(page(1, 1), 1);
    expect(page(2, 5), 2);
    expect(page(2, 6), 3);
    expect(page(2, 255), 42);
    expect(page(18, 1), 293);
    expect(page(114, 6), 604);
  });

  test('finds verses typed in everyday spelling', () {
    expect(first('الله لا إله إلا هو الحي القيوم'), (2, 255));
    expect(first('إياك نعبد'), (1, 5));
    expect(first('ذلك الكتاب لا ريب فيه'), (2, 2));
    expect(first('قل هو الله احد'), (112, 1));
    expect(first('إن الصلاة تنهى عن الفحشاء'), (29, 45));
    expect(first('علم القران'), (55, 2));
    expect(first('خلق السماوات والأرض'), isNotNull);
    expect(index.search('يا أيها الذين آمنوا').total, 89);
  });

  test('finds the English meaning', () {
    expect(index.verses[261].translation, contains('Ever-Living'));
    expect(index.search('ever-living').verses.map((v) => (v.surah, v.ayah)),
        contains((2, 255)));
  });

  test('short or empty words do not flood the list', () {
    expect(index.search('').total, 0);
    expect(index.search('ا').total, 0);
    final many = index.search('الله');
    expect(many.verses.length, 60);
    expect(many.total, greaterThan(1000));
  });

  test('bookmarks persist and toggle', () async {
    SharedPreferences.setMockInitialValues({});
    final bookmarks = MushafBookmarks();
    await bookmarks.toggle(42);
    await bookmarks.toggle(293);
    final reopened = MushafBookmarks();
    await reopened.load();
    expect(reopened.pages, [293, 42]);
    await reopened.toggle(42);
    expect(reopened.pages, [293]);
  });
}

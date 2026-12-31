import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class Verse {
  const Verse(this.surah, this.ayah, this.page, this.text, this.translation);
  final int surah, ayah, page;
  final String text, translation;
}

class VerseResults {
  const VerseResults(this.verses, this.total);
  final List<Verse> verses;
  final int total;
}

final _marks =
    RegExp(r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED\u0640\u08F0-\u08FF]');

/// Reduces Arabic to the letters people type, from either mushaf spelling
/// (ٱلصَّلَوٰةَ) or everyday spelling (الصلاة).
String plainArabic(String text) => text
    .replaceAll('\u06E5', '')
    .replaceAll('\u06E6', '')
    // A small alif over a waw or a mid-word ya stands for the alif itself.
    .replaceAll('و\u0670', 'ا')
    .replaceAll(RegExp('ى\u0670(?=[\u0621-\u064A])'), 'ا')
    .replaceAll('ى\u0670', 'ى')
    .replaceAll('\u0670', 'ا')
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ئ', 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ة', 'ه')
    .replaceAll('ء', '')
    .replaceAll(RegExp(r'(^|\s)يا\s+'), ' يا')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim()
    .toLowerCase();

/// Mushaf spelling often leaves the alif out (ٱلۡكِتَٰب, ٱلرَّحۡمَٰن), so a second
/// pass ignores every alif.
String _loose(String plain) => plain.replaceAll('ا', '');

String westernDigits(String text) => text.replaceAllMapped(
    RegExp('[٠-٩]'), (match) => '${match[0]!.codeUnitAt(0) - 0x0660}');

class VerseIndex {
  VerseIndex._(this.verses, this._plain, this._loosePlain, this._english);

  final List<Verse> verses;
  final List<String> _plain, _loosePlain, _english;

  static Future<VerseIndex>? _shared;

  /// Built on first use, then kept.
  static Future<VerseIndex> load() =>
      _shared ??= _load().catchError((Object e) {
        _shared = null;
        throw e;
      });

  static Future<VerseIndex> _load() async {
    final sources = await Future.wait([
      rootBundle.loadString('assets/data/quran/page_starts.json', cache: false),
      for (final language in ['ar', 'en'])
        for (var surah = 1; surah <= 114; surah++)
          rootBundle.loadString(
              'assets/data/quran/chapters/$language/$surah.json',
              cache: false),
    ]);
    return compute(build, sources);
  }

  /// [sources]: the page starts, then 114 Arabic and 114 English chapters.
  static VerseIndex build(List<String> sources) {
    final starts = (jsonDecode(sources[0]) as List).cast<List<dynamic>>();
    final verses = <Verse>[];
    var page = 0;
    for (var surah = 1; surah <= 114; surah++) {
      final arabic = (jsonDecode(sources[surah]) as Map)['verses'] as List;
      final english =
          (jsonDecode(sources[114 + surah]) as Map)['verses'] as List;
      for (var i = 0; i < arabic.length; i++) {
        final ayah = i + 1;
        while (page < starts.length &&
            (starts[page][0] as int, starts[page][1] as int) == (surah, ayah)) {
          page++;
        }
        verses.add(Verse(
            surah,
            ayah,
            page,
            (arabic[i] as Map)['text'] as String,
            (english[i] as Map)['translation'] as String));
      }
    }
    final plain = [for (final verse in verses) plainArabic(verse.text)];
    return VerseIndex._(verses, plain, plain.map(_loose).toList(),
        [for (final verse in verses) verse.translation.toLowerCase()]);
  }

  /// Verses containing [query], closest spelling first.
  VerseResults search(String query, {int limit = 60}) {
    final arabic = RegExp('[\u0621-\u064A]').hasMatch(query);
    final needle = arabic ? plainArabic(query) : query.trim().toLowerCase();
    if (needle.length < (arabic ? 2 : 3)) return const VerseResults([], 0);
    final exact = <Verse>[], near = <Verse>[];
    final loose = arabic ? _loose(needle) : '';
    for (var i = 0; i < verses.length; i++) {
      if ((arabic ? _plain[i] : _english[i]).contains(needle)) {
        exact.add(verses[i]);
      } else if (loose.length >= 3 && _loosePlain[i].contains(loose)) {
        near.add(verses[i]);
      }
    }
    return VerseResults(
        [...exact, ...near].take(limit).toList(), exact.length + near.length);
  }
}

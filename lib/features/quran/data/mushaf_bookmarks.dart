import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pages the reader saved, newest first.
class MushafBookmarks extends ChangeNotifier {
  static const _key = 'mushaf_bookmarks';
  List<int> pages = const [];

  bool contains(int page) => pages.contains(page);

  Future<void> load() async {
    final saved =
        (await SharedPreferences.getInstance()).getStringList(_key) ?? const [];
    pages = [
      for (final text in saved)
        if (int.tryParse(text) case final page? when page >= 1 && page <= 604)
          page,
    ];
    notifyListeners();
  }

  Future<void> toggle(int page) async {
    pages = contains(page)
        ? [
            for (final saved in pages)
              if (saved != page) saved
          ]
        : [page, ...pages];
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setStringList(_key, [for (final page in pages) '$page']);
  }
}

final mushafBookmarks = MushafBookmarks();

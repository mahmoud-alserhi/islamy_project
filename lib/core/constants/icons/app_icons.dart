import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Icons drawn from the platform's own family: SF-style on iOS, Material elsewhere.
///
/// Symbols without a fitting Cupertino equivalent, such as the mosque, stay
/// Material at the call site.
abstract final class AppIcons {
  static IconData _pick(IconData ios, IconData other) =>
      defaultTargetPlatform == TargetPlatform.iOS ? ios : other;

  static IconData get quran =>
      _pick(CupertinoIcons.book_fill, Icons.menu_book_rounded);
  static IconData get azkar =>
      _pick(CupertinoIcons.sparkles, Icons.auto_awesome_outlined);
  static IconData get tasbeeh =>
      _pick(CupertinoIcons.circle_grid_hex, Icons.touch_app_outlined);
  static IconData get qiblah =>
      _pick(CupertinoIcons.compass, Icons.explore_outlined);
  static IconData get location =>
      _pick(CupertinoIcons.location, Icons.location_on_outlined);
  static IconData get myLocation =>
      _pick(CupertinoIcons.location_fill, Icons.my_location);
  static IconData get settings =>
      _pick(CupertinoIcons.gear, Icons.settings_outlined);
  static IconData get more => _pick(CupertinoIcons.ellipsis, Icons.more_horiz);
  static IconData get check => _pick(CupertinoIcons.checkmark, Icons.check);
  static IconData get selected =>
      _pick(CupertinoIcons.checkmark_circle_fill, Icons.check_circle_rounded);
  static IconData get sun =>
      _pick(CupertinoIcons.sun_max, Icons.wb_sunny_outlined);
  static IconData get moon =>
      _pick(CupertinoIcons.moon, Icons.nightlight_outlined);
  static IconData get dayAndNight =>
      _pick(CupertinoIcons.moon_stars, Icons.brightness_4_outlined);
  static IconData get bed =>
      _pick(CupertinoIcons.bed_double, Icons.bed_outlined);
  static IconData get home => _pick(CupertinoIcons.house, Icons.home_outlined);
  static IconData get travel =>
      _pick(CupertinoIcons.airplane, Icons.travel_explore_outlined);
  static IconData get water =>
      _pick(CupertinoIcons.drop, Icons.water_drop_outlined);
  static IconData get shield =>
      _pick(CupertinoIcons.shield, Icons.shield_outlined);
  static IconData get notifications =>
      _pick(CupertinoIcons.bell, Icons.notifications_none);
  static IconData get language =>
      _pick(CupertinoIcons.globe, Icons.language_rounded);
  static IconData get info =>
      _pick(CupertinoIcons.info_circle, Icons.info_outline_rounded);
  static IconData get copy =>
      _pick(CupertinoIcons.doc_on_doc, Icons.copy_outlined);
  static IconData get search => _pick(CupertinoIcons.search, Icons.search);
  static IconData get bookmark =>
      _pick(CupertinoIcons.bookmark_fill, Icons.bookmark_rounded);
  static IconData get bookmarkOutline =>
      _pick(CupertinoIcons.bookmark, Icons.bookmark_border_rounded);
  static IconData get calendar =>
      _pick(CupertinoIcons.calendar, Icons.calendar_month_outlined);
  static IconData get commentary =>
      _pick(CupertinoIcons.text_alignleft, Icons.notes_rounded);
  static IconData get add => _pick(CupertinoIcons.add, Icons.add);
  static IconData get delete =>
      _pick(CupertinoIcons.delete, Icons.delete_outline);
  static IconData get addCircle =>
      _pick(CupertinoIcons.add_circled, Icons.add_circle_outline);
  static IconData get addCircleFilled =>
      _pick(CupertinoIcons.add_circled_solid, Icons.add_circle);
  static IconData get battery =>
      _pick(CupertinoIcons.battery_100, Icons.battery_full_outlined);
  static IconData get reset =>
      _pick(CupertinoIcons.arrow_counterclockwise, Icons.refresh);
}

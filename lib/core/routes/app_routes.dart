part of 'app_pages.dart';

abstract class Routes {
  static const homeScreen = _Paths.homeScreen;
  static const quranScreen = _Paths.quranScreen;
  static const prayerScreen = _Paths.prayerScreen;
  static const profileScreen = _Paths.profileScreen;
  static const tasbeehScreen = _Paths.tasbeehScreen;
  static const azkarScreen = _Paths.azkarScreen;
  static const setupScreen = _Paths.setupScreen;
}

abstract class _Paths {
  static const homeScreen = '/home_screen';
  static const quranScreen = '/quran_screen';
  static const prayerScreen = '/prayer_screen';
  static const profileScreen = '/profile_screen';
  static const tasbeehScreen = '/tasbeeh_screen';
  static const azkarScreen = '/azkar_screen';
  static const setupScreen = '/setup_screen';
}

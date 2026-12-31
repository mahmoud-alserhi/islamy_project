import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Short adhkar shown in the strip and on the home screen.
///
/// Texts are widely narrated or taken from the Quran; the Quranic ones are
/// checked against the bundled text in the tests.
const shortAdhkar = <String>[
  'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ',
  'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
  'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
  'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
  'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
  'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
  'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
  'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
  'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
  'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ',
  'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
  'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ، إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ',
  'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
  'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا',
  'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْجَنَّةَ وَأَعُوذُ بِكَ مِنَ النَّارِ',
  'رَبِّ زِدْنِي عِلْمًا',
  'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
  'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
  'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ',
  'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ',
  'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ',
];

/// Settings of the Android dhikr strip, and the user's own saved adhkar.
class DhikrStrip extends ChangeNotifier {
  static const _platform = MethodChannel('islamy/unlock_reminder');
  static const intervals = [3, 5, 10, 15, 30];
  static const durations = [10, 15, 20];

  @visibleForTesting
  static bool Function()? isAndroid;

  /// iOS lets no app draw over others, so the strip is Android only.
  static bool get supported =>
      isAndroid?.call() ?? (!kIsWeb && Platform.isAndroid);

  bool enabled = false;
  bool permissionGranted = false;
  int intervalMinutes = 5;
  int seconds = 15;
  final List<String> own = [];

  bool get active => enabled && permissionGranted;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    enabled = prefs.getBool('personal_dhikr_enabled') ?? false;
    intervalMinutes = prefs.getInt('dhikr_strip_interval') ?? 5;
    seconds = prefs.getInt('dhikr_strip_seconds') ?? 15;
    own.clear();
    try {
      final saved =
          jsonDecode(prefs.getString('personal_dhikr_reminders') ?? '[]');
      if (saved is List) {
        own.addAll(saved.whereType<String>().where((item) => item.isNotEmpty));
      }
    } on FormatException {
      // Damaged local data must not take the screen down.
    }
    await sync();
  }

  /// Hands the current settings to the native service.
  Future<void> sync() async {
    if (supported) {
      try {
        permissionGranted =
            await _platform.invokeMethod<bool>('permissionGranted') ?? false;
        await _platform.invokeMethod<void>('configure', {
          'enabled': active,
          'entries': [...own, ...shortAdhkar],
          'intervalMinutes': intervalMinutes,
          'seconds': seconds,
        });
      } on PlatformException catch (error) {
        debugPrint('Dhikr strip setup failed: $error');
      } on MissingPluginException {
        // No native side in tests.
      }
    }
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    enabled = value;
    await (await SharedPreferences.getInstance())
        .setBool('personal_dhikr_enabled', value);
    await sync();
    if (value && supported && !permissionGranted) {
      await _platform.invokeMethod<void>('requestPermission');
    }
  }

  Future<void> setTiming({int? interval, int? duration}) async {
    intervalMinutes = interval ?? intervalMinutes;
    seconds = duration ?? seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('dhikr_strip_interval', intervalMinutes);
    await prefs.setInt('dhikr_strip_seconds', seconds);
    await sync();
  }

  Future<void> add(String text) => _saveOwn(() => own.add(text));
  Future<void> removeAt(int index) => _saveOwn(() => own.removeAt(index));

  Future<void> _saveOwn(void Function() change) async {
    change();
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setString('personal_dhikr_reminders', jsonEncode(own));
    await sync();
  }

  Future<void> preview() async {
    if (!supported) return;
    await _platform.invokeMethod<void>('previewStrip', {
      'text': own.isEmpty ? shortAdhkar.first : own.last,
      'seconds': seconds,
    });
  }
}

final dhikrStrip = DhikrStrip();

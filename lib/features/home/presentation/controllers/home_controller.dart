import 'dart:async';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:islamy/core/hijri/hijri_day.dart';

class HomeController extends GetxController {
  HomeController({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  DateTime now() => _now();
  late final Timer _clockTimer;
  final greeting = ''.obs;
  final greetingArabic = ''.obs;
  final hijriDate = ''.obs;
  final hijriDateArabic = ''.obs;

  String greetingFor(bool arabic) =>
      arabic ? greetingArabic.value : greeting.value;

  String hijriDateFor(bool arabic) =>
      arabic ? hijriDateArabic.value : hijriDate.value;

  @override
  void onInit() {
    super.onInit();
    _refresh();
    hijriSettings.addListener(_refresh);
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  @override
  void onClose() {
    hijriSettings.removeListener(_refresh);
    _clockTimer.cancel();
    super.onClose();
  }

  void _refresh() {
    final now = _now();
    greeting.value = now.hour < 12
        ? 'Good Morning'
        : now.hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    greetingArabic.value = now.hour < 12 ? 'صباح الخير' : 'مساء الخير';

    final hijri = HijriDay.of(now);
    hijriDate.value =
        '${DateFormat('EEE').format(now)}, ${hijri.day} ${hijriMonthName(hijri.month, false)}';
    hijriDateArabic.value = hijri.text(true);
  }
}

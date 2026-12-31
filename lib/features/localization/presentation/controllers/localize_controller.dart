import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:home_widget/home_widget.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/localization_app/language_constants.dart';
import 'package:islamy/core/prefs/shared_pref_controller.dart';

class LocalizeController extends GetxController {
  final SharedPrefController _prefs = SharedPrefController();

  @override
  void onInit() {
    super.onInit();
    unawaited(_syncWidgetLanguage(initialLocale.languageCode));
  }

  Future<void> _syncWidgetLanguage(String code) async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await HomeWidget.setAppGroupId('group.app.islamy.prayers');
      await HomeWidget.saveWidgetData<String>('app_language', code);
      await HomeWidget.updateWidget(iOSName: 'PrayerWidget');
    } catch (error) {
      debugPrint('Could not update widget language: $error');
    }
  }

  /// Returns app locale with fallback logic:
  /// 1. Uses saved language if exists
  /// 2. Falls back to device language
  /// 3. Defaults to English if all else fails
  Locale get initialLocale {
    final langCode = _prefs.language;
    if (isLanguageSupported(langCode)) {
      return Locale(langCode);
    }
    final deviceLanguage = Get.deviceLocale?.languageCode;
    if (deviceLanguage != null && isLanguageSupported(deviceLanguage)) {
      return Locale(deviceLanguage);
    }
    return const Locale('en', 'US');
  }

  bool isLanguageSupported(String code) {
    return LanguageConstants.supportedLocales
        .any((locale) => locale.languageCode == code);
  }

  Future<void> changeLocale(String codeLang) async {
    if (!isLanguageSupported(codeLang)) return;

    try {
      await _prefs.changeLanguage(codeLang);
      await Get.updateLocale(Locale(codeLang));
      await _syncWidgetLanguage(codeLang);
      // Alerts and widgets carry text, so they follow the new language too.
      unawaited(prayerService.schedule != null
          ? prayerService.refresh()
          : prayerService.alertsChanged());
    } catch (e) {
      Get.snackbar(
        'Error'.tr,
        'Failed to change language'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

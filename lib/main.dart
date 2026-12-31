import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:islamy/core/localization_app/app_localizations.dart';
import 'package:islamy/core/localization_app/localize_app.dart';
import 'package:islamy/core/prefs/shared_pref_controller.dart';
import 'package:islamy/features/localization/presentation/controllers/localize_controller.dart';

import 'core/di/dependency_injection.dart';
import 'core/hijri/hijri_day.dart';
import 'core/routes/app_pages.dart';
import 'core/themes/app_theme.dart';
import 'core/prayer/prayer_service.dart';
import 'core/prayer/prayer_alert_settings.dart';
import 'core/prayer/prayer_log.dart';
import 'core/analytics/product_analytics.dart';
import 'features/azkar/data/dhikr_strip.dart';
import 'features/khatma/khatma_plan.dart';
import 'features/quran/data/mushaf_bookmarks.dart';
import 'features/setup/setup_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SharedPrefController().initSharedPref();
  await ProductAnalytics.instance.initialize();
  ProductAnalytics.instance.track(ProductEvent.appOpened);
  await GetStorage.init();
  await DependencyInjection.init();
  await Future.wait([
    prayerAlertSettings.load(),
    prayerLog.load(),
    khatmaPlan.load(),
    dhikrStrip.load(),
    hijriSettings.load(),
    mushafBookmarks.load(),
  ]);
  final setupDone = await SetupPage.isDone();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        const ['Amiri'], await rootBundle.loadString('assets/font/OFL.txt'));
    yield LicenseEntryWithLineBreaks(const ['Madinah mushaf layout'],
        await rootBundle.loadString('assets/data/quran/pages/LICENSE'));
  });

  runApp(Islamy(showSetup: !setupDone));
  // After the first frame the app language is known, and alerts are written in it.
  WidgetsBinding.instance
      .addPostFrameCallback((_) => unawaited(prayerService.initialize()));
}

class Islamy extends StatelessWidget {
  Islamy({super.key, this.showSetup = false});
  final bool showSetup;

  final LocalizeController localizeController = Get.put<LocalizeController>(
    LocalizeController(),
  );

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) {
        return GetMaterialApp(
          title: 'Islamy',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          initialRoute: showSetup ? Routes.setupScreen : AppPages.initial,
          getPages: AppPages.routes,
          locale: localizeController.initialLocale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          translations: LocalizeApp(),
          useInheritedMediaQuery: true,
          fallbackLocale: const Locale('en', 'US'),
          builder: (context, child) => _SystemBars(child: child!),
        );
      },
    );
  }
}

/// Lets the phone's own bars take the app's colours instead of grey and black.
class _SystemBars extends StatelessWidget {
  const _SystemBars({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icons = theme.brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        statusBarBrightness: theme.brightness,
        systemNavigationBarColor: theme.colorScheme.surface,
        systemNavigationBarIconBrightness: icons,
        systemNavigationBarContrastEnforced: false,
      ),
      child: child,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/localization_app/language_constants.dart';
import 'package:islamy/features/localization/presentation/controllers/localize_controller.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';

class ChangeLanguagePage extends GetView<LocalizeController> {
  const ChangeLanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'اللغة' : 'Language')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(ar ? 'لغة التطبيق' : 'App language',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
            ar
                ? 'اختر اللغة التي تفضّلها للواجهة'
                : 'Choose the language you prefer for the interface',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 24),
        ...LanguageConstants.getLanguageOptions().entries.map((entry) => Card(
            elevation: 0,
            child: ListTile(
              title: Text(entry.value),
              trailing: Get.locale?.languageCode == entry.key
                  ? Icon(AppIcons.selected,
                      color: Theme.of(context).colorScheme.primary)
                  : const AppDisclosureIndicator(),
              onTap: () async {
                await controller.changeLocale(entry.key);
                ProductAnalytics.instance.track(ProductEvent.languageChanged);
                Get.back();
              },
            ))),
      ]),
    );
  }
}

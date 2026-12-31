import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';

import 'prayer_service.dart';

/// Lets the user follow the phone's location or pick a city by name.
Future<void> showCityPicker(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _CityPicker(),
    );

class _CityPicker extends StatefulWidget {
  const _CityPicker();
  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';

  void _choose(int? index) {
    Navigator.pop(context);
    prayerService.chooseCity(index);
    ProductAnalytics.instance.track(ProductEvent.prayerCityChanged);
  }

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    final query = _query.trim().toLowerCase();
    final cities = [
      for (final (index, city) in prayerCities.indexed)
        if (query.isEmpty ||
            city.ar.contains(query) ||
            city.en.toLowerCase().contains(query))
          (index, city)
    ];
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .72,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                  prefixIcon: Icon(AppIcons.search),
                  hintText: ar ? 'ابحث عن مدينة' : 'Search for a city'),
            ),
          ),
          Expanded(
            child: ListView(children: [
              if (query.isEmpty)
                ListTile(
                  leading: Icon(AppIcons.myLocation, color: accent),
                  title: Text(ar
                      ? 'موقع الجهاز تلقائيًا'
                      : 'Automatic device location'),
                  trailing: prayerService.manualCity == null &&
                          prayerService.place != null
                      ? Icon(AppIcons.check, color: accent)
                      : null,
                  onTap: () => _choose(null),
                ),
              for (final (index, city) in cities)
                ListTile(
                  title: Text(ar ? city.ar : city.en),
                  trailing: prayerService.manualCity == index
                      ? Icon(AppIcons.check, color: accent)
                      : null,
                  onTap: () => _choose(index),
                ),
              if (cities.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                      ar
                          ? 'لا توجد مدينة بهذا الاسم. استخدم موقع الجهاز بدلًا منها.'
                          : 'No city by that name. Use the device location instead.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

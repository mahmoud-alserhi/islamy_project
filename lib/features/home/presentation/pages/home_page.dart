import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';
import 'package:islamy/features/qiblahCompass/presentation/pages/q_new.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';

import '../controllers/home_controller.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      body: SafeArea(
          child: ReadableContent(
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
                  children: [
            Row(children: [
              Image.asset('assets/images/logoApp.png', width: 42, height: 42),
              const SizedBox(width: 10),
              Expanded(
                  child: Obx(() => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(controller.greetingFor(ar),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            Text(controller.hijriDateFor(ar),
                                style: Theme.of(context).textTheme.bodyMedium),
                          ]))),
              IconButton(
                  tooltip: ar ? 'اتجاه القبلة' : 'Qiblah',
                  onPressed: () => Get.to(() => const QiblaScreen()),
                  color: Theme.of(context).colorScheme.primary,
                  icon: Icon(AppIcons.qiblah)),
            ]),
            const SizedBox(height: 30),
            Text(ar ? 'صلاتك القادمة' : 'Your next prayer',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            AnimatedBuilder(
                animation: prayerService,
                builder: (context, _) {
                  final schedule = prayerService.schedule;
                  final next = schedule?.next;
                  if (next == null) {
                    return Material(
                        color: ColorResource.primary,
                        borderRadius: BorderRadius.circular(24),
                        child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () =>
                                Get.find<BottomNavController>().onItemTapped(2),
                            child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          ar ? 'مواقيت الصلاة' : 'Prayer times',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 19,
                                              fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 8),
                                      Text(
                                          ar
                                              ? 'حدد مدينتك لعرض وقت الصلاة القادمة.'
                                              : 'Set your city to see the next prayer.',
                                          style: const TextStyle(
                                              color: Color(0xFFD7E9DE))),
                                      const SizedBox(height: 18),
                                      Row(children: [
                                        Flexible(
                                            child: Text(
                                                ar
                                                    ? 'اختيار المدينة'
                                                    : 'Choose city',
                                                style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.w700))),
                                        const SizedBox(width: 4),
                                        const AppDisclosureIndicator(
                                            color: Colors.white),
                                      ]),
                                    ]))));
                  }
                  return Material(
                    color: ColorResource.primary,
                    borderRadius: BorderRadius.circular(24),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () =>
                          Get.find<BottomNavController>().onItemTapped(2),
                      child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ar ? next.ar : next.en,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 19)),
                                const SizedBox(height: 8),
                                Text(schedule!.format(next.time),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 38,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 8),
                                Text(
                                    ar
                                        ? schedule.locationAr
                                        : schedule.locationEn,
                                    style: const TextStyle(
                                        color: Color(0xFFD7E9DE))),
                              ])),
                    ),
                  );
                }),
            const SizedBox(height: 28),
            Text(ar ? 'استكشف' : 'Explore',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _feature(
                context,
                ar ? 'المصحف الكريم' : 'The Holy Quran',
                ar ? 'صفحات المصحف كاملة' : 'Read full mushaf pages',
                AppIcons.quran,
                '/quran_screen'),
            _feature(
                context,
                ar ? 'أذكار اليوم' : 'Daily azkar',
                ar ? 'الصباح والمساء وأذكار أخرى' : 'Morning, evening and more',
                AppIcons.azkar,
                '/azkar_screen'),
            _feature(
                context,
                ar ? 'التسبيح' : 'Tasbeeh',
                ar ? 'عدّاد بسيط للذكر' : 'A simple dhikr counter',
                AppIcons.tasbeeh,
                '/tasbeeh_screen'),
            _feature(
                context,
                defaultTargetPlatform == TargetPlatform.iOS
                    ? (ar ? 'أذكاري' : 'My dhikr')
                    : (ar ? 'تذكيراتي' : 'My reminders'),
                defaultTargetPlatform == TargetPlatform.iOS
                    ? (ar
                        ? 'أذكارك وأدعيتك المحفوظة'
                        : 'Your saved dhikr and duas')
                    : (ar ? 'تذكيراتك الشخصية' : 'Your personal reminders'),
                defaultTargetPlatform == TargetPlatform.iOS
                    ? CupertinoIcons.bookmark
                    : AppIcons.notifications,
                '/personal_reminders'),
          ]))),
    );
  }

  Widget _feature(BuildContext context, String title, String subtitle,
          IconData icon, String route) =>
      Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          color: Theme.of(context).colorScheme.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: .1),
                  child:
                      Icon(icon, color: Theme.of(context).colorScheme.primary)),
              title: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(subtitle),
              trailing: const AppDisclosureIndicator(),
              onTap: () => route == '/quran_screen'
                  ? Get.find<BottomNavController>().onItemTapped(1)
                  : Get.toNamed(route)));
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/constants/icons/icons_app.dart';
import 'package:islamy/core/widgets/app_svg_picture.dart';
import 'package:islamy/core/widgets/app_text.dart';
import 'package:islamy/core/analytics/product_analytics.dart';

class TasbeehController extends GetxController {
  static const _storageKey = 'tasbeeh_progress_v1';
  late final Future<void> progressLoaded = _restore();
  Future<void> _pendingSave = Future.value();
  final RxInt count = 0.obs;
  final RxInt target = 33.obs;
  final RxInt totalCount = 0.obs;
  final RxString currentDhikr = 'SubhanAllah'.obs;
  final RxInt currentDhikrIndex = 0.obs;

  final List<Map<String, dynamic>> dhikrList = [
    {
      'arabic': 'سُبْحَانَ اللَّه',
      'transliteration': 'SubhanAllah',
      'meaning': 'Glory be to Allah',
      'meaning_ar': 'تنزيه الله عن كل نقص',
      'target': 33,
    },
    {
      'arabic': 'الْحَمْدُ لِلَّه',
      'transliteration': 'Alhamdulillah',
      'meaning': 'Praise be to Allah',
      'meaning_ar': 'الثناء على الله وشكره',
      'target': 33,
    },
    {
      'arabic': 'اللَّهُ أَكْبَر',
      'transliteration': 'Allahu Akbar',
      'meaning': 'Allah is the Greatest',
      'meaning_ar': 'الله أعظم من كل شيء',
      'target': 34,
    },
  ];

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final state = jsonDecode(raw) as Map<String, dynamic>;
      final index =
          (state['index'] as int? ?? 0).clamp(0, dhikrList.length - 1);
      final selected = dhikrList[index];
      currentDhikrIndex.value = index;
      currentDhikr.value = selected['transliteration'] as String;
      target.value = selected['target'] as int;
      count.value = (state['count'] as int? ?? 0).clamp(0, target.value);
      totalCount.value = (state['total'] as int? ?? 0).clamp(0, 1000000000);
    } catch (error) {
      debugPrint('Could not restore tasbeeh progress: $error');
    }
  }

  Future<void> _persist() {
    final state = jsonEncode({
      'index': currentDhikrIndex.value,
      'count': count.value,
      'total': totalCount.value,
    });
    _pendingSave = _pendingSave.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, state);
    }).catchError((Object error) {
      debugPrint('Could not save tasbeeh progress: $error');
    });
    return _pendingSave;
  }

  Future<void> increment() async {
    if (count.value < target.value) {
      count.value++;
      totalCount.value++;
      ProductAnalytics.instance.track(ProductEvent.tasbeehCounted);
    }
    if (count.value >= target.value) {
      _nextDhikr();
    }
    await _persist();
  }

  void _nextDhikr() {
    if (currentDhikrIndex.value < dhikrList.length - 1) {
      currentDhikrIndex.value++;
      final next = dhikrList[currentDhikrIndex.value];
      currentDhikr.value = next['transliteration'] as String;
      target.value = next['target'] as int;
      count.value = 0;
    }
  }

  Future<void> reset() async {
    count.value = 0;
    totalCount.value = 0;
    currentDhikrIndex.value = 0;
    currentDhikr.value = 'SubhanAllah';
    target.value = 33;
    await _persist();
  }

  Future<void> selectDhikr(int index) async {
    ProductAnalytics.instance.track(ProductEvent.tasbeehDhikrChanged);
    currentDhikrIndex.value = index;
    final selected = dhikrList[index];
    currentDhikr.value = selected['transliteration'] as String;
    target.value = selected['target'] as int;
    count.value = 0;
    await _persist();
  }
}

class TasbeehPage extends StatelessWidget {
  TasbeehPage({super.key});

  final TasbeehController controller = Get.put(TasbeehController());

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final muted = Theme.of(context).textTheme.bodyMedium?.color;
    final ringSize =
        MediaQuery.textScalerOf(context).scale(200).clamp(200.0, 320.0);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          tooltip: Get.locale?.languageCode == 'ar' ? 'رجوع' : 'Back',
          onPressed: Get.back,
          icon: Icon(Icons.arrow_back_ios, color: accent, size: 20),
        ),
        title: AppText(
          text: Get.locale?.languageCode == 'ar' ? 'التسبيح' : 'Tasbeeh',
          style: AppText.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          maxLine: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip:
                Get.locale?.languageCode == 'ar' ? 'إعادة العد' : 'Reset count',
            onPressed: () async {
              await controller.progressLoaded;
              await controller.reset();
            },
            icon: Icon(AppIcons.reset, color: accent, size: 22),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: controller.progressLoaded,
        builder: (context, snapshot) => snapshot.connectionState !=
                ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: SingleChildScrollView(
                        child: Column(
                      children: [
                        // Dhikr selector
                        Container(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          child: Obx(() => Wrap(
                                alignment: WrapAlignment.center,
                                children: List.generate(
                                  controller.dhikrList.length,
                                  (index) {
                                    final label = controller.dhikrList[index][
                                        Get.locale?.languageCode == 'ar'
                                            ? 'arabic'
                                            : 'transliteration'] as String;
                                    final selected =
                                        controller.currentDhikrIndex.value ==
                                            index;
                                    return Semantics(
                                        button: true,
                                        selected: selected,
                                        label: label,
                                        onTap: () =>
                                            controller.selectDhikr(index),
                                        child: ExcludeSemantics(
                                            child: GestureDetector(
                                          onTap: () =>
                                              controller.selectDhikr(index),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 200),
                                            constraints: const BoxConstraints(
                                                minHeight: 44),
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 6),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? accent
                                                  : accent.withValues(
                                                      alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Center(
                                              widthFactor: 1,
                                              heightFactor: 1,
                                              child: AppText(
                                                text: label,
                                                style:
                                                    AppText.bodyMedium(context)
                                                        .copyWith(
                                                  color: selected
                                                      ? Theme.of(context)
                                                          .colorScheme
                                                          .onPrimary
                                                      : accent,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLine: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                        )));
                                  },
                                ),
                              )),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Obx(() {
                            final dhikr = controller
                                .dhikrList[controller.currentDhikrIndex.value];
                            final progress = controller.count.value /
                                controller.target.value;

                            return Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Arabic text
                                AppText(
                                  text: dhikr['arabic'] as String,
                                  style: AppText.bodyMedium(context).copyWith(
                                    fontFamily: 'Amiri',
                                    color: accent,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLine: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                AppText(
                                  text: dhikr[Get.locale?.languageCode == 'ar'
                                      ? 'meaning_ar'
                                      : 'meaning'] as String,
                                  style: AppText.bodyMedium(context).copyWith(
                                    color: muted,
                                    fontSize: 14,
                                  ),
                                  maxLine: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 40),
                                // Progress ring
                                Semantics(
                                  excludeSemantics: true,
                                  button: true,
                                  label: Get.locale?.languageCode == 'ar'
                                      ? 'إضافة تسبيحة'
                                      : 'Add dhikr',
                                  value:
                                      '${controller.count.value} / ${controller.target.value}',
                                  onTap: controller.increment,
                                  child: GestureDetector(
                                      excludeFromSemantics: true,
                                      onTap: controller.increment,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          SizedBox(
                                            width: ringSize,
                                            height: ringSize,
                                            child: CircularProgressIndicator(
                                              value: progress,
                                              strokeWidth: 10,
                                              backgroundColor: accent
                                                  .withValues(alpha: 0.15),
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                      accent),
                                            ),
                                          ),
                                          Container(
                                            width: ringSize - 30,
                                            height: ringSize - 30,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: RadialGradient(
                                                colors: [
                                                  accent.withValues(
                                                      alpha: 0.15),
                                                  accent.withValues(
                                                      alpha: 0.05),
                                                ],
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                AppText(
                                                  text:
                                                      '${controller.count.value}',
                                                  style: AppText.bodyMedium(
                                                          context)
                                                      .copyWith(
                                                    color: accent,
                                                    fontSize: 52,
                                                    fontWeight: FontWeight.w700,
                                                    height: 1,
                                                  ),
                                                  maxLine: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                AppText(
                                                  text:
                                                      '${Get.locale?.languageCode == 'ar' ? 'من' : 'of'} ${controller.target.value}',
                                                  style: AppText.bodyMedium(
                                                          context)
                                                      .copyWith(
                                                    color: muted,
                                                    fontSize: 14,
                                                    height: 1,
                                                  ),
                                                  maxLine: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )),
                                ),
                                const SizedBox(height: 24),
                                AppText(
                                  text: Get.locale?.languageCode == 'ar'
                                      ? 'اضغط على الدائرة للتسبيح'
                                      : 'Tap the ring to count',
                                  style: AppText.bodyMedium(context).copyWith(
                                    color: muted,
                                    fontSize: 13,
                                  ),
                                  maxLine: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 24),
                                // Total counter
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppSvgPicture(
                                        assetName: IconsApp.tasbeeh,
                                        color: accent,
                                        width: 20,
                                        height: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                          child: AppText(
                                        text:
                                            '${Get.locale?.languageCode == 'ar' ? 'المجموع' : 'Total'}: ${controller.totalCount.value}',
                                        style: AppText.bodyMedium(context)
                                            .copyWith(
                                          color: accent,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLine: 2,
                                        overflow: TextOverflow.ellipsis,
                                      )),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ],
                    )))),
      ),
    );
  }
}

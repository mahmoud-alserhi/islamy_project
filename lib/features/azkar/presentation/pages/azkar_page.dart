import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/settings_card.dart';
import 'personal_reminders_page.dart';

class AzkarPage extends StatelessWidget {
  const AzkarPage({super.key});
  static const categories = <(String, String, String)>[
    ('azkar-sabah', 'أذكار الصباح', 'Morning Azkar'),
    ('azkar-masaa', 'أذكار المساء', 'Evening Azkar'),
    ('after_prayer', 'أذكار بعد الصلاة', 'After Prayer'),
    ('sleep', 'أذكار النوم', 'Before Sleep'),
    ('morning_evening', 'أذكار الصباح والمساء', 'Morning and Evening'),
    ('famous-doaa', 'أدعية مأثورة', 'Supplications'),
    ('food', 'أذكار الطعام', 'Food'),
    ('home', 'أذكار المنزل', 'Home'),
    ('mosque', 'أذكار المسجد', 'Mosque'),
    ('travel', 'أذكار السفر', 'Travel'),
    ('wudu', 'أذكار الوضوء', 'Ablution'),
    ('ruqyah-shariah', 'الرقية الشرعية', 'Ruqyah'),
  ];
  static List<IconData> get categoryIcons => [
        AppIcons.sun,
        AppIcons.moon,
        Icons.mosque_outlined,
        AppIcons.bed,
        AppIcons.dayAndNight,
        Icons.volunteer_activism_outlined,
        Icons.restaurant_outlined,
        AppIcons.home,
        Icons.mosque_outlined,
        AppIcons.travel,
        AppIcons.water,
        AppIcons.shield,
      ];
  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'الأذكار' : 'Azkar'),
        actions: [
          IconButton(
              icon: Icon(defaultTargetPlatform == TargetPlatform.iOS
                  ? CupertinoIcons.bookmark
                  : AppIcons.notifications),
              tooltip: defaultTargetPlatform == TargetPlatform.iOS
                  ? (ar ? 'أذكاري' : 'My dhikr')
                  : (ar ? 'تذكيراتي' : 'My reminders'),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PersonalRemindersPage())))
        ],
      ),
      body: ReadableContent(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          LayoutBuilder(builder: (context, constraints) {
            final large = MediaQuery.textScalerOf(context).scale(14) > 19;
            final cards = [
              _DailyCard(
                  category: categories[0],
                  icon: AppIcons.sun,
                  sky: const [Color(0xFF8A6220), Color(0xFF3F6B4C)]),
              _DailyCard(
                  category: categories[1],
                  icon: AppIcons.moon,
                  sky: const [Color(0xFF14303B), Color(0xFF12493B)]),
            ];
            if (large) {
              return Column(children: [
                cards[0],
                const SizedBox(height: 12),
                cards[1],
              ]);
            }
            return IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[1]),
                  ]),
            );
          }),
          const SizedBox(height: 20),
          SettingsCard(children: [
            for (var index = 2; index < categories.length; index++)
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Icon(categoryIcons[index],
                    color: Theme.of(context).colorScheme.primary),
                title: Text(ar ? categories[index].$2 : categories[index].$3,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const AppDisclosureIndicator(),
                onTap: () => openAzkar(context, categories[index].$1),
              ),
          ]),
        ]),
      ),
    );
  }
}

/// Opens one azkar collection by its file name.
Future<void> openAzkar(BuildContext context, String id) {
  ProductAnalytics.instance.track(ProductEvent.azkarCategoryOpened);
  return Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => _AzkarDetail(
              category: AzkarPage.categories
                  .firstWhere((category) => category.$1 == id))));
}

class _DailyCard extends StatelessWidget {
  const _DailyCard(
      {required this.category, required this.icon, required this.sky});
  final (String, String, String) category;
  final IconData icon;
  final List<Color> sky;

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Material(
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: sky)),
        child: InkWell(
          onTap: () => openAzkar(context, category.$1),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: const Color(0xFFF2D9A6), size: 30),
              const SizedBox(height: 26),
              Text(ar ? category.$2 : category.$3,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _AzkarDetail extends StatefulWidget {
  const _AzkarDetail({required this.category});
  final (String, String, String) category;
  @override
  State<_AzkarDetail> createState() => _AzkarDetailState();
}

class _AzkarDetailState extends State<_AzkarDetail> {
  late final Future<List<dynamic>> entries = _load();
  final Map<int, int> counts = {};
  bool get daily => const {'azkar-sabah', 'azkar-masaa', 'morning_evening'}
      .contains(widget.category.$1);
  String countKey(int index) {
    final now = DateTime.now();
    final day = '${now.year}-${now.month}-${now.day}';
    return 'azkar_${widget.category.$1}_${day}_$index';
  }

  Future<List<dynamic>> _load() async {
    final raw = jsonDecode(await rootBundle
        .loadString('assets/data/azkar/${widget.category.$1}.json'));
    final data = raw is List
        ? raw
        : (raw is Map && raw['data'] is List
            ? raw['data'] as List
            : <dynamic>[]);
    if (daily) {
      final prefs = await SharedPreferences.getInstance();
      for (var index = 0; index < data.length; index++) {
        counts[index] = prefs.getInt(countKey(index)) ?? 0;
      }
    }
    return data;
  }

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? widget.category.$2 : widget.category.$3)),
      body: FutureBuilder<List<dynamic>>(
          future: entries,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Text(ar
                      ? 'تعذر قراءة الأذكار المحلية'
                      : 'Unable to read offline Azkar'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = snapshot.data!.whereType<Map>().toList();
            return _content(items, ar);
          }),
    );
  }

  static int _target(Map item) => int.tryParse('${item['repeat'] ?? 1}') ?? 1;

  Future<void> _count(List<Map> items, int index) async {
    final count = (counts[index] ?? 0) + 1;
    final done = count >= _target(items[index]);
    setState(() => counts[index] = count);
    done ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
    ProductAnalytics.instance.track(ProductEvent.azkarCounted);
    if (daily) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(countKey(index), count);
    }
  }

  Future<void> _reset(int length) async {
    setState(counts.clear);
    if (!daily) return;
    final prefs = await SharedPreferences.getInstance();
    for (var index = 0; index < length; index++) {
      await prefs.remove(countKey(index));
    }
  }

  Widget _content(List<Map> items, bool ar) {
    final finished = [
      for (final (index, item) in items.indexed)
        if ((counts[index] ?? 0) >= _target(item)) index
    ].length;
    final colors = Theme.of(context).colorScheme;
    return Column(children: [
      LinearProgressIndicator(
        value: items.isEmpty ? 0 : finished / items.length,
        minHeight: 5,
        backgroundColor: colors.primary.withValues(alpha: .12),
        semanticsLabel: ar ? 'تقدم الأذكار' : 'Azkar progress',
      ),
      Expanded(
        child: ReadableContent(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
            itemCount: items.length + 1,
            itemBuilder: (context, index) => index == items.length
                ? _footer(finished, items.length, ar)
                : _dhikr(items, index, ar),
          ),
        ),
      ),
    ]);
  }

  Widget _footer(int finished, int total, bool ar) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(children: [
          Text(
              finished == total
                  ? (ar ? 'تقبّل الله منك' : 'May Allah accept it')
                  : (ar
                      ? 'أتممت $finished من $total'
                      : '$finished of $total done'),
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          if (counts.values.any((count) => count > 0))
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
              onPressed: () => _reset(total),
              icon: Icon(AppIcons.reset),
              label: Text(ar ? 'ابدأ من جديد' : 'Start over'),
            ),
        ]),
      );

  Widget _dhikr(List<Map> items, int index, bool ar) {
    final item = items[index];
    final text =
        '${item['zekr'] ?? item['content'] ?? item['arabic'] ?? item['text'] ?? ''}';
    final target = _target(item);
    final count = counts[index] ?? 0;
    final done = count >= target;
    final colors = Theme.of(context).colorScheme;
    final countAction = done ? null : () => _count(items, index);
    final bless = '${item['bless'] ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: done
            ? Color.alphaBlend(
                colors.primary.withValues(alpha: .08), colors.surface)
            : colors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        // The whole card counts, so the thumb never has to aim. Screen readers
        // use the labelled button instead.
        child: InkWell(
          excludeFromSemantics: true,
          onTap: countAction,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(text,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 23,
                          height: 1.85,
                          color: colors.onSurface)),
                  if (bless.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(bless,
                        textDirection: TextDirection.rtl,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontSize: 14, height: 1.5)),
                  ],
                  const SizedBox(height: 12),
                  Semantics(
                    button: true,
                    enabled: !done,
                    label: done
                        ? (ar ? 'اكتمل الذكر' : 'Dhikr completed')
                        : (ar ? 'تسجيل تكرار الذكر' : 'Count this dhikr'),
                    value: ar ? '$count من $target' : '$count of $target',
                    onTap: countAction,
                    child: ExcludeSemantics(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            disabledBackgroundColor:
                                colors.primary.withValues(alpha: .14),
                            disabledForegroundColor: colors.primary),
                        onPressed: countAction,
                        icon: Icon(done
                            ? Icons.check_rounded
                            : Icons.touch_app_outlined),
                        label:
                            Text(ar ? '$count من $target' : '$count / $target'),
                      ),
                    ),
                  ),
                ]),
          ),
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';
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
  static const categoryIcons = <IconData>[
    Icons.wb_sunny_outlined,
    Icons.nightlight_outlined,
    Icons.mosque_outlined,
    Icons.bed_outlined,
    Icons.brightness_4_outlined,
    Icons.volunteer_activism_outlined,
    Icons.restaurant_outlined,
    Icons.home_outlined,
    Icons.mosque_outlined,
    Icons.travel_explore_outlined,
    Icons.water_drop_outlined,
    Icons.shield_outlined,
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
                  : Icons.notifications_none),
              tooltip: defaultTargetPlatform == TargetPlatform.iOS
                  ? (ar ? 'أذكاري' : 'My dhikr')
                  : (ar ? 'تذكيراتي' : 'My reminders'),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PersonalRemindersPage())))
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              color: Theme.of(context).colorScheme.surface,
              child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Icon(categoryIcons[index],
                      color: Theme.of(context).colorScheme.primary),
                  title: Text(ar ? category.$2 : category.$3,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const AppDisclosureIndicator(),
                  onTap: () {
                    ProductAnalytics.instance
                        .track(ProductEvent.azkarCategoryOpened);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => _AzkarDetail(category: category)));
                  }));
        },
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
            return ListView.builder(
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final item = snapshot.data![index];
                  if (item is! Map) return const SizedBox.shrink();
                  final text = (item['zekr'] ??
                          item['content'] ??
                          item['arabic'] ??
                          item['text'] ??
                          '')
                      .toString();
                  final target = int.tryParse('${item['repeat'] ?? 1}') ?? 1;
                  final count = counts[index] ?? 0;
                  final VoidCallback? countAction = count >= target
                      ? null
                      : () async {
                          setState(() => counts[index] = count + 1);
                          ProductAnalytics.instance
                              .track(ProductEvent.azkarCounted);
                          if (daily) {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setInt(countKey(index), count + 1);
                          }
                        };
                  return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(text,
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 23,
                                      height: 1.8)),
                              if (item['bless'] != null)
                                Text(item['bless'].toString(),
                                    textDirection: TextDirection.rtl),
                              Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Semantics(
                                    button: true,
                                    enabled: countAction != null,
                                    label: countAction == null
                                        ? (ar
                                            ? 'اكتمل الذكر'
                                            : 'Dhikr completed')
                                        : (ar
                                            ? 'تسجيل تكرار الذكر'
                                            : 'Count this dhikr'),
                                    value: ar
                                        ? '$count من $target'
                                        : '$count of $target',
                                    onTap: countAction,
                                    child: ExcludeSemantics(
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                            minimumSize: const Size(64, 44)),
                                        onPressed: countAction,
                                        icon: const Icon(Icons.touch_app),
                                        label: Text('$count / $target'),
                                      ),
                                    ),
                                  )),
                            ]),
                      ));
                });
          }),
    );
  }
}

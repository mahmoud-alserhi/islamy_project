import 'dart:async';
import 'dart:convert';
import 'dart:ui' show LocaleStringAttribute;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show AttributedString;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/features/khatma/khatma_plan.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';
import 'package:islamy/core/analytics/product_analytics.dart';

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});
  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  late final Future<List<dynamic>> chapters = _loadChapters();
  final Future<SharedPreferences> preferences = SharedPreferences.getInstance();
  String query = '';
  bool _searchTracked = false;
  Future<void> _openReader(int initialPage) async {
    await Get.to(() => MushafReader(initialPage: initialPage));
    if (mounted) setState(() {});
  }

  Future<List<dynamic>> _loadChapters() async => jsonDecode(
          await rootBundle.loadString('assets/data/quran/pages/meta.json'))
      as List<dynamic>;

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'المصحف الكريم' : 'The Holy Quran')),
      body: FutureBuilder<List<dynamic>>(
          future: chapters,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Text(
                      ar ? 'تعذر فتح المصحف' : 'Could not open the mushaf'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final chapters = snapshot.data!.cast<Map<String, dynamic>>();
            final filtered = chapters
                .where((s) => '${s['name']} ${s['transliteration']} ${s['id']}'
                    .toLowerCase()
                    .contains(query.toLowerCase()))
                .toList();
            return ReadableContent(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                  TextField(
                      onChanged: (v) {
                        if (!_searchTracked && v.trim().isNotEmpty) {
                          ProductAnalytics.instance
                              .track(ProductEvent.surahSearchUsed);
                          _searchTracked = true;
                        }
                        setState(() => query = v);
                      },
                      decoration: InputDecoration(
                          hintText: ar ? 'ابحث عن سورة' : 'Search surahs',
                          prefixIcon: Icon(AppIcons.search),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12))),
                  const SizedBox(height: 14),
                  Card(
                      elevation: 0,
                      margin: EdgeInsets.zero,
                      child: FutureBuilder<SharedPreferences>(
                          future: preferences,
                          builder: (context, prefs) => ListTile(
                                leading: Icon(AppIcons.bookmark,
                                    color:
                                        Theme.of(context).colorScheme.primary),
                                title: Text(
                                    ar ? 'متابعة القراءة' : 'Continue reading'),
                                subtitle: Text(prefs.hasData
                                    ? '${ar ? 'صفحة' : 'Page'} ${prefs.data!.getInt('mushaf_last_page') ?? 1}'
                                    : (ar ? 'جارٍ التحميل' : 'Loading')),
                                trailing: const AppDisclosureIndicator(),
                                onTap: () async {
                                  ProductAnalytics.instance.track(
                                      ProductEvent.mushafContinueReading);
                                  await _openReader((await preferences)
                                          .getInt('mushaf_last_page') ??
                                      1);
                                },
                              ))),
                  const SizedBox(height: 14),
                  ...filtered.map((s) => Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 5),
                        leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: .1),
                            child: Text('${s['id']}',
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary))),
                        title: Text(
                            ar ? '${s['name']}' : '${s['transliteration']}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(ar
                            ? '${s['total_verses']} آية · صفحة ${s['start_page']}'
                            : '${s['total_verses']} verses · Page ${s['start_page']}'),
                        trailing: const AppDisclosureIndicator(),
                        onTap: () {
                          ProductAnalytics.instance
                              .track(ProductEvent.mushafSurahOpened);
                          _openReader(s['start_page'] as int);
                        },
                      ))),
                ]));
          }),
    );
  }
}

class MushafReader extends StatefulWidget {
  const MushafReader({super.key, required this.initialPage});
  final int initialPage;
  @override
  State<MushafReader> createState() => _MushafReaderState();
}

String _mushafPageAsset(int page) => page <= 2
    ? 'assets/data/quran/opening_pages/$page.png'
    : 'assets/data/quran/page_images_kfgqpc/$page.png';

Map<String, String> _indexTafsir(String source) {
  final items = jsonDecode(source) as List<dynamic>;
  return {
    for (final raw in items)
      if (raw is Map<String, dynamic>)
        '${raw['number']}:${raw['aya']}': '${raw['text'] ?? ''}',
  };
}

Future<Map<String, String>> loadOfflineTafsirIndex() async => compute(
    _indexTafsir,
    await rootBundle.loadString('assets/data/tafseer/muyassar.json'));

class _MushafReaderState extends State<MushafReader> {
  late int page = widget.initialPage.clamp(1, 604);
  late final PageController controller = PageController(initialPage: page - 1);
  final Map<int, Future<Map<String, dynamic>>> cache = {};
  late final Future<Map<String, String>> tafsirIndex = loadOfflineTafsirIndex();

  @override
  void initState() {
    super.initState();
    ProductAnalytics.instance.track(ProductEvent.mushafOpened);
    ProductAnalytics.instance.track(ProductEvent.mushafPageViewed);
    unawaited(_saveLastPage());
  }

  Future<void> _saveLastPage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('mushaf_last_page', page);
  }

  Future<Map<String, dynamic>> load(int number) => cache.putIfAbsent(
      number,
      () async => jsonDecode(await rootBundle.loadString(
              'assets/data/quran/pages/page-${number.toString().padLeft(3, '0')}.json'))
          as Map<String, dynamic>);

  Future<void> change(int index) async {
    final left = page;
    setState(() => page = index + 1);
    // Turning forward means the page was read, which moves the khatma plan.
    if (page == left + 1) unawaited(khatmaPlan.pageTurned(left));
    ProductAnalytics.instance.track(ProductEvent.mushafPageViewed);
    for (final neighbor in [page - 1, page + 1]) {
      if (neighbor >= 1 && neighbor <= 604 && mounted) {
        precacheImage(AssetImage(_mushafPageAsset(neighbor)), context);
      }
    }
    await _saveLastPage();
  }

  @override
  void dispose() {
    // The last page has nothing after it to turn to.
    if (page == mushafPages) unawaited(khatmaPlan.pageTurned(page));
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'المصحف الكريم' : 'Mushaf'), actions: [
        IconButton(
            tooltip: ar ? 'التفسير والترجمة' : 'Tafsir and translation',
            icon: Icon(AppIcons.commentary),
            onPressed: () => _showCommentary(context, ar)),
        Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
                child: Text('$page / 604',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600))))
      ]),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: PageView.builder(
          controller: controller,
          itemCount: 604,
          onPageChanged: change,
          itemBuilder: (context, index) =>
              _MushafImagePage(page: index + 1, data: load(index + 1)),
        ),
      ),
      bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(children: [
                TextButton.icon(
                    onPressed: page > 1
                        ? () => controller.animateToPage(page - 2,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                    label: Text(ar ? 'السابقة' : 'Previous')),
                const Spacer(),
                TextButton.icon(
                    onPressed: page < 604
                        ? () => controller.animateToPage(page,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                    label: Text(ar ? 'التالية' : 'Next')),
              ]))),
    );
  }

  Future<void> _showCommentary(BuildContext context, bool ar) async {
    ProductAnalytics.instance.track(ProductEvent.mushafCommentaryOpened);
    final current = page;
    final commentary = _commentary(current);
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
            child: FractionallySizedBox(
                heightFactor: .82,
                child: FutureBuilder<List<(String, String, String)>>(
                    future: commentary,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                            child: Text(ar
                                ? 'تعذّر تحميل التفسير'
                                : 'Could not load commentary'));
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return ListView(
                          padding: const EdgeInsets.all(18),
                          children: [
                            Text(
                                ar
                                    ? 'التفسير والترجمة · صفحة $current'
                                    : 'Tafsir and translation · Page $current',
                                style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 14),
                            for (final item in snapshot.data!)
                              Card(
                                  elevation: 0,
                                  child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Text(item.$1,
                                                style: TextStyle(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .primary,
                                                    fontWeight:
                                                        FontWeight.w700)),
                                            const SizedBox(height: 8),
                                            if (ar) ...[
                                              Text('التفسير الميسر',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelLarge),
                                              Text(item.$3,
                                                  textDirection:
                                                      TextDirection.rtl,
                                                  style: const TextStyle(
                                                      fontFamily: 'Amiri',
                                                      fontSize: 19,
                                                      height: 1.6)),
                                              const SizedBox(height: 12),
                                            ],
                                            Text(
                                                ar
                                                    ? 'English translation'
                                                    : 'Translation',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelLarge),
                                            Text(item.$2,
                                                textDirection:
                                                    TextDirection.ltr,
                                                style: const TextStyle(
                                                    height: 1.5)),
                                            if (!ar) ...[
                                              const SizedBox(height: 12),
                                              Text('التفسير الميسر',
                                                  textDirection:
                                                      TextDirection.rtl,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelLarge),
                                              Text(item.$3,
                                                  textDirection:
                                                      TextDirection.rtl,
                                                  style: const TextStyle(
                                                      fontFamily: 'Amiri',
                                                      fontSize: 19,
                                                      height: 1.6)),
                                            ],
                                          ]))),
                          ]);
                    }))));
  }

  Future<List<(String, String, String)>> _commentary(int pageNumber) async {
    final data = await load(pageNumber);
    final verses = data['verses'] as List<dynamic>;
    final commentary = await tafsirIndex;
    final chapters = <int, Map<String, dynamic>>{};
    final result = <(String, String, String)>[];
    for (final raw in verses) {
      final verse = raw as Map<String, dynamic>;
      final surah = verse['surah_number'] as int;
      final ayah = verse['ayah_number'] as int;
      final chapter = chapters[surah] ??= jsonDecode(await rootBundle
              .loadString('assets/data/quran/chapters/en/$surah.json'))
          as Map<String, dynamic>;
      final translation = ((chapter['verses'] as List<dynamic>)[ayah - 1]
          as Map<String, dynamic>)['text'] as String;
      result
          .add(('$surah:$ayah', translation, commentary['$surah:$ayah'] ?? ''));
    }
    return result;
  }
}

class _MushafImagePage extends StatelessWidget {
  const _MushafImagePage({required this.page, required this.data});
  final int page;
  final Future<Map<String, dynamic>> data;

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: data,
        builder: (context, snapshot) {
          final verses = snapshot.data?['verses'] as List<dynamic>? ?? [];
          final spokenText = verses.map((raw) {
            final verse = raw as Map<String, dynamic>;
            final words = verse['words'] as List<dynamic>;
            return words
                .map((word) => (word as Map<String, dynamic>)['text'])
                .join(' ');
          }).join(' ');
          final ar = Get.locale?.languageCode == 'ar';
          final prefix = '${ar ? 'صفحة' : 'Page'} $page.';
          final label = spokenText.isEmpty ? prefix : '$prefix $spokenText';
          return Semantics(
            attributedLabel: AttributedString(label, attributes: [
              if (spokenText.isNotEmpty)
                LocaleStringAttribute(
                    range:
                        TextRange(start: prefix.length + 1, end: label.length),
                    locale: const Locale('ar')),
            ]),
            textDirection: TextDirection.rtl,
            child: ExcludeSemantics(child: _image()),
          );
        },
      );

  Widget _image() => Container(
        // Matches the opaque white page scans so no band shows around them.
        color: Colors.white,
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: Image.asset(
              _mushafPageAsset(page),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (context, error, stack) => Center(
                  child: Text(Get.locale?.languageCode == 'ar'
                      ? 'تعذّر عرض الصفحة $page'
                      : 'Page $page unavailable')),
            ),
          ),
        ),
      );
}

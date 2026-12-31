import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/features/localization/presentation/pages/change_language_page.dart';
import 'package:islamy/features/azkar/data/dhikr_strip.dart';
import 'package:islamy/features/khatma/khatma_page.dart';
import 'package:islamy/features/prayer/presentation/pages/adhan_settings_page.dart';
import 'package:islamy/features/calendar/hijri_calendar_page.dart';
import 'package:islamy/features/prayer/presentation/pages/calculation_page.dart';
import 'package:islamy/features/qiblahCompass/presentation/pages/q_new.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'المزيد' : 'More')),
      body: ReadableContent(
          child: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: ColorResource.primary,
                borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              Image.asset('assets/images/logoApp.png', height: 50, width: 50),
              const SizedBox(width: 16),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(ar ? 'إسلامي' : 'Islamy',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w700)),
                    Text(ar ? 'رفيقك اليومي للعبادة' : 'Your daily companion',
                        style: const TextStyle(color: Color(0xFFD7E9DE))),
                  ])),
            ])),
        const SizedBox(height: 28),
        _section(context, ar ? 'التفضيلات' : 'Preferences', [
          _item(
              context,
              ar ? 'اللغة' : 'Language',
              ar ? 'العربية والإنجليزية' : 'Arabic and English',
              AppIcons.language, () {
            ProductAnalytics.instance
                .track(ProductEvent.languageSettingsOpened);
            Get.to(() => const ChangeLanguagePage());
          }),
        ]),
        const SizedBox(height: 24),
        _section(context, ar ? 'العبادة اليومية' : 'Daily practice', [
          _item(
              context,
              ar ? 'اتجاه القبلة' : 'Qiblah direction',
              ar ? 'البوصلة' : 'Compass',
              AppIcons.qiblah,
              () => Get.to(() => const QiblaScreen())),
          _item(
              context,
              ar ? 'الموقع ومواقيت الصلاة' : 'Location and prayer times',
              ar ? 'المدينة ومواقيت اليوم' : "City and today's times",
              AppIcons.location,
              () => Get.find<BottomNavController>().onItemTapped(2)),
          _item(
              context,
              ar ? 'حساب المواقيت' : 'Prayer calculation',
              ar
                  ? 'المذهب وتعديل الدقائق ونظام الساعة'
                  : 'School, minute changes and clock style',
              AppIcons.settings,
              () => Get.to(() => const CalculationPage())),
          _item(
              context,
              ar ? 'التقويم الهجري' : 'Hijri calendar',
              ar
                  ? 'رمضان والأعياد والأيام البيض'
                  : 'Ramadan, Eids and white days',
              AppIcons.calendar,
              () => Get.to(() => const HijriCalendarPage())),
          _item(
              context,
              ar ? 'الأذان والتنبيهات' : 'Adhan and alerts',
              ar ? 'الصوت والمواعيد وتجربة الأذان' : 'Voice, times and a test',
              AppIcons.notifications,
              () => Get.to(() => const AdhanSettingsPage())),
          _item(
              context,
              ar ? 'الختمة' : 'Khatma',
              ar ? 'وردك اليومي وتقدمك' : 'Your daily portion and progress',
              AppIcons.quran,
              () => Get.to(() => const KhatmaPage())),
          _item(
              context,
              DhikrStrip.supported
                  ? (ar ? 'شريط الذكر' : 'Dhikr strip')
                  : (ar ? 'أذكاري' : 'My dhikr'),
              DhikrStrip.supported
                  ? (ar ? 'ذكر عند كل فتح للهاتف' : 'A dhikr at each unlock')
                  : (ar
                      ? 'إدارة الأذكار والأدعية المحفوظة'
                      : 'Manage saved dhikr and duas'),
              AppIcons.azkar,
              () => Get.toNamed('/personal_reminders')),
        ]),
        const SizedBox(height: 24),
        _section(context, ar ? 'عن التطبيق' : 'About', [
          _item(
              context,
              ar ? 'عن المصحف' : 'About the mushaf',
              ar ? 'المصدر والقراءة دون اتصال' : 'Source and offline reading',
              AppIcons.info, () {
            ProductAnalytics.instance.track(ProductEvent.mushafAboutOpened);
            Get.to(() => const MushafAboutPage());
          }),
          _item(
              context,
              ar ? 'الخصوصية' : 'Privacy',
              ar
                  ? 'كيف تُستخدم بياناتك على الجهاز'
                  : 'How your data is used on device',
              AppIcons.shield, () {
            ProductAnalytics.instance.track(ProductEvent.privacyOpened);
            Get.to(() => const PrivacyPage());
          }),
          _item(
              context,
              ar ? 'التراخيص' : 'Licences',
              ar
                  ? 'المصادر والبرمجيات المفتوحة'
                  : 'Content sources and open-source software',
              AppIcons.copy,
              () => showLicensePage(
                  context: context,
                  applicationName: ar ? 'إسلامي' : 'Islamy',
                  applicationIcon: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Image.asset('assets/images/logoApp.png', height: 64),
                  ))),
        ]),
        const SizedBox(height: 16),
      ])),
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> items) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 12, bottom: 8),
          child: Text(title,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  )),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            child: Column(children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 64),
                    child: Divider(
                        height: 1, color: Theme.of(context).dividerColor),
                  ),
                items[i],
              ],
            ]),
          ),
        ),
      ]);

  Widget _item(BuildContext context, String title, String subtitle,
          IconData icon, VoidCallback onTap) =>
      ListTile(
          minVerticalPadding: 14,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const AppDisclosureIndicator(size: 20),
          onTap: onTap);
}

class MushafAboutPage extends StatelessWidget {
  const MushafAboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'عن المصحف' : 'About the mushaf')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(ar ? 'صفحات المصحف' : 'Mushaf pages',
              style: textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(
            ar
                ? 'يحتوي التطبيق على صفحات المصحف المدني كاملة، ٦٠٤ صفحات برواية حفص عن عاصم. تُحفظ الصفحات داخل التطبيق لتعمل دون اتصال بالإنترنت.'
                : 'The complete 604-page Madani Mushaf in the Hafs recitation is included in the app and available offline.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 28),
          Text(ar ? 'مصدر الصفحات' : 'Page source',
              style: textTheme.titleLarge),
          const SizedBox(height: 10),
          Text(
            ar
                ? 'أصل رسوم الصفحات من مجمع الملك فهد لطباعة المصحف الشريف. الصفحات ٣–٦٠٤ مشتقة من ملفات Quran.ws المتجهية، والصفحتان الافتتاحيتان من ملفات المجمع المتجهية.'
                : 'Page artwork originates from the King Fahd Glorious Quran Printing Complex. Pages 3–604 are rendered from Quran.ws vector files; the opening spread is rendered from the Complex’s vector files.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          SelectableText(
              'dm.qurancomplex.gov.sa/rights/\nquran.ws/docs/reference/licensing/',
              style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    final theme = Theme.of(context).textTheme;
    final sections = ar
        ? <(String, String)>[
            (
              'الموقع',
              'يُستخدم موقعك، بعد موافقتك، لحساب مواقيت الصلاة واتجاه القبلة على جهازك. يُحفظ آخر موقع معروف على الجهاز حتى تبقى المواقيت والأذان عند تعذر تحديد الموقع. يمكنك اختيار مدينة يدويًا بدلًا منه وإيقاف الإذن من إعدادات النظام.'
            ),
            (
              'الحركة والخطوات',
              'قراءة عدد الخطوات اختيارية لودجت الصلاة، وتتطلب إذن الحركة. لا تُستخدم هذه البيانات خارج الودجت.'
            ),
            (
              'التنبيهات',
              defaultTargetPlatform == TargetPlatform.android
                  ? 'تُجدول تنبيهات الصلاة محليًا بعد موافقتك، ويعمل الأذان على صوت المنبّه. شريط الذكر اختياري، ويحتاج إذن الظهور فوق التطبيقات وخدمة بالخلفية تعرف فقط متى فُتح الهاتف.'
                  : 'تُجدول تنبيهات الصلاة محليًا بعد موافقتك. يمكنك إيقافها داخل التطبيق أو من إعدادات النظام. الأذكار المحفوظة لا ترسل تنبيهات.'
            ),
            (
              'البيانات المحفوظة',
              'تُحفظ تفضيلاتك وآخر صفحة قرأتها وتقدم الختمة والأذكار والتسبيح وسجل صلواتك على جهازك. لا يتطلب التطبيق حسابًا، ولا يرسل هذه البيانات إلى خادم تابع له.'
            ),
            (
              'الاحتفاظ والحذف',
              'تبقى بيانات القراءة والأذكار والإعدادات محليًا ما دام التطبيق مثبتًا. تُحذف أعداد التحليلات بعد ٣٠ يومًا، ويؤدي إيقافها إلى مسحها فورًا. لإزالة بقية بيانات التطبيق احذفه من جهازك؛ قد تبقى نسخة ضمن نسخ النظام الاحتياطية بحسب إعدادات جهازك.'
            ),
            (
              'سحب الموافقة والمشاركة',
              'يمكنك إيقاف التحليلات هنا، وسحب أذونات الموقع والحركة والتنبيهات من إعدادات الجهاز. لا يرسل التطبيق بياناتك إلى شبكة إعلانات أو خدمة تحليلات خارجية.'
            ),
          ]
        : <(String, String)>[
            (
              'Location',
              'With your permission, location is used on your device to calculate prayer times and Qiblah direction. The last known location is kept on the device, so times and the adhan keep working without a fix. You can choose a city manually instead and revoke permission in system settings.'
            ),
            (
              'Motion and steps',
              'Step count is optional for the prayer widget and requires Motion permission. It is used only in the widget.'
            ),
            (
              'Notifications',
              defaultTargetPlatform == TargetPlatform.android
                  ? 'Prayer alerts are scheduled locally after permission, and the adhan uses the alarm volume. The dhikr strip is optional. It needs overlay permission and a background service that only learns when the phone is unlocked.'
                  : 'Prayer alerts are scheduled locally after permission. You can turn them off in the app or system settings. Saved dhikr does not send alerts.'
            ),
            (
              'Stored data',
              'Your preferences, last read page, khatma and dhikr progress, tasbeeh count, and prayer log are stored on your device. The app requires no account and sends none of this data to its own server.'
            ),
            (
              'Retention and deletion',
              'Reading progress, dhikr, and settings remain on your device while the app is installed. Analytics totals expire after 30 days and are erased immediately when you turn analytics off. Uninstall the app to remove its other local data; system backups may retain a copy according to your device settings.'
            ),
            (
              'Revoking consent and sharing',
              'Turn off analytics here, or revoke location, Motion, and notification permissions in system settings. The app does not send your data to an advertising network or an external analytics service.'
            ),
          ];
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'الخصوصية' : 'Privacy')),
      body: ReadableContent(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AnimatedBuilder(
              animation: ProductAnalytics.instance,
              builder: (context, _) => SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title:
                    Text(ar ? 'تحليلات استخدام التطبيق' : 'Product analytics'),
                subtitle: Text(ar
                    ? 'اختيارية. تُحفظ أعداد استخدام الميزات يوميًا على جهازك لمدة ٣٠ يومًا، دون نصوص أو موقع أو معرّف أو إرسال تلقائي.'
                    : 'Optional. Daily feature-use totals stay on this device for 30 days, without text, location, identifiers, or automatic upload.'),
                value: ProductAnalytics.instance.enabled,
                onChanged: ProductAnalytics.instance.setEnabled,
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(
                    text: ProductAnalytics.instance.reportJson()));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(ar
                          ? 'نُسخ ملخص التحليلات إلى الحافظة'
                          : 'Analytics summary copied')));
                }
              },
              icon: Icon(AppIcons.copy),
              label: Text(ar ? 'نسخ ملخص التحليلات' : 'Copy analytics summary'),
            ),
            const SizedBox(height: 24),
            for (final section in sections) ...[
              Text(section.$1, style: theme.titleLarge),
              const SizedBox(height: 8),
              Text(section.$2, style: theme.bodyLarge),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }
}

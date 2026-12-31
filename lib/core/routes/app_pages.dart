import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/features/azkar/presentation/pages/azkar_page.dart';
import 'package:islamy/features/azkar/presentation/pages/personal_reminders_page.dart';
import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/main_shell.dart';
import 'package:islamy/features/setup/setup_page.dart';

part 'app_routes.dart';

abstract class AppPages {
  static const initial = Routes.homeScreen;

  static final List<GetPage> routes = [
    GetPage(
      name: _Paths.homeScreen,
      page: () => const MainShell(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => HomeController());
      }),
      transition: Transition.topLevel,
    ),
    GetPage(
      name: _Paths.quranScreen,
      page: () => const MainShell(initialIndex: 1),
      transition: Transition.topLevel,
    ),
    GetPage(
      name: _Paths.prayerScreen,
      page: () => const MainShell(initialIndex: 2),
      transition: Transition.topLevel,
    ),
    GetPage(
      name: _Paths.profileScreen,
      page: () => const MainShell(initialIndex: 3),
      transition: Transition.topLevel,
    ),
    GetPage(
      name: _Paths.tasbeehScreen,
      page: () {
        ProductAnalytics.instance.track(ProductEvent.tasbeehOpened);
        return TasbeehPage();
      },
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: _Paths.azkarScreen,
      page: () {
        ProductAnalytics.instance.track(ProductEvent.azkarOpened);
        return const AzkarPage();
      },
      transition: Transition.fadeIn,
    ),
    GetPage(name: _Paths.setupScreen, page: () => const SetupPage()),
    GetPage(
        name: '/personal_reminders', page: () => const PersonalRemindersPage()),
  ];
}

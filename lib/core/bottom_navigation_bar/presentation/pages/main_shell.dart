import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/pages/bottom_navigation.dart';
import 'package:islamy/features/home/presentation/pages/home_page.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';
import 'package:islamy/features/prayer/presentation/pages/prayer_times_page.dart';
import 'package:islamy/features/profile/presentation/pages/profile_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final BottomNavController navigation = Get.find<BottomNavController>();
  final pages = const [
    HomePage(),
    QuranPage(),
    PrayerTimesPage(),
    ProfilePage()
  ];
  final visited = <int>{};

  @override
  void initState() {
    super.initState();
    navigation.setIndex(widget.initialIndex);
    visited.add(widget.initialIndex);
  }

  Widget _page(int index) {
    visited.add(index);
    return IndexedStack(
        index: index,
        children: List.generate(pages.length,
            (i) => visited.contains(i) ? pages[i] : const SizedBox.shrink()));
  }

  @override
  Widget build(BuildContext context) {
    final wide = Theme.of(context).platform == TargetPlatform.iOS &&
        MediaQuery.sizeOf(context).width >= 700;
    if (wide) {
      final ar = Get.locale?.languageCode == 'ar';
      final labels = ar
          ? ['الرئيسية', 'المصحف', 'الصلاة', 'المزيد']
          : ['Home', 'Mushaf', 'Prayer', 'More'];
      const icons = [
        CupertinoIcons.house,
        CupertinoIcons.book,
        CupertinoIcons.clock,
        CupertinoIcons.square_grid_2x2,
      ];
      const selectedIcons = [
        CupertinoIcons.house_fill,
        CupertinoIcons.book_fill,
        CupertinoIcons.clock_fill,
        CupertinoIcons.square_grid_2x2_fill,
      ];
      return Scaffold(
        body: SafeArea(
          child: Obx(() {
            final index = navigation.currentIndex.value;
            return Row(children: [
              NavigationRail(
                extended: true,
                minExtendedWidth: 220,
                backgroundColor: Theme.of(context).colorScheme.surface,
                indicatorColor: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: .12),
                selectedIconTheme:
                    IconThemeData(color: Theme.of(context).colorScheme.primary),
                selectedLabelTextStyle: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700),
                selectedIndex: index,
                onDestinationSelected: navigation.onItemTapped,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Image.asset('assets/images/logoApp.png',
                      width: 48, height: 48),
                ),
                destinations: List.generate(
                    4,
                    (i) => NavigationRailDestination(
                          icon: Icon(icons[i]),
                          selectedIcon: Icon(selectedIcons[i]),
                          label: Text(labels[i]),
                        )),
              ),
              VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
              Expanded(child: _page(index)),
            ]);
          }),
        ),
      );
    }
    return Scaffold(
      body: Obx(() => _page(navigation.currentIndex.value)),
      bottomNavigationBar: const CustomBottomNavigationBar(),
    );
  }
}

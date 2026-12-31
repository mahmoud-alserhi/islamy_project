import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/themes/color_resource.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  const CustomBottomNavigationBar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BottomNavController>();
    final ar = Get.locale?.languageCode == 'ar';
    final labels = ar
        ? ['الرئيسية', 'المصحف', 'الصلاة', 'المزيد']
        : ['Home', 'Mushaf', 'Prayer', 'More'];
    final icons = [
      Icons.house_outlined,
      Icons.menu_book_outlined,
      Icons.schedule_outlined,
      Icons.grid_view_outlined
    ];
    final selected = [
      Icons.house_rounded,
      Icons.menu_book_rounded,
      Icons.schedule_rounded,
      Icons.grid_view_rounded
    ];
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      const iosIcons = [
        CupertinoIcons.house,
        CupertinoIcons.book,
        CupertinoIcons.clock,
        CupertinoIcons.square_grid_2x2
      ];
      const iosSelected = [
        CupertinoIcons.house_fill,
        CupertinoIcons.book_fill,
        CupertinoIcons.clock_fill,
        CupertinoIcons.square_grid_2x2_fill
      ];
      return Obx(() => CupertinoTabBar(
            currentIndex: controller.currentIndex.value,
            onTap: controller.onItemTapped,
            activeColor: Theme.of(context).colorScheme.primary,
            inactiveColor: Theme.of(context).brightness == Brightness.dark
                ? ColorResource.mediumGrayDark
                : ColorResource.mediumGray,
            backgroundColor:
                Theme.of(context).colorScheme.surface.withValues(alpha: .96),
            items: List.generate(
                4,
                (i) => BottomNavigationBarItem(
                      icon: Icon(iosIcons[i], size: 23),
                      activeIcon: Icon(iosSelected[i], size: 23),
                      label: labels[i],
                    )),
          ));
    }
    return Obx(() => NavigationBar(
          height: 70,
          backgroundColor: Theme.of(context).colorScheme.surface,
          indicatorColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: .11),
          surfaceTintColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: controller.currentIndex.value,
          onDestinationSelected: controller.onItemTapped,
          destinations: List.generate(
              4,
              (i) => NavigationDestination(
                    icon: Icon(icons[i], size: 23),
                    selectedIcon: Icon(selected[i],
                        size: 23, color: Theme.of(context).colorScheme.primary),
                    label: labels[i],
                  )),
        ));
  }
}

import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';

class BottomNavController extends GetxController {
  final currentIndex = 0.obs;

  void onItemTapped(int index) {
    if (index < 0 || index > 3 || index == currentIndex.value) return;
    currentIndex.value = index;
    ProductAnalytics.instance.track([
      ProductEvent.tabHome,
      ProductEvent.tabMushaf,
      ProductEvent.tabPrayer,
      ProductEvent.tabMore,
    ][index]);
  }

  void setIndex(int index) {
    if (index >= 0 && index <= 3 && index != currentIndex.value) {
      currentIndex.value = index;
      ProductAnalytics.instance.track([
        ProductEvent.tabHome,
        ProductEvent.tabMushaf,
        ProductEvent.tabPrayer,
        ProductEvent.tabMore,
      ][index]);
    }
  }
}

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'package:islamy/features/home/presentation/controllers/home_controller.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';

class DependencyInjection {
  static Future<void> init() async {
    await Get.putAsync(() => GetStorage.init());
    Get.put(GetStorage());

    // تسجيل الكنترولرز الأساسية
    Get.put(BottomNavController(), permanent: true);
    Get.lazyPut(() => HomeController(), fenix: true);
  }
}

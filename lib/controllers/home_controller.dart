import 'package:get/get.dart';

class HomeController extends GetxController {
  final RxInt currentIndex = 0.obs;
  final RxInt notificationCount = 2.obs;
  final RxInt openReportsCount = 2.obs;
  final RxInt inProgressReportsCount = 1.obs;
  final RxInt resolvedReportsCount = 5.obs;

  void changePage(int index) {
    currentIndex.value = index;
  }

  void resetTab() {
    currentIndex.value = 0;
  }
}

import 'package:get/get.dart';

import 'draft_repository.dart';
import 'sync_service.dart';

/// Call once in main(), AFTER Firebase.initializeApp().
Future<void> initOfflineServices() async {
  final repo = await Get.putAsync(() => DraftRepository().init(), permanent: true);
  Get.put(SyncService(repo), permanent: true);
}
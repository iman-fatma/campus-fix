import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/notice_controller.dart';
import '../utils/ticket_ui.dart';
import 'notice_sheet.dart';
import 'widgets.dart'; // exports MaintenanceNotice

/// Bottom card on the home screen: the latest broadcast for this student.
class LatestNoticeCard extends StatelessWidget {
  const LatestNoticeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NoticesController>();

    return Obx(() {
      final n = c.latest;

      if (n == null) {
        return const MaintenanceNotice.empty();
      }

      return MaintenanceNotice(
        title: n.title,
        message: n.body,
        timeAgo: timeAgo(n.createdAt ?? DateTime.now()),
        onTap: () => showNoticeSheet(n),
      );
    });
  }
}
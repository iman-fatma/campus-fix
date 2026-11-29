import 'package:campus_fix/screens/report_detail%20_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:campus_fix/controllers/notification_controller.dart';
import '../controllers/reports_controller.dart';
import '../models/notification_model.dart';
import '../theme/app_theme.dart';
import '../utils/ticket_ui.dart';
import '../widgets/widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  void _open(NotificationModel n) {
    Get.find<NotificationsController>().markAsRead(n);

    // Jump to the related report if it is loaded.
    final reports = Get.find<ReportsController>();
    final ticket =
    reports.tickets.firstWhereOrNull((t) => t.id == n.complaintId);
    if (ticket != null) {
      Get.to(() => ReportDetailScreen(ticket: ticket));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NotificationsController>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Notifications',
          style: GoogleFonts.inter(
            color: AppTheme.primaryNavy,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Obx(() => controller.unreadCount == 0
              ? const SizedBox.shrink()
              : TextButton(
            onPressed: controller.markAllAsRead,
            child: Text(
              'Mark all read',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryNavy,
              ),
            ),
          )),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.notifications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.notifications_none_rounded,
                      size: 40, color: AppTheme.textMuted),
                  const SizedBox(height: 8),
                  Text(
                    'No notifications yet',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            );
          }

          final items = controller.notifications;
          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final n = items[i];
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _open(n),
                child: NotificationTile(
                  title: n.title,
                  body: n.body,
                  time: timeAgo(n.createdAt),
                  isUnread: !n.read,
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
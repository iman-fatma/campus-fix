import 'package:campus_fix/screens/report_detail%20_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:campus_fix/controllers/notification_controller.dart';
import '../controllers/reports_controller.dart';
import '../models/notification_model.dart';
import '../theme/app_theme.dart';
import '../utils/ticket_ui.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  void _open(NotificationModel n) {
    Get.find<NotificationsController>().markAsRead(n);

    // Jump to the related report if it is loaded.
    final reports = Get.find<ReportsController>();
    final ticket = reports.tickets.firstWhereOrNull(
          (t) => t.id == n.complaintId,
    );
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
        scrolledUnderElevation: 0,
        title: Text(
          'Notifications',
          style: TextStyle(
            color: AppTheme.primaryNavy,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Obx(
                () => AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: controller.unreadCount == 0
                  ? const SizedBox.shrink(key: ValueKey('none'))
                  : TextButton(
                key: const ValueKey('mark-all'),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  controller.markAllAsRead();
                },
                child: Text(
                  'Mark all read',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryNavy,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final items = controller.notifications;
          final Widget body;

          if (controller.isLoading.value && items.isEmpty) {
            body = const _SkeletonList(key: ValueKey('loading'));
          } else if (items.isEmpty) {
            body = const _EmptyNotifications(key: ValueKey('empty'));
          } else {
            body = ListView.builder(
              key: const ValueKey('list'),
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              // +1 because index 0 is the summary banner
              itemCount: items.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return FadeSlideIn(
                    child: _UnreadBanner(unread: controller.unreadCount),
                  );
                }
                final n = items[i - 1];
                return FadeSlideIn(
                  // Cap the delay so item 40 doesn't wait 2 seconds
                  delay: Duration(milliseconds: 50 * i.clamp(0, 8)),
                  child: PressableScale(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _open(n);
                    },
                    child: NotificationTile(
                      title: n.title,
                      body: n.body,
                      time: timeAgo(n.createdAt),
                      isUnread: !n.read,
                    ),
                  ),
                );
              },
            );
          }

          // Cross-fade between loading / empty / list
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: body,
          );
        }),
      ),
    );
  }
}

// ---------- UNREAD SUMMARY BANNER ----------
class _UnreadBanner extends StatelessWidget {
  final int unread;
  const _UnreadBanner({required this.unread});

  @override
  Widget build(BuildContext context) {
    final allRead = unread == 0;
    final accent = allRead ? const Color(0xFF16A34A) : AppTheme.primaryNavy;

    // AnimatedContainer animates colour changes automatically
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withAlpha(18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withAlpha(50)),
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Icon(
              allRead
                  ? Icons.check_circle_rounded
                  : Icons.notifications_active_rounded,
              key: ValueKey(allRead),
              color: accent,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                allRead
                    ? "You're all caught up"
                    : '$unread unread notification${unread == 1 ? '' : 's'}',
                key: ValueKey(unread),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- EMPTY STATE (swinging bell) ----------
class _EmptyNotifications extends StatefulWidget {
  const _EmptyNotifications({super.key});

  @override
  State<_EmptyNotifications> createState() => _EmptyNotificationsState();
}

class _EmptyNotificationsState extends State<_EmptyNotifications>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swing;

  @override
  void initState() {
    super.initState();
    _swing = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppTheme.primaryNavy.withAlpha(20),
                shape: BoxShape.circle,
              ),
              // RotationTransition uses "turns": 0.05 = 18 degrees
              child: RotationTransition(
                alignment: Alignment.topCenter, // swing from the top, like a bell
                turns: Tween<double>(begin: -0.05, end: 0.05).animate(
                  CurvedAnimation(parent: _swing, curve: Curves.easeInOut),
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 46,
                  color: AppTheme.primaryNavy,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FadeSlideIn(
              delay: const Duration(milliseconds: 150),
              child: Column(
                children: [
                  Text(
                    'No notifications yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "We'll let you know when the status of\none of your reports changes.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- LOADING SKELETON ----------
class _SkeletonList extends StatefulWidget {
  const _SkeletonList({super.key});

  @override
  State<_SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<_SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _bar(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppTheme.borderLight,
      borderRadius: BorderRadius.circular(6),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1.0).animate(_pulse),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.borderLight,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(140, 12),
                    const SizedBox(height: 8),
                    _bar(double.infinity, 10),
                    const SizedBox(height: 6),
                    _bar(80, 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
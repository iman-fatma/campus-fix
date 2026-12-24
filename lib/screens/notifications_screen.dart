import 'package:campus_fix/screens/report_detail%20_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:campus_fix/controllers/notification_controller.dart';
import '../controllers/notice_controller.dart';
import '../controllers/reports_controller.dart';
import '../models/notification_model.dart';
import '../theme/app_theme.dart';
import '../utils/ticket_ui.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/notice_sheet.dart';
import '../widgets/widgets.dart';

/// One row of the combined list: a complaint alert or a broadcast notice.
class _Entry {
  final NotificationModel? complaint;
  final NoticeItem? notice;
  final DateTime time;

  _Entry.fromComplaint(NotificationModel n, this.time)
      : complaint = n,
        notice = null;

  _Entry.fromNotice(NoticeItem n, this.time)
      : notice = n,
        complaint = null;
}

DateTime _toDate(dynamic v) {
  if (v == null) return DateTime.now();
  if (v is DateTime) return v;
  if (v is Timestamp) return v.toDate();
  return DateTime.fromMillisecondsSinceEpoch(0);
}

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
    final noticesCtrl = Get.find<NoticesController>();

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
          final complaintItems = controller.notifications;
          final noticeItems = noticesCtrl.notices;

          // Complaint alerts and broadcast notices, newest first
          final entries = <_Entry>[
            for (final n in complaintItems)
              _Entry.fromComplaint(n, _toDate(n.createdAt)),
            for (final x in noticeItems)
              _Entry.fromNotice(x, x.createdAt ?? DateTime.now()),
          ]..sort((a, b) => b.time.compareTo(a.time));

          final Widget body;

          if ((controller.isLoading.value || noticesCtrl.isLoading.value) &&
              entries.isEmpty) {
            body = const _SkeletonList(key: ValueKey('loading'));
          } else if (entries.isEmpty) {
            body = const _EmptyNotifications(key: ValueKey('empty'));
          } else {
            body = ListView.builder(
              key: const ValueKey('list'),
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              // +1 because index 0 is the summary banner
              itemCount: entries.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return FadeSlideIn(
                    child: _UnreadBanner(unread: controller.unreadCount),
                  );
                }
                final e = entries[i - 1];
                // Cap the delay so item 40 doesn't wait 2 seconds
                final delay = Duration(milliseconds: 50 * i.clamp(0, 8));

                // Broadcast notice
                if (e.notice != null) {
                  final notice = e.notice!;
                  return FadeSlideIn(
                    delay: delay,
                    child: PressableScale(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        showNoticeSheet(notice);
                      },
                      child: _NoticeTile(
                        notice: notice,
                        time: timeAgo(notice.createdAt ?? DateTime.now()),
                      ),
                    ),
                  );
                }

                // Complaint alert (unchanged)
                final n = e.complaint!;
                return FadeSlideIn(
                  delay: delay,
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

// ---------- BROADCAST NOTICE TILE ----------
class _NoticeTile extends StatelessWidget {
  final NoticeItem notice;
  final String time;
  const _NoticeTile({required this.notice, required this.time});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFB45309);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.campaign_rounded, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'CAMPUS NOTICE',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: accent,
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notice.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    height: 1.3,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notice.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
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
                    "We'll let you know about campus notices and\nwhen one of your reports changes.",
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
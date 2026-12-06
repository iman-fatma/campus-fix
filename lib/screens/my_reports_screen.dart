import 'package:campus_fix/screens/report_detail%20_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/reports_controller.dart';
import '../models/complaint_draft.dart';
import '../services/draft_repository.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../utils/ticket_ui.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/widgets.dart';

class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reports = Get.find<ReportsController>();
    final repo = Get.find<DraftRepository>();
    final sync = Get.find<SyncService>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'My Reports',
          style: TextStyle(
            color: AppTheme.primaryNavy,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
          final drafts = repo.forUser(uid); // reading this makes Obx rebuild
          final tickets = reports.tickets;
          final nothingToShow = tickets.isEmpty && drafts.isEmpty;

          Widget body;
          if (reports.isLoading.value && nothingToShow) {
            body = const _SkeletonList(key: ValueKey('loading'));
          } else if (reports.errorMessage.value != null && nothingToShow) {
            body = _StatusView(
              key: const ValueKey('error'),
              icon: Icons.cloud_off_rounded,
              color: Colors.redAccent,
              title: 'Something went wrong',
              text: reports.errorMessage.value!,
            );
          } else if (nothingToShow) {
            body = const _StatusView(
              key: ValueKey('empty'),
              icon: Icons.assignment_outlined,
              color: Color(0xFF0369A1),
              title: 'No reports yet',
              text: 'You have not submitted any reports yet.\n'
                  'Pick a category on the home screen to report an issue.',
            );
          } else {
            body = _buildList(drafts, tickets, sync);
          }

          // Cross-fade between loading / empty / error / list states
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: body,
          );
        }),
      ),
    );
  }

  // ---------- LIST ----------
  Widget _buildList(
      List<ComplaintDraft> drafts,
      List<dynamic> tickets,
      SyncService sync,
      ) {
    // One running index keeps the stagger continuous across both sections
    int i = 0;

    return ListView(
      key: const ValueKey('list'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        FadeSlideIn(
          delay: Duration(milliseconds: 60 * i++),
          child: _SummaryCard(
            submitted: tickets.length,
            waiting: drafts.length,
          ),
        ),
        const SizedBox(height: 24),
        if (drafts.isNotEmpty) ...[
          _heading('Waiting to be sent', Icons.schedule_send_rounded),
          ...drafts.map(
                (d) => FadeSlideIn(
              delay: Duration(milliseconds: 60 * (i++).clamp(0, 8)),
              child: _draftCard(d, sync),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (tickets.isNotEmpty) ...[
          _heading('Submitted Maintenance Tickets', Icons.build_circle_outlined),
          ...tickets.map((t) {
            final style = TicketStatusStyle.of(t.status);
            return FadeSlideIn(
              // Key by ticket so a new ticket animates in, old ones don't replay
              key: ValueKey('ticket-${t.ticketNumber}'),
              delay: Duration(milliseconds: 60 * (i++).clamp(0, 8)),
              child: PressableScale(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Get.to(() => ReportDetailScreen(ticket: t));
                },
                child: TicketCard(
                  id: t.ticketNumber,
                  title: t.title,
                  status: style.label,
                  statusBg: style.bg,
                  statusColor: style.text,
                  date: timeAgo(t.createdAt),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _heading(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.primaryNavy.withAlpha(18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppTheme.primaryNavy),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _draftCard(ComplaintDraft d, SyncService sync) {
    final (label, bg, fg) = switch (d.status) {
      DraftStatus.uploading => (
      'Sending...',
      Colors.blue.shade50,
      Colors.blue.shade800,
      ),
      DraftStatus.failed => (
      'Failed - tap to retry',
      Colors.red.shade50,
      Colors.red.shade800,
      ),
      DraftStatus.pending => (
      sync.isOnline.value ? 'Waiting to send' : 'Waiting for internet',
      Colors.orange.shade50,
      Colors.orange.shade800,
      ),
    };

    return PressableScale(
      onTap: d.status == DraftStatus.failed
          ? () {
        HapticFeedback.mediumImpact();
        sync.retry(d);
      }
          : null,
      child: TicketCard(
        id: 'Not sent yet',
        title: d.title,
        status: label,
        statusBg: bg,
        statusColor: fg,
        date: timeAgo(d.capturedAt),
      ),
    );
  }
}

// ---------- SUMMARY HEADER ----------
class _SummaryCard extends StatelessWidget {
  final int submitted;
  final int waiting;

  const _SummaryCard({required this.submitted, required this.waiting});

  @override
  Widget build(BuildContext context) {
    final lighter =
    Color.lerp(AppTheme.primaryNavy, Colors.lightBlueAccent, 0.35)!;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryNavy, lighter],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryNavy.withAlpha(60),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(child: _stat(submitted, 'Submitted', Icons.task_alt_rounded)),
          Container(width: 1, height: 40, color: Colors.white.withAlpha(60)),
          Expanded(child: _stat(waiting, 'Waiting', Icons.schedule_rounded)),
        ],
      ),
    );
  }

  Widget _stat(int value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 22),
        const SizedBox(height: 6),
        // Number counts up from 0 when the card appears
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: value),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Text(
            '$v',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white70),
        ),
      ],
    );
  }
}

// ---------- EMPTY / ERROR STATE ----------
class _StatusView extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  const _StatusView({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon bubble bounces in
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.elasticOut,
              builder: (context, v, child) =>
                  Transform.scale(scale: v, child: child),
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 44, color: color),
              ),
            ),
            const SizedBox(height: 20),
            FadeSlideIn(
              delay: const Duration(milliseconds: 200),
              child: Column(
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    text,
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
    // repeat(reverse: true) makes it breathe in and out forever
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

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1.0).animate(_pulse),
        child: Container(
          height: 88,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderLight),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bar(90, 10),
              const SizedBox(height: 12),
              _bar(double.infinity, 14),
              const Spacer(),
              _bar(60, 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppTheme.borderLight,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}
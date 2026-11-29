import 'package:campus_fix/screens/report_detail%20_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../controllers/home_controller.dart';
import 'package:campus_fix/controllers/notification_controller.dart';
import '../controllers/reports_controller.dart';
import '../utils/ticket_ui.dart';
import '../widgets/category_picker_sheet.dart';
import '../widgets/widgets.dart';
import 'my_reports_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'report_complaint_screen.dart';

/// ---------------------------------------------------------------------------
/// Layout constants for screen rhythm.
/// ---------------------------------------------------------------------------
class _Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double section = 28;
}

/// One place that starts the report flow for a category.
void _openReport(String category) {
  Get.to(() => ReportComplaintScreen(category: category));
}

/// ---------------------------------------------------------------------------
/// Shell with bottom navigation
/// ---------------------------------------------------------------------------
class MainNavigationContainer extends StatelessWidget {
  const MainNavigationContainer({super.key});

  static const List<Widget> _pages = [
    HomeScreen(),
    MyReportsScreen(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Registered once here; screens read them with Get.find.
    Get.put(ReportsController());
    Get.put(NotificationsController());
    final homeController = Get.find<HomeController>();
    final notifications = Get.find<NotificationsController>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: Obx(() => IndexedStack(
        index: homeController.currentIndex.value,
        children: _pages,
      )),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppTheme.borderLight)),
        ),
        child: Obx(() {
          final index = homeController.currentIndex.value;
          final count = notifications.unreadCount;

          return NavigationBar(
            selectedIndex: index,
            onDestinationSelected: homeController.changePage,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor: const Color(0xFFE0F2FE),
            elevation: 0,
            height: 68,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return GoogleFonts.inter(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppTheme.primaryNavy : AppTheme.textMuted,
              );
            }),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined, color: AppTheme.textMuted),
                selectedIcon:
                Icon(Icons.home_rounded, color: AppTheme.primaryNavy),
                label: 'Home',
              ),
              const NavigationDestination(
                icon:
                Icon(Icons.assignment_outlined, color: AppTheme.textMuted),
                selectedIcon: Icon(Icons.assignment_rounded,
                    color: AppTheme.primaryNavy),
                label: 'Reports',
              ),
              NavigationDestination(
                icon: _BadgedIcon(
                  icon: Icons.notifications_none_rounded,
                  count: count,
                  color: AppTheme.textMuted,
                ),
                selectedIcon: _BadgedIcon(
                  icon: Icons.notifications_rounded,
                  count: count,
                  color: AppTheme.primaryNavy,
                ),
                label: 'Alerts',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline_rounded,
                    color: AppTheme.textMuted),
                selectedIcon:
                Icon(Icons.person_rounded, color: AppTheme.primaryNavy),
                label: 'Profile',
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _BadgedIcon extends StatelessWidget {
  final IconData icon;
  final int count;
  final Color color;

  const _BadgedIcon({
    required this.icon,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: Colors.redAccent,
      label: Text(
        count > 9 ? '9+' : '$count',
        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold),
      ),
      child: Icon(icon, color: color),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Home screen using modular widgets
/// ---------------------------------------------------------------------------
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width;

    final double hPad = width < 360 ? 16 : 20;
    final int categoryColumns = width < 340 ? 3 : 4;

    final clampedScaler = MediaQuery.textScalerOf(context)
        .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.2);

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: clampedScaler),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(hPad, _Space.md, hPad, _Space.xl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _HomeHeader(),
                    const SizedBox(height: _Space.lg),
                    const ProfileCard(),
                    const SizedBox(height: _Space.lg),

                    // "Report an issue" banner -> category picker.
                    // AbsorbPointer lets this wrapper catch taps on the whole
                    // banner whatever ReportBanner does internally.
                    Semantics(
                      button: true,
                      label: 'Report an issue',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => CategoryPickerSheet.show(
                          context,
                          onSelected: _openReport,
                        ),
                        child: const AbsorbPointer(child: ReportBanner()),
                      ),
                    ),
                    const SizedBox(height: _Space.section),

                    const SectionHeader(
                      title: 'Overview',
                      trailing: 'Fall Semester 2024',
                    ),
                    const SizedBox(height: _Space.md),
                    const _OverviewRow(),
                    const SizedBox(height: _Space.section),

                    const SectionHeader(
                      title: 'Quick Report',
                      trailing: '8 categories',
                      trailingIsAction: true,
                    ),
                    const SizedBox(height: _Space.md),
                    CategoryGrid(
                      columns: categoryColumns,
                      onCategorySelected: _openReport,
                    ),
                    const SizedBox(height: _Space.section),

                    const SectionHeader(
                      title: 'Recent Activity',
                      trailing: 'View all',
                      trailingIsAction: true,
                      showLiveBadge: true,
                    ),
                    const SizedBox(height: _Space.md),
                    const _RecentActivity(),
                    const SizedBox(height: _Space.xl),
                    const MaintenanceNotice(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final homeController = Get.find<HomeController>();
    final notifications = Get.find<NotificationsController>();

    return Row(
      children: [
        const Expanded(child: AppLogoHeader()),
        Obx(() {
          final count = notifications.unreadCount;
          return IconButton(
            tooltip: 'Notifications',
            onPressed: () => homeController.changePage(2),
            icon: Badge(
              isLabelVisible: count > 0,
              backgroundColor: Colors.redAccent,
              label: Text(
                count > 9 ? '9+' : '$count',
                style: GoogleFonts.inter(
                    fontSize: 10, fontWeight: FontWeight.bold),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppTheme.primaryNavy,
                size: 26,
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// Live counts from the student's real reports.
class _OverviewRow extends StatelessWidget {
  const _OverviewRow();

  @override
  Widget build(BuildContext context) {
    final reports = Get.find<ReportsController>();

    return Obx(() => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: StatCard(
            title: 'Open',
            count: '${reports.openCount}',
            subtitle: 'Under review',
            icon: Icons.assignment_outlined,
            bgColor: AppTheme.openBg,
            textColor: AppTheme.openText,
          ),
        ),
        const SizedBox(width: _Space.sm),
        Expanded(
          child: StatCard(
            title: 'In Progress',
            count: '${reports.inProgressCount}',
            subtitle: 'Work ongoing',
            icon: Icons.hourglass_top_rounded,
            bgColor: AppTheme.inProgressBg,
            textColor: AppTheme.inProgressText,
          ),
        ),
        const SizedBox(width: _Space.sm),
        Expanded(
          child: StatCard(
            title: 'Resolved',
            count: '${reports.resolvedCount}',
            subtitle: 'Completed',
            icon: Icons.check_circle_outline_rounded,
            bgColor: AppTheme.resolvedBg,
            textColor: AppTheme.resolvedText,
          ),
        ),
      ],
    ));
  }
}

/// The student's three most recent reports. Tap one to open its details.
class _RecentActivity extends StatelessWidget {
  const _RecentActivity();

  @override
  Widget build(BuildContext context) {
    final reports = Get.find<ReportsController>();

    return Obx(() {
      if (reports.isLoading.value && reports.tickets.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        );
      }

      final error = reports.errorMessage.value;
      if (error != null && reports.tickets.isEmpty) {
        return _InfoBox(icon: Icons.error_outline_rounded, text: error);
      }

      final recent = reports.recent;
      if (recent.isEmpty) {
        return const _InfoBox(
          icon: Icons.inbox_outlined,
          text: 'No reports yet.\n'
              'Pick a category above to report your first issue.',
        );
      }

      return Column(
        children: [
          for (int i = 0; i < recent.length; i++) ...[
            if (i > 0) const SizedBox(height: _Space.md),
            _activityCard(recent[i]),
          ],
        ],
      );
    });
  }

  Widget _activityCard(ticket) {
    final style = TicketStatusStyle.of(ticket.status);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.to(() => ReportDetailScreen(ticket: ticket)),
      child: ActivityCard(
        ticketId: ticket.ticketNumber,
        statusLabel: style.label,
        statusBg: style.bg,
        statusTextColor: style.text,
        title: ticket.title,
        snippet: ticket.description,
        location: ticket.location,
        timeAgo: timeAgo(ticket.createdAt),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoBox({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(_Space.xl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppTheme.textMuted),
          const SizedBox(height: _Space.sm),
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
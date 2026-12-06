import 'package:campus_fix/screens/report_detail%20_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../controllers/home_controller.dart';
import 'package:campus_fix/controllers/notification_controller.dart';
import '../controllers/broadcast_controller.dart';
import '../controllers/reports_controller.dart';
import '../models/broadcast_model.dart';
import '../utils/ticket_ui.dart';
import '../widgets/category_picker_sheet.dart';
import '../widgets/fade_slide_in.dart';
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

/// Colours used only on the home screen. Later you can move these into AppTheme.
class _Palette {
  static const skyTop = Color(0xFFD6ECFF);
  static const skyMid = Color(0xFFEFF7FF);
  static const panel = Color(0xFFEAF4FF);
  static const panelBorder = Color(0xFFBAE6FD);
  static const amber = Color(0xFFFBBF24);
  static const green = Color(0xFF16A34A);
  static const blue = Color(0xFF0369A1);
}

/// A coloured vertical bar beside a section header.
class _AccentHeader extends StatelessWidget {
  final Color color;
  final Widget child;

  const _AccentHeader({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    // IntrinsicHeight lets the bar stretch to exactly the header's height.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 4,
            margin: const EdgeInsets.symmetric(vertical: 2),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// A softly tinted box. White tiles on a tinted box look much richer.
class _TintedPanel extends StatelessWidget {
  final Widget child;

  const _TintedPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _Palette.panel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Palette.panelBorder),
      ),
      child: child,
    );
  }
}

/// Stagger helper: section 0 starts immediately, section 3 after 270 ms, etc.
Duration _stagger(int index) => Duration(milliseconds: 90 * index);

/// One place that starts the report flow for a category.
void _openReport(String category) {
  Get.to(() => ReportComplaintScreen(category: category));
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

/// Approximate term label from today's date (adjust months to your uni).
String _semesterLabel() {
  final now = DateTime.now();
  final term = now.month >= 8 ? 'Fall' : (now.month >= 6 ? 'Summer' : 'Spring');
  return '$term Semester ${now.year}';
}

/// Full-text view of an admin broadcast.
void _showBroadcastSheet(BuildContext context, BroadcastModel b) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.campaign_rounded,
                    color: Color(0xFFB45309),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'ANNOUNCEMENT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                  Text(
                    timeAgo(b.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                b.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                b.body,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textMuted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Explains what CampusFix is for. Opens when the logo is tapped.
void _showAboutDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F2FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.handyman_rounded,
                  color: AppTheme.primaryNavy,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'About CampusFix',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'CampusFix connects students with the university '
                    'maintenance team, so broken things on campus get '
                    'reported, tracked and fixed faster.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              const _AboutPoint(
                icon: Icons.campaign_outlined,
                title: 'Report in a minute',
                text: 'Pick a category, describe the problem and send it.',
              ),
              const _AboutPoint(
                icon: Icons.track_changes_rounded,
                title: 'Track progress',
                text: 'Follow each report from Open to In Progress to Resolved.',
              ),
              const _AboutPoint(
                icon: Icons.notifications_active_outlined,
                title: 'Stay informed',
                text: 'Get alerts when a report changes, plus announcements '
                    'from the administration.',
              ),
              const _AboutPoint(
                icon: Icons.wifi_off_rounded,
                title: 'Works without internet',
                text: 'Reports are saved on your phone and sent automatically '
                    'once you are back online.',
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryNavy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Got it',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AboutPoint extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _AboutPoint({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.primaryNavy.withAlpha(18),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 20, color: AppTheme.primaryNavy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 12.5,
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
    Get.put(BroadcastController());
    final homeController = Get.find<HomeController>();
    final notifications = Get.find<NotificationsController>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      // _TabFade replays a soft fade whenever the tab changes, while
      // IndexedStack keeps every page's state alive.
      body: Obx(
            () => _TabFade(
          index: homeController.currentIndex.value,
          child: IndexedStack(
            index: homeController.currentIndex.value,
            children: _pages,
          ),
        ),
      ),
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
            onDestinationSelected: (i) {
              HapticFeedback.selectionClick();
              homeController.changePage(i);
            },
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor: const Color(0xFFE0F2FE),
            elevation: 0,
            height: 68,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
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

/// Fades/slides the page area slightly every time [index] changes.
/// Starts at value 1 so nothing animates on first build.
class _TabFade extends StatefulWidget {
  final int index;
  final Widget child;

  const _TabFade({required this.index, required this.child});

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final Animation<double> _curved =
  CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(covariant _TabFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: SlideTransition(
        position: _curved.drive(
          Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero),
        ),
        child: widget.child,
      ),
    );
  }
}

/// Notification icon with a badge that "pops" when the count goes UP.
class _BadgedIcon extends StatefulWidget {
  final IconData icon;
  final int count;
  final Color color;
  final double size;

  const _BadgedIcon({
    required this.icon,
    required this.count,
    required this.color,
    this.size = 24,
  });

  @override
  State<_BadgedIcon> createState() => _BadgedIconState();
}

class _BadgedIconState extends State<_BadgedIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  // TweenSequence chains several tweens: swell quickly, then spring back.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.35)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.35, end: 1.0)
          .chain(CurveTween(curve: Curves.elasticOut)),
      weight: 70,
    ),
  ]).animate(_bounce);

  @override
  void didUpdateWidget(covariant _BadgedIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count > oldWidget.count) _bounce.forward(from: 0);
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Badge(
        isLabelVisible: widget.count > 0,
        backgroundColor: Colors.redAccent,
        label: Text(
          widget.count > 9 ? '9+' : '${widget.count}',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        child: Icon(widget.icon, color: widget.color, size: widget.size),
      ),
    );
  }
}

/// Gently floats its child back and forth forever.
class _Bob extends StatefulWidget {
  final Widget child;
  final double dx;
  final double dy;
  final Duration duration;

  const _Bob({
    required this.child,
    this.dx = 0,
    this.dy = 0,
    this.duration = const Duration(milliseconds: 1800),
  });

  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
  AnimationController(vsync: this, duration: widget.duration)
    ..repeat(reverse: true);
  late final Animation<double> _curved =
  CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Passing `child` to AnimatedBuilder means it is built ONCE and reused
    // on every frame. Only the Transform is rebuilt. Always do this.
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) {
        final t = _curved.value * 2 - 1; // -1 .. 1
        return Transform.translate(
          offset: Offset(widget.dx * t, widget.dy * t),
          child: child,
        );
      },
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
        // The gradient sits behind everything, including under the status bar,
        // so SafeArea goes INSIDE it.
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _Palette.skyTop,
                _Palette.skyMid,
                AppTheme.backgroundLight,
              ],
              stops: [0.0, 0.3, 0.65],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(hPad, _Space.md, hPad, _Space.xl),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FadeSlideIn(
                        delay: _stagger(0),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HomeHeader(),
                            SizedBox(height: _Space.sm),
                            _GreetingBlock(),
                          ],
                        ),
                      ),
                      const SizedBox(height: _Space.lg),

                      FadeSlideIn(
                        delay: _stagger(1),
                        child: const ProfileCard(),
                      ),
                      const SizedBox(height: _Space.lg),

                      // Hero banner -> category picker.
                      FadeSlideIn(
                        delay: _stagger(2),
                        child: _ReportHero(
                          onTap: () => CategoryPickerSheet.show(
                            context,
                            onSelected: _openReport,
                          ),
                        ),
                      ),
                      const SizedBox(height: _Space.section),

                      FadeSlideIn(
                        delay: _stagger(3),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _AccentHeader(
                              color: _Palette.blue,
                              child: SectionHeader(
                                title: 'Overview',
                                trailing: _semesterLabel(),
                              ),
                            ),
                            const SizedBox(height: _Space.md),
                            const _OverviewRow(),
                          ],
                        ),
                      ),
                      const SizedBox(height: _Space.section),

                      FadeSlideIn(
                        delay: _stagger(4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _AccentHeader(
                              color: _Palette.amber,
                              child: SectionHeader(
                                title: 'Quick Report',
                                trailing: '8 categories',
                                trailingIsAction: true,
                              ),
                            ),
                            const SizedBox(height: _Space.md),
                            _TintedPanel(
                              child: CategoryGrid(
                                columns: categoryColumns,
                                onCategorySelected: _openReport,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: _Space.section),

                      FadeSlideIn(
                        delay: _stagger(5),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _AccentHeader(
                              color: _Palette.green,
                              child: SectionHeader(
                                title: 'Recent Activity',
                                trailing: 'View all',
                                trailingIsAction: true,
                                showLiveBadge: true,
                              ),
                            ),
                            SizedBox(height: _Space.md),
                            _RecentActivity(),
                          ],
                        ),
                      ),
                      const SizedBox(height: _Space.xl),

                      FadeSlideIn(
                        delay: _stagger(6),
                        child: const _LatestNotice(),
                      ),
                    ],
                  ),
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
        // Tapping the logo opens the "About CampusFix" dialog
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: PressableScale(
              onTap: () {
                HapticFeedback.selectionClick();
                _showAboutDialog(context);
              },
              child: const AppLogoHeader(),
            ),
          ),
        ),
        Obx(() {
          final count = notifications.unreadCount;
          return Tooltip(
            message: 'Notifications',
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 3,
              shadowColor: AppTheme.primaryNavy.withAlpha(70),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.selectionClick();
                  homeController.changePage(2);
                },
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: _BadgedIcon(
                    icon: Icons.notifications_none_rounded,
                    count: count,
                    color: AppTheme.primaryNavy,
                    size: 24,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// Friendly time-of-day greeting under the logo, with a waving hand.
class _GreetingBlock extends StatelessWidget {
  const _GreetingBlock();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                _greeting(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryNavy,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const _WavingHand(),
          ],
        ),
        const SizedBox(height: _Space.xs),
        const Text(
          'Spot something broken? Let\'s get it fixed.',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textMuted,
          ),
        ),
      ],
    );
  }
}

/// The 👋 waves a few times when the screen opens, then rests.
class _WavingHand extends StatefulWidget {
  const _WavingHand();

  @override
  State<_WavingHand> createState() => _WavingHandState();
}

class _WavingHandState extends State<_WavingHand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  // Rotation in "turns": 0.1 turn = 36 degrees.
  late final Animation<double> _turns = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.12), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 0.12, end: -0.06), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -0.06, end: 0.12), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 0.12, end: -0.04), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -0.04, end: 0.0), weight: 1),
  ]).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    // Wait until the entrance fade has finished, so the wave is seen.
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _turns,
      alignment: Alignment.bottomRight, // pivot at the wrist
      child: const Text('👋', style: TextStyle(fontSize: 22)),
    );
  }
}

/// Big, tappable banner that starts the report flow.
class _ReportHero extends StatelessWidget {
  final VoidCallback onTap;

  const _ReportHero({required this.onTap});

  static const _radius = 20.0;

  @override
  Widget build(BuildContext context) {
    final lighter =
    Color.lerp(AppTheme.primaryNavy, Colors.lightBlueAccent, 0.28)!;

    return Semantics(
      button: true,
      label: 'Report an issue',
      child: PressableScale(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_radius),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(16, 53, 91, 0.30),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.primaryNavy, lighter],
                ),
              ),
              child: Stack(
                children: [
                  // Decorative circles drift slowly for a playful feel.
                  const Positioned(
                    right: -24,
                    top: -24,
                    child: _Bob(
                      dx: 6,
                      dy: 6,
                      duration: Duration(milliseconds: 3200),
                      child: _Bubble(size: 110, opacity: 0.08),
                    ),
                  ),
                  const Positioned(
                    right: 56,
                    bottom: -36,
                    child: _Bob(
                      dx: -6,
                      dy: -4,
                      duration: Duration(milliseconds: 2600),
                      child: _Bubble(size: 90, opacity: 0.06),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color:
                                  const Color.fromRGBO(255, 255, 255, 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Takes 1 minute ⚡',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: _Space.md),
                              const Text(
                                'Something broken\non campus?',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: _Space.md),
                              // Amber call-to-action pill
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 9),
                                decoration: BoxDecoration(
                                  color: _Palette.amber,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _Palette.amber.withAlpha(110),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Report an issue',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primaryNavy,
                                      ),
                                    ),
                                    SizedBox(width: 6),
                                    // Arrow nudges forward: "tap me"
                                    _Bob(
                                      dx: 3,
                                      duration: Duration(milliseconds: 900),
                                      child: Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 16,
                                        color: AppTheme.primaryNavy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: _Space.md),
                        // The tool icon floats up and down
                        const _Bob(
                          dy: 5,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color.fromRGBO(255, 255, 255, 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Icon(
                                Icons.handyman_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final double size;
  final double opacity;

  const _Bubble({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color.fromRGBO(255, 255, 255, opacity),
        ),
      ),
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
        return const _ActivitySkeleton();
      }

      final error = reports.errorMessage.value;
      if (error != null && reports.tickets.isEmpty) {
        return _InfoBox(icon: Icons.error_outline_rounded, text: error);
      }

      final recent = reports.recent;
      if (recent.isEmpty) {
        return const _InfoBox(
          icon: Icons.inbox_outlined,
          text: 'No reports yet 🎉\n'
              'Pick a category above to report your first issue.',
        );
      }

      return Column(
        children: [
          for (int i = 0; i < recent.length; i++) ...[
            if (i > 0) const SizedBox(height: _Space.md),
            _activityCard(recent[i], i),
          ],
        ],
      );
    });
  }

  Widget _activityCard(ticket, int index) {
    final style = TicketStatusStyle.of(ticket.status);
    return FadeSlideIn(
      // Key by ticket id: a NEW report animates in, existing ones don't replay
      key: ValueKey('recent-${ticket.id}'),
      delay: Duration(milliseconds: 80 * index),
      child: PressableScale(
        onTap: () {
          HapticFeedback.selectionClick();
          Get.to(() => ReportDetailScreen(ticket: ticket));
        },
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
      ),
    );
  }
}

/// Pulsing grey placeholders shown while reports load.
class _ActivitySkeleton extends StatefulWidget {
  const _ActivitySkeleton();

  @override
  State<_ActivitySkeleton> createState() => _ActivitySkeletonState();
}

class _ActivitySkeletonState extends State<_ActivitySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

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

  Widget _card() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppTheme.borderLight),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bar(80, 10),
        const SizedBox(height: 12),
        _bar(double.infinity, 14),
        const SizedBox(height: 10),
        _bar(160, 10),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1.0).animate(_pulse),
      child: Column(
        children: [
          _card(),
          const SizedBox(height: _Space.md),
          _card(),
        ],
      ),
    );
  }
}

/// Bottom card: newest admin broadcast meant for this student
/// (sent to "all" or to their department).
class _LatestNotice extends StatelessWidget {
  const _LatestNotice();

  @override
  Widget build(BuildContext context) {
    final broadcasts = Get.find<BroadcastController>();

    return Obx(() {
      final latest = broadcasts.latest;

      if (latest == null) {
        return const MaintenanceNotice.empty();
      }

      return MaintenanceNotice(
        title: latest.title,
        message: latest.body,
        timeAgo: timeAgo(latest.createdAt),
        onTap: () {
          HapticFeedback.selectionClick();
          _showBroadcastSheet(context, latest);
        },
      );
    });
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoBox({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(_Space.xl),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: Column(
          children: [
            // Icon pops in with a springy bounce
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.elasticOut,
              builder: (context, v, child) =>
                  Transform.scale(scale: v, child: child),
              child: Icon(icon, size: 32, color: AppTheme.textMuted),
            ),
            const SizedBox(height: _Space.sm),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
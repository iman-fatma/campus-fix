import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: const [
            NotificationTile(
              title: 'Technician Assigned',
              body: 'Facility team assigned John Doe to ticket #CF-1048.',
              time: '10 mins ago',
              isUnread: true,
            ),
            NotificationTile(
              title: 'Scheduled Maintenance',
              body: 'Engineering Block generator tests scheduled for Saturday 08:00 AM.',
              time: '1 hour ago',
              isUnread: true,
            ),
            NotificationTile(
              title: 'Ticket #CF-1035 Resolved',
              body: 'Water leakage issue in Admin Complex restroom has been marked completed.',
              time: '2 days ago',
              isUnread: false,
            ),
          ],
        ),
      ),
    );
  }
}

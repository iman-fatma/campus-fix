import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'My Reports',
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
          children: [
            Text(
              'Submitted Maintenance Tickets',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 12),
            const TicketCard(
              id: '#CF-1048',
              title: 'AC not cooling properly in CS Lab 2',
              status: 'In Progress',
              statusBg: AppTheme.inProgressBg,
              statusColor: AppTheme.inProgressText,
              date: '2 hours ago',
            ),
            const TicketCard(
              id: '#CF-1042',
              title: 'Broken desk chair with exposed nail',
              status: 'Assigned',
              statusBg: AppTheme.assignedBg,
              statusColor: AppTheme.assignedText,
              date: 'Yesterday',
            ),
            const TicketCard(
              id: '#CF-1035',
              title: 'Water leakage in 1st Floor Restroom',
              status: 'Resolved',
              statusBg: AppTheme.resolvedBg,
              statusColor: AppTheme.resolvedText,
              date: 'Oct 14',
            ),
          ],
        ),
      ),
    );
  }
}

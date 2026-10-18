import 'package:campus_fix/screens/report_detail%20_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../controllers/reports_controller.dart';
import '../theme/app_theme.dart';
import '../utils/ticket_ui.dart';
import '../widgets/widgets.dart';

class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reports = Get.find<ReportsController>();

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
        child: Obx(() {
          if (reports.isLoading.value && reports.tickets.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final error = reports.errorMessage.value;
          if (error != null && reports.tickets.isEmpty) {
            return _message(error);
          }

          final tickets = reports.tickets;
          if (tickets.isEmpty) {
            return _message(
              'You have not submitted any reports yet.\n'
                  'Pick a category on the home screen to report an issue.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: tickets.length + 1, // +1 for the heading
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Submitted Maintenance Tickets',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                );
              }

              final t = tickets[index - 1];
              final style = TicketStatusStyle.of(t.status);

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Get.to(() => ReportDetailScreen(ticket: t)),
                child: TicketCard(
                  id: t.ticketNumber,
                  title: t.title,
                  status: style.label,
                  statusBg: style.bg,
                  statusColor: style.text,
                  date: timeAgo(t.createdAt),
                ),
              );
            },
          );
        }),
      ),
    );
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 14, color: AppTheme.textDark),
        ),
      ),
    );
  }
}
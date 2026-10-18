import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Label + colors for a complaint status. One source of truth for the app.
class TicketStatusStyle {
  final String label;
  final Color bg;
  final Color text;

  const TicketStatusStyle(this.label, this.bg, this.text);

  /// 'In_Progress', ' in progress ' -> 'in progress'
  static String normalize(String status) =>
      status.toLowerCase().replaceAll('_', ' ').trim();

  static TicketStatusStyle of(String status) {
    switch (normalize(status)) {
      case 'in progress':
        return const TicketStatusStyle(
          'In Progress',
          AppTheme.inProgressBg,
          AppTheme.inProgressText,
        );
      case 'assigned':
        return const TicketStatusStyle(
          'Assigned',
          AppTheme.assignedBg,
          AppTheme.assignedText,
        );
      case 'resolved':
        return const TicketStatusStyle(
          'Resolved',
          AppTheme.resolvedBg,
          AppTheme.resolvedText,
        );
      case 'rejected':
        return const TicketStatusStyle(
          'Rejected',
          Color(0xFFFEE2E2),
          Color(0xFF991B1B),
        );
      default: // 'open', legacy 'pending', or anything unexpected
        return const TicketStatusStyle(
          'Open',
          AppTheme.openBg,
          AppTheme.openText,
        );
    }
  }
}

/// "Just now", "2 hours ago", "Yesterday", "Oct 14".
String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return '$h hour${h == 1 ? '' : 's'} ago';
  }
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[d.month - 1]} ${d.day}';
}
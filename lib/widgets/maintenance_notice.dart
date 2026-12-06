import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Card that shows the latest admin announcement.
/// Tap it to read the full notice.
class MaintenanceNotice extends StatelessWidget {
  final String title;
  final String message;
  final String? timeAgo;
  final VoidCallback? onTap;
  final String actionLabel;
  final bool _isEmpty;

  const MaintenanceNotice({
    super.key,
    required this.title,
    required this.message,
    this.timeAgo,
    this.onTap,
    this.actionLabel = 'Read full notice',
  }) : _isEmpty = false;

  /// Shown when the admin hasn't broadcast anything yet.
  const MaintenanceNotice.empty({super.key, this.onTap})
    : title = 'No announcements yet',
      message =
          'When the admin office posts a campus notice, '
          'it will show up here.',
      timeAgo = null,
      actionLabel = '',
      _isEmpty = true;

  @override
  Widget build(BuildContext context) {
    // Warm amber for a real announcement, calm blue-grey when empty.
    final bg = _isEmpty ? const Color(0xFFF8FAFC) : const Color(0xFFFFFBEB);
    final border = _isEmpty ? AppTheme.borderLight : const Color(0xFFFDE68A);
    final iconBg = _isEmpty ? const Color(0xFFE2E8F0) : const Color(0xFFFEF3C7);
    final accent = _isEmpty ? AppTheme.textMuted : const Color(0xFFB45309);

    return Semantics(
      button: onTap != null,
      label: 'Latest announcement: $title',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isEmpty ? Icons.campaign_outlined : Icons.campaign_rounded,
                    color: accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'LATEST ANNOUNCEMENT',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: accent,
                              ),
                            ),
                          ),
                          if (timeAgo != null)
                            Text(
                              timeAgo!,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                          fontSize: 14,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      if (!_isEmpty && onTap != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              actionLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryNavy,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: AppTheme.primaryNavy,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

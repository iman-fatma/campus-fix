import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reusable Section Header with title, trailing label/action, and optional live badge
class SectionHeader extends StatelessWidget {
  final String title;
  final String trailing;
  final bool trailingIsAction;
  final bool showLiveBadge;
  final VoidCallback? onTrailingTap;

  const SectionHeader({
    super.key,
    required this.title,
    required this.trailing,
    this.trailingIsAction = false,
    this.showLiveBadge = false,
    this.onTrailingTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        if (showLiveBadge) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Live',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryNavy,
              ),
            ),
          ),
        ],
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: trailingIsAction ? onTrailingTap : null,
            child: Text(
              trailing,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: trailingIsAction
                    ? AppTheme.primaryNavy
                    : AppTheme.textMuted,
                fontWeight: trailingIsAction
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

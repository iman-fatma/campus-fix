import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/notice_controller.dart';
import '../theme/app_theme.dart';
import '../utils/ticket_ui.dart';

/// Opens the full text of a broadcast notice.
void showNoticeSheet(NoticeItem notice) {
  Get.bottomSheet(
    _NoticeSheet(notice: notice),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}

class _NoticeSheet extends StatelessWidget {
  final NoticeItem notice;
  const _NoticeSheet({required this.notice});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFB45309);

    return Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.8),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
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
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.campaign_rounded, color: accent, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'CAMPUS NOTICE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: accent,
                    ),
                  ),
                ),
                Text(
                  timeAgo(notice.createdAt ?? DateTime.now()),
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              notice.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                child: SelectableText(
                  notice.body,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
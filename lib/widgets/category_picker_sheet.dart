import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import 'widgets.dart';

/// Bottom sheet shown by the "Report an issue" banner: pick what is broken.
class CategoryPickerSheet extends StatelessWidget {
  final ValueChanged<String> onSelected;

  const CategoryPickerSheet({super.key, required this.onSelected});

  static Future<void> show(
      BuildContext context, {
        required ValueChanged<String> onSelected,
      }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => CategoryPickerSheet(
        onSelected: (category) {
          Navigator.of(sheetContext).pop(); // close the sheet first
          onSelected(category);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What needs fixing?',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pick a category to start your report.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            CategoryGrid(
              columns: width < 340 ? 3 : 4,
              onCategorySelected: onSelected,
            ),
          ],
        ),
      ),
    );
  }
}
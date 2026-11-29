import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Reusable App Logo Header for splash, login, home header etc.
class AppLogoHeader extends StatelessWidget {
  final double iconBoxSize;
  final double iconSize;
  final double fontSize;

  const AppLogoHeader({
    super.key,
    this.iconBoxSize = 42.0,
    this.iconSize = 24.0,
    this.fontSize = 22.0,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconBoxSize,
          height: iconBoxSize,
          decoration: BoxDecoration(
            color: AppTheme.primaryNavy,
            borderRadius: BorderRadius.circular(iconBoxSize * 0.24),
          ),
          child: Image.asset(
            'assets/icons/app_icon.png',
            width: iconSize,
            height: iconSize,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'CampusFix',
          style: GoogleFonts.inter(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryNavy,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

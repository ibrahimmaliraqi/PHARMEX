import 'package:flutter/material.dart';

class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusPill = 999;

  static const EdgeInsets pagePaddingMobile = EdgeInsets.all(16);
  static const EdgeInsets pagePaddingDesktop = EdgeInsets.symmetric(
    horizontal: 28,
    vertical: 24,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(12);

  static List<BoxShadow> subtleShadow(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) return const [];
    return [
      BoxShadow(
        color: const Color(0xFF063B2F).withValues(alpha: 0.04),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ];
  }
}

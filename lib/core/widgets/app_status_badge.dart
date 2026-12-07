import 'package:flutter/material.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';

enum AppStatusTone { success, warning, danger, info, neutral }

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = AppStatusTone.neutral,
    this.icon,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (Color bg, Color fg) = switch (tone) {
      AppStatusTone.success => (
          isDark ? AppColors.primaryDark : AppColors.successSoft,
          isDark ? AppColors.primaryLight : AppColors.primaryDark,
        ),
      AppStatusTone.warning => (
          isDark ? const Color(0xFF423115) : AppColors.warningSoft,
          isDark ? const Color(0xFFF6C77A) : const Color(0xFF8A5A0A),
        ),
      AppStatusTone.danger => (
          isDark ? const Color(0xFF461B1A) : AppColors.dangerSoft,
          isDark ? const Color(0xFFF5A9A7) : AppColors.danger,
        ),
      AppStatusTone.info => (
          isDark ? const Color(0xFF172C4D) : AppColors.infoSoft,
          isDark ? const Color(0xFF9AC2FF) : AppColors.info,
        ),
      AppStatusTone.neutral => (
          isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
          isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

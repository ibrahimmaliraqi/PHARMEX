import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/widgets/app_button.dart';

class SubscriptionGuardBanner extends StatelessWidget {
  const SubscriptionGuardBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3E2D13) : AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.warning),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.workspace_premium_outlined,
            color: AppColors.warning,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.subscriptionExpiredBanner,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: l10n.renewNow,
                  compact: true,
                  icon: Icons.autorenew_rounded,
                  onPressed: () => context.go(AppRoutes.subscriptions),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

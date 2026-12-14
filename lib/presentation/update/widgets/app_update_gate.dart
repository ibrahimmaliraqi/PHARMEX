import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/domain/entities/app_update_entities.dart';
import 'package:pharmex/l10n/app_localizations.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';
import 'package:pharmex/presentation/update/cubit/app_update_cubit.dart';
import 'package:pharmex/presentation/update/cubit/app_update_state.dart';

class AppUpdateGate extends StatelessWidget {
  const AppUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (prev, curr) =>
          prev.status != curr.status &&
          curr.status == AuthStatus.authenticated,
      listener: (context, _) {
        context.read<AppUpdateCubit>().checkForUpdates();
      },
      child: BlocConsumer<AppUpdateCubit, AppUpdateState>(
        listenWhen: (prev, curr) => !prev.launchFailed && curr.launchFailed,
        listener: (context, state) {
          final l10n = context.l10n;
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text(l10n.updateLaunchFailed),
              backgroundColor: AppColors.danger,
            ),
          );
          context.read<AppUpdateCubit>().clearLaunchError();
        },
        builder: (context, state) {
          final isAuthenticated = context.select<AuthCubit, bool>(
            (c) => c.state.status == AuthStatus.authenticated,
          );
          final showOverlay =
              isAuthenticated && state.showPrompt && state.policy != null;
          final isForce = isAuthenticated && state.isForceUpdate;

          return PopScope(
            canPop: !isForce,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && state.isOptionalUpdate) {
                context.read<AppUpdateCubit>().dismissOptionalUpdate();
              }
            },
            child: Stack(
              children: [
                child,
                if (showOverlay) ...[
                  ModalBarrier(
                    dismissible: !isForce,
                    color: Colors.black.withValues(alpha: 0.55),
                    onDismiss: isForce
                        ? null
                        : () => context
                            .read<AppUpdateCubit>()
                            .dismissOptionalUpdate(),
                  ),
                  SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: _AppUpdateDialogCard(
                          state: state,
                          policy: state.policy!,
                          isForce: isForce,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AppUpdateDialogCard extends StatelessWidget {
  const _AppUpdateDialogCard({
    required this.state,
    required this.policy,
    required this.isForce,
  });

  final AppUpdateState state;
  final AppUpdatePolicy policy;
  final bool isForce;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final notes = policy.localizedNotes(langCode);

    final accentColor = isForce ? AppColors.danger : AppColors.primary;
    final accentSoft = isForce ? AppColors.dangerSoft : AppColors.primarySoft;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Material(
        color: theme.colorScheme.surface,
        elevation: 8,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: accentSoft,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  ),
                  child: Icon(
                    isForce
                        ? Icons.system_update_rounded
                        : Icons.system_update_alt_rounded,
                    size: 32,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: accentSoft,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    isForce
                        ? l10n.updateRequiredTitle
                        : l10n.updateAvailableTitle,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                isForce
                    ? l10n.updateRequiredMessage
                    : l10n.updateAvailableMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _VersionMeta(
                        label: l10n.currentVersionLabel,
                        value: 'v${state.installedVersion}',
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Expanded(
                      child: _VersionMeta(
                        label: l10n.latestVersionLabel,
                        value: 'v${policy.latestVersion}',
                        highlightColor: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.whatsNewLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  constraints: const BoxConstraints(maxHeight: 160),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      notes,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: l10n.updateNowBtn,
                icon: Icons.download_rounded,
                variant:
                    isForce ? AppButtonVariant.danger : AppButtonVariant.primary,
                expanded: true,
                onPressed: () =>
                    context.read<AppUpdateCubit>().openUpdateUrl(),
              ),
              if (!isForce) ...[
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: l10n.laterBtn,
                  variant: AppButtonVariant.secondary,
                  expanded: true,
                  onPressed: () =>
                      context.read<AppUpdateCubit>().dismissOptionalUpdate(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _VersionMeta extends StatelessWidget {
  const _VersionMeta({
    required this.label,
    required this.value,
    this.highlightColor,
  });

  final String label;
  final String value;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: highlightColor ?? theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

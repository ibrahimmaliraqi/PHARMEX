import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_empty_state.dart';
import 'package:pharmex/core/widgets/app_loading_skeleton.dart';
import 'package:pharmex/core/widgets/app_page_header.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_state.dart';

class SubscriptionPlansPage extends StatefulWidget {
  const SubscriptionPlansPage({super.key});

  @override
  State<SubscriptionPlansPage> createState() => _SubscriptionPlansPageState();
}

class _SubscriptionPlansPageState extends State<SubscriptionPlansPage> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId != null) {
      context.read<SubscriptionCubit>().loadWorkspace(pharmacyId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;

    return RefreshIndicator(
      onRefresh: () async {
        await context.read<AuthCubit>().refreshSubscriptionStatus();
        _load();
      },
      child: ListView(
        padding: MediaQuery.sizeOf(context).width >= 720
            ? AppSpacing.pagePaddingDesktop
            : AppSpacing.pagePaddingMobile,
        children: [
          AppPageHeader(title: l10n.subscriptionsTitle),
          BlocBuilder<SubscriptionCubit, SubscriptionState>(
            builder: (context, state) {
              if (state.isLoading && state.plans.isEmpty) {
                return const AppLoadingSkeleton(itemCount: 3, height: 140);
              }
              if (state.error != null && state.plans.isEmpty) {
                return AppEmptyState(
                  icon: Icons.workspace_premium_outlined,
                  title: ErrorMapper.localizedMessage(l10n, state.error!),
                  actionLabel: l10n.retry,
                  onAction: _load,
                );
              }

              final sub = state.currentSubscription;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CurrentSubscriptionCard(sub: sub, localeCode: localeCode),
                  const SizedBox(height: 20),
                  LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth >= 700;
                      if (wide && state.plans.length >= 2) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: state.plans
                              .map(
                                (plan) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 14,
                                    ),
                                    child: _PlanCard(
                                      plan: plan,
                                      localeCode: localeCode,
                                      isRenewal: sub.hasSubscription,
                                      onSelect: () {
                                        context
                                            .read<SubscriptionCubit>()
                                            .selectPlan(plan);
                                        context.push(
                                          AppRoutes.checkout,
                                          extra: plan,
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      }
                      return Column(
                        children: state.plans
                            .map(
                              (plan) => Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: _PlanCard(
                                  plan: plan,
                                  localeCode: localeCode,
                                  isRenewal: sub.hasSubscription,
                                  onSelect: () {
                                    context
                                        .read<SubscriptionCubit>()
                                        .selectPlan(plan);
                                    context.push(
                                      AppRoutes.checkout,
                                      extra: plan,
                                    );
                                  },
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  if (state.payments.isNotEmpty) ...[
                    Text(
                      l10n.paymentHistoryTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    AppCard(
                      child: Column(
                        children: state.payments.map((p) {
                          final tone = p.status == 'paid'
                              ? AppStatusTone.success
                              : p.status == 'pending' || p.status == 'processing'
                                  ? AppStatusTone.warning
                                  : AppStatusTone.danger;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(p.referenceId),
                            subtitle: Text(
                              AppFormatters.formatDateTime(
                                p.createdAt,
                                localeCode,
                              ),
                            ),
                            trailing: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  AppFormatters.formatIqd(p.amount, localeCode),
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                const SizedBox(height: 4),
                                AppStatusBadge(
                                  label: l10n.paymentStatusName(p.status),
                                  tone: tone,
                                ),
                              ],
                            ),
                            onTap: () {
                              context
                                  .read<SubscriptionCubit>()
                                  .setActivePayment(p);
                              context.push(AppRoutes.paymentStatus, extra: p);
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (state.subscriptionHistory.isNotEmpty) ...[
                    Text(
                      l10n.subscriptionHistoryTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    AppCard(
                      child: Column(
                        children: state.subscriptionHistory.map((h) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(h.localizedPlanName(localeCode)),
                            subtitle: Text(
                              '${h.startsAt != null ? AppFormatters.formatDate(h.startsAt!, localeCode) : ''} → '
                              '${h.expiresAt != null ? AppFormatters.formatDate(h.expiresAt!, localeCode) : ''}',
                            ),
                            trailing: AppStatusBadge(
                              label: h.isActive
                                  ? l10n.subscriptionActiveBadge
                                  : l10n.subscriptionExpiredBadge,
                              tone: h.isActive
                                  ? AppStatusTone.success
                                  : AppStatusTone.neutral,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CurrentSubscriptionCard extends StatelessWidget {
  const _CurrentSubscriptionCard({
    required this.sub,
    required this.localeCode,
  });

  final PharmacySubscription sub;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final badgeLabel = sub.isActive
        ? l10n.subscriptionActiveBadge
        : sub.hasSubscription
            ? l10n.subscriptionExpiredBadge
            : l10n.subscriptionNoneBadge;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.currentSubscriptionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(width: 8),
              AppStatusBadge(
                label: badgeLabel,
                tone: sub.isActive
                    ? AppStatusTone.success
                    : AppStatusTone.warning,
              ),
            ],
          ),
          if (sub.hasSubscription) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 24,
              runSpacing: 10,
              children: [
                _SubInfo(
                  label: l10n.selectedPlanLabel,
                  value: sub.localizedPlanName(localeCode),
                ),
                if (sub.startsAt != null)
                  _SubInfo(
                    label: l10n.startsAtLabel,
                    value: AppFormatters.formatDate(sub.startsAt!, localeCode),
                  ),
                if (sub.expiresAt != null)
                  _SubInfo(
                    label: l10n.expiresAtLabel,
                    value: AppFormatters.formatDate(sub.expiresAt!, localeCode),
                  ),
                _SubInfo(
                  label: l10n.remainingDaysLabel,
                  value: l10n.planDurationDays(sub.remainingDays),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SubInfo extends StatelessWidget {
  const _SubInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.localeCode,
    required this.isRenewal,
    required this.onSelect,
  });

  final SubscriptionPlan plan;
  final String localeCode;
  final bool isRenewal;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      borderColor: plan.isPopular ? AppColors.primary : null,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  plan.localizedName(localeCode),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              if (plan.isPopular)
                AppStatusBadge(
                  label: l10n.popularBadge,
                  tone: AppStatusTone.success,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            plan.localizedDescription(localeCode),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                AppFormatters.formatIqd(plan.priceIqd, localeCode),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '/ ${l10n.planDurationDays(plan.durationDays)}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(),
          ),
          ...plan.localizedFeatures(localeCode).map(
                (f) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(f, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 14),
          AppButton(
            label: isRenewal ? l10n.renewNow : l10n.subscribeNow,
            expanded: true,
            variant: plan.isPopular
                ? AppButtonVariant.primary
                : AppButtonVariant.secondary,
            onPressed: onSelect,
          ),
        ],
      ),
    );
  }
}

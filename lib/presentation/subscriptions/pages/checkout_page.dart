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
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_state.dart';
import 'package:url_launcher/url_launcher.dart';

class CheckoutPage extends StatelessWidget {
  const CheckoutPage({super.key, this.plan});

  final SubscriptionPlan? plan;

  Future<void> _initiateCheckout(
    BuildContext context,
    SubscriptionPlan selectedPlan,
  ) async {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;

    final cubit = context.read<SubscriptionCubit>();
    final payment = await cubit.startWaylCheckout(
      pharmacyId: pharmacyId,
      planId: selectedPlan.id,
    );
    if (payment == null || !context.mounted) return;

    final url = payment.paymentUrl;
    if (url != null && url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
    if (context.mounted) {
      context.pushReplacement(AppRoutes.paymentStatus, extra: payment);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkoutTitle)),
      body: BlocConsumer<SubscriptionCubit, SubscriptionState>(
        listener: (context, state) {
          if (state.error != null && !state.isProcessingPayment) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ErrorMapper.localizedMessage(l10n, state.error!)),
                backgroundColor: AppColors.danger,
              ),
            );
          }
        },
        builder: (context, state) {
          final activePlan = plan ?? state.selectedPlan;
          if (activePlan == null) {
            return AppEmptyState(
              icon: Icons.shopping_bag_outlined,
              title: l10n.subscriptionsTitle,
              actionLabel: l10n.back,
              onAction: () => context.go(AppRoutes.subscriptions),
            );
          }

          return Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: MediaQuery.sizeOf(context).width >= 720
                  ? AppSpacing.pagePaddingDesktop
                  : AppSpacing.pagePaddingMobile,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: AppCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.checkoutSummaryTitle,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: Text(l10n.selectedPlanLabel)),
                          const SizedBox(width: 8),
                          Text(
                            activePlan.localizedName(localeCode),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: Text(l10n.remainingDaysLabel)),
                          const SizedBox(width: 8),
                          Text(l10n.planDurationDays(activePlan.durationDays)),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.amountDueLabel,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppFormatters.formatIqd(
                              activePlan.priceIqd,
                              localeCode,
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          l10n.waylCheckoutNotice,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.primaryDark,
                              ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      AppButton(
                        label: l10n.proceedToWayl,
                        expanded: true,
                        icon: Icons.lock_outline_rounded,
                        isLoading: state.isProcessingPayment,
                        onPressed: () => _initiateCheckout(context, activePlan),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

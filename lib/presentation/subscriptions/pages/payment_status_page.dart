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
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_state.dart';
import 'package:url_launcher/url_launcher.dart';

class PaymentStatusPage extends StatefulWidget {
  const PaymentStatusPage({
    super.key,
    this.initialPayment,
    this.referenceId,
  });

  final PaymentRecord? initialPayment;
  final String? referenceId;

  @override
  State<PaymentStatusPage> createState() => _PaymentStatusPageState();
}

class _PaymentStatusPageState extends State<PaymentStatusPage> {
  @override
  void initState() {
    super.initState();
    final ref = widget.initialPayment?.referenceId ?? widget.referenceId;
    if (ref != null && ref.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _verify(ref));
    }
  }

  Future<void> _verify(String referenceId) async {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;
    final updated = await context.read<SubscriptionCubit>().verifyPayment(
          pharmacyId: pharmacyId,
          referenceId: referenceId,
        );
    if (updated?.status == 'paid' && mounted) {
      await context.read<AuthCubit>().refreshSubscriptionStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.paymentStatusTitle)),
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
          final payment = state.activePayment ?? widget.initialPayment;
          if (payment == null) {
            return AppEmptyState(
              icon: Icons.payments_outlined,
              title: l10n.paymentStatusTitle,
              actionLabel: l10n.back,
              onAction: () => context.go(AppRoutes.subscriptions),
            );
          }

          final isPaid = payment.status == 'paid';
          final tone = isPaid
              ? AppStatusTone.success
              : (payment.status == 'pending' || payment.status == 'processing')
                  ? AppStatusTone.warning
                  : AppStatusTone.danger;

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
                      Center(
                        child: Icon(
                          isPaid
                              ? Icons.verified_rounded
                              : Icons.hourglass_top_rounded,
                          size: 56,
                          color: isPaid ? AppColors.primary : AppColors.warning,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: AppStatusBadge(
                          label: l10n.paymentStatusName(payment.status),
                          tone: tone,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isPaid
                            ? l10n.paymentVerifiedPaidMessage
                            : l10n.paymentPendingMessage,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(),
                      ),
                      _Row(
                        label: l10n.referenceIdLabel,
                        value: payment.referenceId,
                      ),
                      if (payment.waylTransactionId != null)
                        _Row(
                          label: l10n.waylTransactionIdLabel,
                          value: payment.waylTransactionId!,
                        ),
                      _Row(
                        label: l10n.amountDueLabel,
                        value: AppFormatters.formatIqd(
                          payment.amount,
                          localeCode,
                        ),
                      ),
                      _Row(
                        label: l10n.invoiceDateLabel,
                        value: AppFormatters.formatDateTime(
                          payment.createdAt,
                          localeCode,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (!isPaid) ...[
                        AppButton(
                          label: l10n.checkPaymentStatus,
                          expanded: true,
                          isLoading: state.isProcessingPayment,
                          icon: Icons.refresh_rounded,
                          onPressed: () => _verify(payment.referenceId),
                        ),
                        if (payment.paymentUrl != null &&
                            payment.paymentUrl!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          AppButton(
                            label: l10n.openCheckoutAgain,
                            variant: AppButtonVariant.secondary,
                            expanded: true,
                            icon: Icons.open_in_new_rounded,
                            onPressed: () async {
                              final uri = Uri.tryParse(payment.paymentUrl!);
                              if (uri != null) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                          ),
                        ],
                      ] else
                        AppButton(
                          label: l10n.navDashboard,
                          expanded: true,
                          onPressed: () => context.go(AppRoutes.dashboard),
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

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

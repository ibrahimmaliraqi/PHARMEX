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
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/core/widgets/confirm_dialog.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_state.dart';

class MedicineDetailsPage extends StatefulWidget {
  const MedicineDetailsPage({super.key, required this.medicineId});

  final String medicineId;

  @override
  State<MedicineDetailsPage> createState() => _MedicineDetailsPageState();
}

class _MedicineDetailsPageState extends State<MedicineDetailsPage> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId != null) {
      context.read<MedicinesCubit>().loadMedicineDetails(
            pharmacyId: pharmacyId,
            medicineId: widget.medicineId,
          );
    }
  }

  Future<void> _delete(Medicine med) async {
    final l10n = context.l10n;
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;

    final confirmed = await showConfirmDialog(
      context,
      title: l10n.deleteMedicineConfirmTitle,
      message: l10n.deleteMedicineConfirmMessage(med.name),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final res = await context.read<MedicinesCubit>().deleteMedicine(
          pharmacyId: pharmacyId,
          medicineId: med.id,
        );
    if (res != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.archived ? l10n.medicineArchived : l10n.medicineDeleted,
          ),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.medicines);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;
    final nearDays = authState.pharmacy?.nearExpiryDays ?? 90;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.medicineDetailsTitle)),
      body: BlocConsumer<MedicinesCubit, MedicinesState>(
        listener: (context, state) {
          if (state.error != null && !state.isLoading) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ErrorMapper.localizedMessage(l10n, state.error!)),
                backgroundColor: AppColors.danger,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.isLoading && state.selectedMedicine == null) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: AppLoadingSkeleton(itemCount: 3, height: 120),
            );
          }

          final med = state.selectedMedicine;
          if (med == null) {
            return AppEmptyState(
              icon: Icons.medication_outlined,
              title: l10n.noMedicinesEmptyTitle,
              actionLabel: l10n.retry,
              onAction: _load,
            );
          }

          return Align(
            alignment: Alignment.topCenter,
            child: ListView(
              padding: MediaQuery.sizeOf(context).width >= 720
                  ? AppSpacing.pagePaddingDesktop
                  : AppSpacing.pagePaddingMobile,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: med.signedImageUrl != null
                                      ? Image.network(
                                          med.signedImageUrl!,
                                          fit: BoxFit.cover,
                                        )
                                      : const Icon(
                                          Icons.medication_rounded,
                                          size: 34,
                                          color: AppColors.primary,
                                        ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        med.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium,
                                      ),
                                      if (med.activeIngredient.isNotEmpty)
                                        Text(
                                          med.activeIngredient,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          AppStatusBadge(
                                            label: l10n.inStockCount(
                                              med.availableStock,
                                            ),
                                            tone: med.availableStock == 0
                                                ? AppStatusTone.danger
                                                : AppStatusTone.success,
                                          ),
                                          AppStatusBadge(
                                            label: l10n.dosageFormName(
                                              med.dosageForm,
                                            ),
                                            tone: AppStatusTone.info,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 24,
                              runSpacing: 12,
                              children: [
                                _InfoItem(
                                  label: l10n.companyNameLabel,
                                  value: med.companyName.isEmpty
                                      ? l10n.none
                                      : med.companyName,
                                ),
                                _InfoItem(
                                  label: l10n.dosageLabel,
                                  value: med.dosage.isEmpty
                                      ? l10n.none
                                      : med.dosage,
                                ),
                                _InfoItem(
                                  label: l10n.barcodeLabel,
                                  value: med.barcode ?? l10n.none,
                                ),
                                _InfoItem(
                                  label: l10n.purchasePriceLabel,
                                  value: AppFormatters.formatIqd(
                                    med.purchasePrice,
                                    localeCode,
                                  ),
                                ),
                                _InfoItem(
                                  label: l10n.salePriceLabel,
                                  value: AppFormatters.formatIqd(
                                    med.salePrice,
                                    localeCode,
                                  ),
                                ),
                              ],
                            ),
                            if (authState.hasActiveSubscription) ...[
                              const SizedBox(height: 18),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  AppButton(
                                    label: l10n.manageBatches,
                                    icon: Icons.layers_outlined,
                                    compact: true,
                                    onPressed: () async {
                                      await context.push(
                                        AppRoutes.medicineBatches(med.id),
                                      );
                                      _load();
                                    },
                                  ),
                                  AppButton(
                                    label: l10n.edit,
                                    variant: AppButtonVariant.secondary,
                                    icon: Icons.edit_outlined,
                                    compact: true,
                                    onPressed: () async {
                                      await context.push(
                                        AppRoutes.editMedicine(med.id),
                                      );
                                      _load();
                                    },
                                  ),
                                  AppButton(
                                    label: l10n.delete,
                                    variant: AppButtonVariant.danger,
                                    icon: Icons.delete_outline_rounded,
                                    compact: true,
                                    onPressed: () => _delete(med),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.batchesSectionTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                ),
                                if (authState.hasActiveSubscription) ...[
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: () async {
                                      await context.push(
                                        AppRoutes.medicineBatches(med.id),
                                      );
                                      _load();
                                    },
                                    icon: const Icon(Icons.add_rounded),
                                    label: Text(l10n.addBatch),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (state.batches.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Center(child: Text(l10n.noBatchesEmpty)),
                              )
                            else
                              ...state.batches.map((batch) {
                                final days =
                                    batch.daysUntilExpiryAt(DateTime.now());
                                final tone = days < 0
                                    ? AppStatusTone.danger
                                    : days <= nearDays
                                        ? AppStatusTone.warning
                                        : AppStatusTone.success;
                                final statusText = days < 0
                                    ? l10n.expiredDaysAgo(days.abs())
                                    : l10n.daysRemaining(days);

                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '${l10n.batchNumberLabel}: ${batch.batchNumber}',
                                  ),
                                  subtitle: Text(
                                    '${l10n.expiryDateLabel}: ${AppFormatters.formatDate(batch.expiryDate, localeCode)} • '
                                    '${AppFormatters.formatIqd(batch.salePrice, localeCode)}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppStatusBadge(
                                        label: statusText,
                                        tone: tone,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        l10n.unitsCount(batch.quantity),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge,
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/utils/validators.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_empty_state.dart';
import 'package:pharmex/core/widgets/app_loading_skeleton.dart';
import 'package:pharmex/core/widgets/app_page_header.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/core/widgets/subscription_guard_banner.dart';
import 'package:pharmex/domain/entities/inventory_entities.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_cubit.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_state.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId != null) {
      context.read<InventoryCubit>().loadInventory(pharmacyId);
    }
  }

  Future<void> _openMovementDialog(List<Medicine> medicines) async {
    final l10n = context.l10n;
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null || medicines.isEmpty) return;

    final cubit = context.read<InventoryCubit>();
    String selectedMedId = medicines.first.id;
    String? selectedBatchId;
    String movementType = 'outgoing';
    final qtyCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await cubit.loadBatchesForMedicine(
      pharmacyId: pharmacyId,
      medicineId: selectedMedId,
    );
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => BlocProvider.value(
        value: cubit,
        child: StatefulBuilder(
          builder: (ctx, setDialogState) {
            final batches = cubit.state.selectedMedicineBatches;
            if (selectedBatchId == null && batches.isNotEmpty) {
              selectedBatchId = batches.first.id;
            }
            return AlertDialog(
              title: Text(l10n.recordMovement),
              content: SizedBox(
                width: 440,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.selectMedicineLabel,
                          style: Theme.of(ctx).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: selectedMedId,
                          isExpanded: true,
                          items: medicines
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(
                                    m.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) async {
                            if (v == null) return;
                            selectedMedId = v;
                            selectedBatchId = null;
                            await cubit.loadBatchesForMedicine(
                              pharmacyId: pharmacyId,
                              medicineId: v,
                            );
                            setDialogState(() {
                              final nextBatches =
                                  cubit.state.selectedMedicineBatches;
                              selectedBatchId = nextBatches.isNotEmpty
                                  ? nextBatches.first.id
                                  : null;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.selectBatchLabel,
                          style: Theme.of(ctx).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        if (batches.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              l10n.noBatchesEmpty,
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          )
                        else
                          DropdownButtonFormField<String>(
                            initialValue: selectedBatchId,
                            isExpanded: true,
                            items: batches
                                .map(
                                  (b) => DropdownMenuItem(
                                    value: b.id,
                                    child: Text(
                                      '${b.batchNumber} (${b.quantity})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setDialogState(() => selectedBatchId = v),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.movementTypeLabel,
                          style: Theme.of(ctx).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: movementType,
                          items: AppConstants.manualMovementTypes
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(l10n.movementTypeName(t)),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => movementType = v);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: l10n.batchQuantityLabel,
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          validator: (v) => AppValidators.positiveInt(v, l10n),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: '${l10n.notesLabel} (${l10n.optional})',
                          controller: notesCtrl,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                AppButton(
                  label: l10n.cancel,
                  variant: AppButtonVariant.ghost,
                  compact: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                AppButton(
                  label: l10n.confirm,
                  compact: true,
                  isLoading: cubit.state.isSubmitting,
                  onPressed: selectedBatchId == null
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          final messenger = ScaffoldMessenger.of(context);
                          final ok = await cubit.recordMovement(
                            pharmacyId: pharmacyId,
                            batchId: selectedBatchId!,
                            movementType: movementType,
                            quantity: int.parse(qtyCtrl.text.trim()),
                            notes: notesCtrl.text,
                          );
                          if (ok && ctx.mounted) {
                            Navigator.of(ctx).pop();
                            messenger.showSnackBar(
                              SnackBar(content: Text(l10n.movementRecorded)),
                            );
                          }
                        },
                ),
              ],
            );
          },
        ),
      ),
    );
    qtyCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: ListView(
        padding: MediaQuery.sizeOf(context).width >= 720
            ? AppSpacing.pagePaddingDesktop
            : AppSpacing.pagePaddingMobile,
        children: [
          BlocConsumer<InventoryCubit, InventoryState>(
            listener: (context, state) {
              if (state.error != null && !state.isLoading) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ErrorMapper.localizedMessage(l10n, state.error!),
                    ),
                    backgroundColor: AppColors.danger,
                  ),
                );
              }
            },
            builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPageHeader(
                    title: l10n.inventoryTitle,
                    actions: [
                      AppButton(
                        label: l10n.navExpiry,
                        variant: AppButtonVariant.secondary,
                        icon: Icons.event_busy_outlined,
                        compact: true,
                        onPressed: () => context.go(AppRoutes.expiry),
                      ),
                      AppButton(
                        label: l10n.recordMovement,
                        icon: Icons.swap_vert_rounded,
                        compact: true,
                        onPressed: authState.hasActiveSubscription
                            ? () => _openMovementDialog(state.medicines)
                            : () => context.go(AppRoutes.subscriptions),
                      ),
                    ],
                  ),
                  if (!authState.hasActiveSubscription)
                    const SubscriptionGuardBanner(),
                  if (state.isLoading && state.movements.isEmpty)
                    const AppLoadingSkeleton(itemCount: 5, height: 80)
                  else ...[
                    Text(
                      l10n.stockOverview,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    if (state.medicines.isEmpty)
                      AppEmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: l10n.noMedicinesEmptyTitle,
                      )
                    else
                      AppCard(
                        child: Column(
                          children: state.medicines.take(10).map((m) {
                            final low = m.availableStock <= m.lowStockThreshold;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(m.name),
                              subtitle: Text(
                                '${m.companyName} • ${l10n.dosageFormName(m.dosageForm)}',
                              ),
                              trailing: AppStatusBadge(
                                label: l10n.inStockCount(m.availableStock),
                                tone: m.availableStock == 0
                                    ? AppStatusTone.danger
                                    : low
                                        ? AppStatusTone.warning
                                        : AppStatusTone.success,
                              ),
                              onTap: () => context.push(
                                AppRoutes.medicineBatches(m.id),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.movementHistory,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    if (state.movements.isEmpty)
                      AppEmptyState(
                        icon: Icons.history_rounded,
                        title: l10n.noMovementsEmpty,
                      )
                    else
                      AppCard(
                        child: Column(
                          children: state.movements
                              .map(
                                (mov) => _MovementTile(
                                  movement: mov,
                                  localeCode: localeCode,
                                ),
                              )
                              .toList(),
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

class _MovementTile extends StatelessWidget {
  const _MovementTile({
    required this.movement,
    required this.localeCode,
  });

  final InventoryMovement movement;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPositive = movement.quantityDelta > 0;
    final sign = isPositive ? '+' : '';
    final tone = isPositive
        ? AppStatusTone.success
        : movement.movementType == 'damaged' ||
                movement.movementType == 'expired'
            ? AppStatusTone.danger
            : AppStatusTone.warning;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${movement.medicineName ?? ''} (${movement.batchNumber ?? ''})',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${l10n.movementTypeName(movement.movementType)} • '
        '${l10n.balanceAfterLabel(movement.balanceAfter)} • '
        '${AppFormatters.formatDateTime(movement.createdAt, localeCode)}'
        '${movement.notes != null && movement.notes!.isNotEmpty ? ' — ${movement.notes}' : ''}',
      ),
      trailing: AppStatusBadge(
        label: '$sign${movement.quantityDelta}',
        tone: tone,
      ),
    );
  }
}

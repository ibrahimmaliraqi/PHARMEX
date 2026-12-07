import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/utils/validators.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_empty_state.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_state.dart';

class MedicineBatchesPage extends StatefulWidget {
  const MedicineBatchesPage({super.key, required this.medicineId});

  final String medicineId;

  @override
  State<MedicineBatchesPage> createState() => _MedicineBatchesPageState();
}

class _MedicineBatchesPageState extends State<MedicineBatchesPage> {
  final _formKey = GlobalKey<FormState>();
  final _batchNumberController = TextEditingController();
  final _quantityController = TextEditingController();
  final _purchaseController = TextEditingController();
  final _saleController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 365));
  bool _pricesHydrated = false;

  @override
  void initState() {
    super.initState();
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId != null) {
      context.read<MedicinesCubit>().loadMedicineDetails(
            pharmacyId: pharmacyId,
            medicineId: widget.medicineId,
          );
    }
  }

  @override
  void dispose() {
    _batchNumberController.dispose();
    _quantityController.dispose();
    _purchaseController.dispose();
    _saleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;

    final ok = await context.read<MedicinesCubit>().receiveBatch(
          pharmacyId: pharmacyId,
          medicineId: widget.medicineId,
          batchNumber: _batchNumberController.text,
          quantity: int.parse(_quantityController.text.trim()),
          purchasePrice: double.parse(_purchaseController.text.trim()),
          salePrice: double.parse(_saleController.text.trim()),
          expiryDate: _expiryDate,
          notes: _notesController.text,
        );

    if (ok && mounted) {
      _batchNumberController.clear();
      _quantityController.clear();
      _notesController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.batchAddedSuccess)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;
    final nearDays = authState.pharmacy?.nearExpiryDays ?? 90;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.batchesTitle)),
      body: BlocConsumer<MedicinesCubit, MedicinesState>(
        listener: (context, state) {
          if (state.error != null && !state.isSubmitting) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ErrorMapper.localizedMessage(l10n, state.error!)),
                backgroundColor: AppColors.danger,
              ),
            );
          }
        },
        builder: (context, state) {
          final med = state.selectedMedicine;
          if (med != null && !_pricesHydrated) {
            _pricesHydrated = true;
            _purchaseController.text = med.purchasePrice.toStringAsFixed(0);
            _saleController.text = med.salePrice.toStringAsFixed(0);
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
                      if (med != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            '${med.name} — ${l10n.totalAvailableQty}: ${med.availableStock}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      if (authState.hasActiveSubscription)
                        AppCard(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.addBatch,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 14),
                                LayoutBuilder(
                                  builder: (context, c) {
                                    final wide = c.maxWidth >= 600;
                                    final fields = [
                                      AppTextField(
                                        label: l10n.batchNumberLabel,
                                        controller: _batchNumberController,
                                        validator: (v) =>
                                            AppValidators.requiredField(
                                          v,
                                          l10n,
                                        ),
                                      ),
                                      AppTextField(
                                        label: l10n.batchQuantityLabel,
                                        controller: _quantityController,
                                        keyboardType: TextInputType.number,
                                        validator: (v) =>
                                            AppValidators.positiveInt(v, l10n),
                                      ),
                                      AppTextField(
                                        label: l10n.purchasePriceLabel,
                                        controller: _purchaseController,
                                        keyboardType: TextInputType.number,
                                        validator: (v) =>
                                            AppValidators.nonNegativeNumber(
                                          v,
                                          l10n,
                                        ),
                                      ),
                                      AppTextField(
                                        label: l10n.salePriceLabel,
                                        controller: _saleController,
                                        keyboardType: TextInputType.number,
                                        validator: (v) =>
                                            AppValidators.nonNegativeNumber(
                                          v,
                                          l10n,
                                        ),
                                      ),
                                    ];
                                    if (!wide) {
                                      return Column(
                                        children: [
                                          for (final f in fields) ...[
                                            f,
                                            const SizedBox(height: 12),
                                          ],
                                        ],
                                      );
                                    }
                                    return Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: fields
                                          .map(
                                            (f) => SizedBox(
                                              width: (c.maxWidth - 12) / 2,
                                              child: f,
                                            ),
                                          )
                                          .toList(),
                                    );
                                  },
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _pickDate,
                                        icon: const Icon(
                                          Icons.calendar_today_outlined,
                                        ),
                                        label: Text(
                                          '${l10n.expiryDateLabel}: ${AppFormatters.formatDate(_expiryDate, localeCode)}',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                AppTextField(
                                  label:
                                      '${l10n.notesLabel} (${l10n.optional})',
                                  controller: _notesController,
                                ),
                                const SizedBox(height: 14),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: AppButton(
                                    label: l10n.receiveStock,
                                    icon: Icons.add_box_outlined,
                                    isLoading: state.isSubmitting,
                                    onPressed: _submit,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      if (state.batches.isEmpty)
                        AppEmptyState(
                          icon: Icons.layers_outlined,
                          title: l10n.noBatchesEmpty,
                        )
                      else
                        AppCard(
                          child: Column(
                            children: state.batches.map((b) {
                              final days = b.daysUntilExpiryAt(DateTime.now());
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
                                  '${l10n.batchNumberLabel}: ${b.batchNumber}',
                                ),
                                subtitle: Text(
                                  '${l10n.expiryDateLabel}: ${AppFormatters.formatDate(b.expiryDate, localeCode)} • '
                                  '${AppFormatters.formatIqd(b.salePrice, localeCode)}',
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
                                      l10n.unitsCount(b.quantity),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge,
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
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

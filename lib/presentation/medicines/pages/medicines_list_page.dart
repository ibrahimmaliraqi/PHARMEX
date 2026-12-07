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
import 'package:pharmex/core/widgets/subscription_guard_banner.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_state.dart';

class MedicinesListPage extends StatefulWidget {
  const MedicinesListPage({super.key});

  @override
  State<MedicinesListPage> createState() => _MedicinesListPageState();
}

class _MedicinesListPageState extends State<MedicinesListPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _load([String? query]) {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId != null) {
      context.read<MedicinesCubit>().loadMedicines(pharmacyId, query: query);
    }
  }

  Future<void> _scanAndSearch() async {
    final code = await context.push<String>(AppRoutes.scanner);
    if (code != null && code.isNotEmpty && mounted) {
      _searchController.text = code;
      _load(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;
    final wide = MediaQuery.sizeOf(context).width >= 880;

    return ListView(
      padding: MediaQuery.sizeOf(context).width >= 720
          ? AppSpacing.pagePaddingDesktop
          : AppSpacing.pagePaddingMobile,
      children: [
        AppPageHeader(
          title: l10n.medicinesTitle,
          actions: [
            AppButton(
              label: l10n.scanBarcode,
              variant: AppButtonVariant.secondary,
              icon: Icons.qr_code_scanner_rounded,
              compact: true,
              onPressed: _scanAndSearch,
            ),
            AppButton(
              label: l10n.addMedicineTitle,
              icon: Icons.add_rounded,
              compact: true,
              onPressed: authState.hasActiveSubscription
                  ? () => context.push(AppRoutes.addMedicine)
                  : () => context.go(AppRoutes.subscriptions),
            ),
          ],
        ),
        if (!authState.hasActiveSubscription) const SubscriptionGuardBanner(),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (value) => _load(value),
                decoration: InputDecoration(
                  hintText: l10n.searchMedicinesHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _load('');
                          },
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        BlocBuilder<MedicinesCubit, MedicinesState>(
          builder: (context, state) {
            if (state.isLoading && state.medicines.isEmpty) {
              return const AppLoadingSkeleton(itemCount: 5, height: 82);
            }
            if (state.error != null && state.medicines.isEmpty) {
              return AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: ErrorMapper.localizedMessage(l10n, state.error!),
                actionLabel: l10n.retry,
                onAction: () => _load(),
              );
            }
            if (state.medicines.isEmpty) {
              return AppEmptyState(
                icon: Icons.medication_outlined,
                title: l10n.noMedicinesEmptyTitle,
                subtitle: l10n.noMedicinesEmptySubtitle,
                actionLabel: authState.hasActiveSubscription
                    ? l10n.addMedicineTitle
                    : null,
                onAction: authState.hasActiveSubscription
                    ? () => context.push(AppRoutes.addMedicine)
                    : null,
              );
            }

            if (wide) {
              return AppCard(
                padding: EdgeInsets.zero,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    dataRowMinHeight: 56,
                    dataRowMaxHeight: 72,
                    columns: [
                      DataColumn(label: Text(l10n.medicineNameLabel)),
                      DataColumn(label: Text(l10n.activeIngredientLabel)),
                      DataColumn(label: Text(l10n.companyNameLabel)),
                      DataColumn(label: Text(l10n.dosageFormLabel)),
                      DataColumn(label: Text(l10n.salePriceLabel)),
                      DataColumn(label: Text(l10n.availableStock)),
                      DataColumn(label: Text(l10n.expiryDateLabel)),
                    ],
                    rows: state.medicines
                        .map(
                          (med) => DataRow(
                            onSelectChanged: (_) => context.push(
                              AppRoutes.medicineDetails(med.id),
                            ),
                            cells: [
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _MedicineAvatar(medicine: med),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          med.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (med.dosage.isNotEmpty)
                                          Text(
                                            med.dosage,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(Text(med.activeIngredient)),
                              DataCell(Text(med.companyName)),
                              DataCell(
                                Text(l10n.dosageFormName(med.dosageForm)),
                              ),
                              DataCell(
                                Text(
                                  AppFormatters.formatIqd(
                                    med.salePrice,
                                    localeCode,
                                  ),
                                ),
                              ),
                              DataCell(_StockBadge(medicine: med)),
                              DataCell(
                                Text(
                                  med.nearestExpiryDate != null
                                      ? AppFormatters.formatDate(
                                          med.nearestExpiryDate!,
                                          localeCode,
                                        )
                                      : l10n.none,
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              );
            }

            return Column(
              children: state.medicines
                  .map(
                    (med) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () =>
                            context.push(AppRoutes.medicineDetails(med.id)),
                        padding: AppSpacing.compactCardPadding,
                        child: Row(
                          children: [
                            _MedicineAvatar(medicine: med, size: 48),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    med.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      med.activeIngredient,
                                      med.dosage,
                                      l10n.dosageFormName(med.dosageForm),
                                    ].where((e) => e.isNotEmpty).join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      _StockBadge(medicine: med),
                                      Text(
                                        AppFormatters.formatIqd(
                                          med.salePrice,
                                          localeCode,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(color: AppColors.primary),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              context.isRtl
                                  ? Icons.chevron_left_rounded
                                  : Icons.chevron_right_rounded,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _MedicineAvatar extends StatelessWidget {
  const _MedicineAvatar({required this.medicine, this.size = 40});

  final Medicine medicine;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = medicine.signedImageUrl;
    if (url != null && url.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        Icons.medication_rounded,
        color: AppColors.primary,
        size: size * 0.52,
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stock = medicine.availableStock;
    final tone = stock == 0
        ? AppStatusTone.danger
        : stock <= medicine.lowStockThreshold
            ? AppStatusTone.warning
            : AppStatusTone.success;
    return AppStatusBadge(
      label: l10n.inStockCount(stock),
      tone: tone,
    );
  }
}

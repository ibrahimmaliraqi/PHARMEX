import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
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
import 'package:pharmex/core/widgets/confirm_dialog.dart';
import 'package:pharmex/domain/entities/inventory_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_cubit.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_state.dart';

class ExpiryManagementPage extends StatefulWidget {
  const ExpiryManagementPage({super.key});

  @override
  State<ExpiryManagementPage> createState() => _ExpiryManagementPageState();
}

class _ExpiryManagementPageState extends State<ExpiryManagementPage> {
  String _mode = 'near_expiry';
  late int _startYear;
  late int _startMonth;
  late int _endYear;
  late int _endMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startYear = now.year;
    _startMonth = now.month;
    final end = DateTime(now.year, now.month + 3, 1);
    _endYear = end.year;
    _endMonth = end.month;
    _load();
  }

  void _load() {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;
    context.read<InventoryCubit>().loadExpiryBatches(
          pharmacyId,
          mode: _mode,
          startYear: _startYear,
          startMonth: _startMonth,
          endYear: _endYear,
          endMonth: _endMonth,
        );
  }

  void _applyRange() {
    final l10n = context.l10n;
    final start = DateTime(_startYear, _startMonth, 1);
    final end = DateTime(_endYear, _endMonth, 1);
    if (start.isAfter(end)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.invalidDateRange),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    _load();
  }

  Future<void> _writeOffExpired(ExpiryBatchItem item) async {
    final l10n = context.l10n;
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;

    final confirmed = await showConfirmDialog(
      context,
      title: l10n.markAsExpiredWriteOff,
      message: '${item.medicineName} (${item.batchNumber}) — ${l10n.unitsCount(item.quantity)}',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final ok = await context.read<InventoryCubit>().recordMovement(
          pharmacyId: pharmacyId,
          batchId: item.batchId,
          movementType: 'expired',
          quantity: item.quantity,
          notes: 'Expired batch write-off',
        );
    if (ok && mounted) {
      _load();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.movementRecorded)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;
    final nowYear = DateTime.now().year;
    final years = List<int>.generate(12, (i) => nowYear - 2 + i);
    final months = List<int>.generate(12, (i) => i + 1);

    return ListView(
      padding: MediaQuery.sizeOf(context).width >= 720
          ? AppSpacing.pagePaddingDesktop
          : AppSpacing.pagePaddingMobile,
      children: [
        AppPageHeader(title: l10n.expiryManagementTitle),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'near_expiry',
                label: Text(l10n.tabNearExpiry),
              ),
              ButtonSegment(
                value: 'expired',
                label: Text(l10n.tabExpired),
              ),
              ButtonSegment(
                value: 'range',
                label: Text(l10n.tabCustomRange),
              ),
              ButtonSegment(
                value: 'all',
                label: Text(l10n.tabAllBatches),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (sel) {
              setState(() => _mode = sel.first);
              if (_mode != 'range') {
                _load();
              } else {
                _applyRange();
              }
            },
          ),
        ),
        const SizedBox(height: 14),
        if (_mode == 'range') ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth >= 640;
                    final startWidget = _MonthYearPickerGroup(
                      title: l10n.startMonthYear,
                      month: _startMonth,
                      year: _startYear,
                      months: months,
                      years: years,
                      localeCode: localeCode,
                      onMonthChanged: (m) => setState(() => _startMonth = m),
                      onYearChanged: (y) => setState(() => _startYear = y),
                    );
                    final endWidget = _MonthYearPickerGroup(
                      title: l10n.endMonthYear,
                      month: _endMonth,
                      year: _endYear,
                      months: months,
                      years: years,
                      localeCode: localeCode,
                      onMonthChanged: (m) => setState(() => _endMonth = m),
                      onYearChanged: (y) => setState(() => _endYear = y),
                    );
                    if (wide) {
                      return Row(
                        children: [
                          Expanded(child: startWidget),
                          const SizedBox(width: 16),
                          Expanded(child: endWidget),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        startWidget,
                        const SizedBox(height: 12),
                        endWidget,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AppButton(
                    label: l10n.applyDateFilter,
                    icon: Icons.filter_alt_outlined,
                    compact: true,
                    onPressed: _applyRange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        BlocBuilder<InventoryCubit, InventoryState>(
          builder: (context, state) {
            if (state.isLoading) {
              return const AppLoadingSkeleton(itemCount: 4, height: 84);
            }
            if (state.error != null) {
              return AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: ErrorMapper.localizedMessage(l10n, state.error!),
                actionLabel: l10n.retry,
                onAction: _load,
              );
            }
            if (state.expiryBatches.isEmpty) {
              return AppEmptyState(
                icon: Icons.event_available_rounded,
                title: l10n.noExpiryBatchesEmpty,
              );
            }

            return Column(
              children: state.expiryBatches.map((item) {
                final tone = item.expiryStatus == 'expired'
                    ? AppStatusTone.danger
                    : item.expiryStatus == 'near_expiry'
                        ? AppStatusTone.warning
                        : AppStatusTone.success;
                final statusLabel = item.daysUntilExpiry < 0
                    ? l10n.expiredDaysAgo(item.daysUntilExpiry.abs())
                    : l10n.daysRemaining(item.daysUntilExpiry);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () =>
                        context.push(AppRoutes.medicineDetails(item.medicineId)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.medicineName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${l10n.batchNumberLabel}: ${item.batchNumber} • '
                                '${l10n.expiryDateLabel}: ${AppFormatters.formatDate(item.expiryDate, localeCode)} • '
                                '${l10n.unitsCount(item.quantity)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            AppStatusBadge(label: statusLabel, tone: tone),
                            if (item.expiryStatus == 'expired' &&
                                authState.hasActiveSubscription) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: () => _writeOffExpired(item),
                                child: Text(l10n.markAsExpiredWriteOff),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _MonthYearPickerGroup extends StatelessWidget {
  const _MonthYearPickerGroup({
    required this.title,
    required this.month,
    required this.year,
    required this.months,
    required this.years,
    required this.localeCode,
    required this.onMonthChanged,
    required this.onYearChanged,
  });

  final String title;
  final int month;
  final int year;
  final List<int> months;
  final List<int> years;
  final String localeCode;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onYearChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: month,
                decoration: InputDecoration(labelText: l10n.monthLabel),
                items: months
                    .map(
                      (m) => DropdownMenuItem(
                        value: m,
                        child: Text(
                          DateFormat.MMM(localeCode)
                              .format(DateTime(2026, m, 1)),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) onMonthChanged(v);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: year,
                decoration: InputDecoration(labelText: l10n.yearLabel),
                items: years
                    .map(
                      (y) => DropdownMenuItem(
                        value: y,
                        child: Text(y.toString()),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) onYearChanged(v);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

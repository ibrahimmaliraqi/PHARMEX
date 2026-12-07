import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/error/app_exception.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_empty_state.dart';
import 'package:pharmex/core/widgets/app_loading_skeleton.dart';
import 'package:pharmex/core/widgets/app_page_header.dart';
import 'package:pharmex/core/widgets/subscription_guard_banner.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/reports/cubit/reports_cubit.dart';
import 'package:pharmex/presentation/reports/cubit/reports_state.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String _preset = '30d';

  @override
  void initState() {
    super.initState();
    _loadPreset('30d');
  }

  void _loadPreset(String preset) {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final DateTime start = switch (preset) {
      '7d' => today.subtract(const Duration(days: 6)),
      'month' => DateTime(today.year, today.month, 1),
      _ => today.subtract(const Duration(days: 29)),
    };
    setState(() => _preset = preset);
    context.read<ReportsCubit>().loadReports(
          pharmacyId,
          startDate: start,
          endDate: today,
        );
  }

  Future<void> _pickCustomRange() async {
    final state = context.read<ReportsCubit>().state;
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(
        start: state.startDate,
        end: state.endDate,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _preset = 'custom');
      context.read<ReportsCubit>().loadReports(
            pharmacyId,
            startDate: picked.start,
            endDate: picked.end,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;

    return ListView(
      padding: MediaQuery.sizeOf(context).width >= 720
          ? AppSpacing.pagePaddingDesktop
          : AppSpacing.pagePaddingMobile,
      children: [
        AppPageHeader(
          title: l10n.reportsTitle,
          actions: [
            AppButton(
              label: l10n.customDateRange,
              variant: AppButtonVariant.secondary,
              icon: Icons.date_range_outlined,
              compact: true,
              onPressed: _pickCustomRange,
            ),
          ],
        ),
        if (!authState.hasActiveSubscription) const SubscriptionGuardBanner(),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(value: '7d', label: Text(l10n.last7Days)),
              ButtonSegment(value: '30d', label: Text(l10n.last30Days)),
              ButtonSegment(value: 'month', label: Text(l10n.thisMonth)),
              if (_preset == 'custom')
                ButtonSegment(
                  value: 'custom',
                  label: Text(l10n.customDateRange),
                ),
            ],
            selected: {_preset},
            onSelectionChanged: (sel) {
              if (sel.first != 'custom') {
                _loadPreset(sel.first);
              }
            },
          ),
        ),
        const SizedBox(height: 16),
        BlocBuilder<ReportsCubit, ReportsState>(
          builder: (context, state) {
            if (state.isLoading && state.summary == null) {
              return const AppLoadingSkeleton(itemCount: 4, height: 100);
            }
            if (state.error != null) {
              if (state.error is SubscriptionRequiredException) {
                return AppEmptyState(
                  icon: Icons.workspace_premium_outlined,
                  title: l10n.errorSubscriptionRequired,
                );
              }
              return AppEmptyState(
                icon: Icons.analytics_outlined,
                title: ErrorMapper.localizedMessage(l10n, state.error!),
                actionLabel: l10n.retry,
                onAction: () => _loadPreset(_preset),
              );
            }

            final s = state.summary;
            if (s == null) return const SizedBox.shrink();

            final barPoints = s.salesSeries.length > 15
                ? s.salesSeries.sublist(s.salesSeries.length - 15)
                : s.salesSeries;
            final maxY = barPoints.fold<double>(
              1000,
              (prev, p) => p.totalSales > prev ? p.totalSales : prev,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${AppFormatters.formatDate(state.startDate, localeCode)} — '
                  '${AppFormatters.formatDate(state.endDate, localeCode)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, c) {
                    final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
                    const gap = 12.0;
                    final w = (c.maxWidth - gap * (cols - 1)) / cols;
                    final cards = [
                      AppMetricCard(
                        title: l10n.totalLabel,
                        value: AppFormatters.formatIqd(s.rangeSales, localeCode),
                        icon: Icons.payments_outlined,
                      ),
                      AppMetricCard(
                        title: l10n.estimatedProfit,
                        value: AppFormatters.formatIqd(
                          s.rangeEstimatedProfit,
                          localeCode,
                        ),
                        icon: Icons.trending_up_rounded,
                        accentColor: AppColors.primaryDark,
                      ),
                      AppMetricCard(
                        title: l10n.totalInvoices,
                        value: AppFormatters.formatNumber(
                          s.rangeInvoices,
                          localeCode,
                        ),
                        icon: Icons.receipt_long_outlined,
                        accentColor: AppColors.info,
                      ),
                      AppMetricCard(
                        title: l10n.totalDiscounts,
                        value: AppFormatters.formatIqd(
                          s.rangeDiscount,
                          localeCode,
                        ),
                        icon: Icons.discount_outlined,
                        accentColor: AppColors.warning,
                      ),
                    ];
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: cards
                          .map((card) => SizedBox(width: w, child: card))
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 18),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.salesTrendTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 220,
                        child: BarChart(
                          BarChartData(
                            maxY: maxY * 1.15,
                            gridData: const FlGridData(
                              show: true,
                              drawVerticalLine: false,
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 54,
                                  getTitlesWidget: (v, _) => Text(
                                    AppFormatters.formatNumber(v, localeCode),
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, _) {
                                    final idx = v.toInt();
                                    if (idx < 0 || idx >= barPoints.length) {
                                      return const SizedBox.shrink();
                                    }
                                    final d = barPoints[idx].day;
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        '${d.day}/${d.month}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: [
                              for (int i = 0; i < barPoints.length; i++)
                                BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: barPoints[i].totalSales,
                                      width: 14,
                                      borderRadius: BorderRadius.circular(5),
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (s.inventoryValuation != null)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.stockOverview,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 10),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.inventoryCostValue),
                          trailing: Text(
                            AppFormatters.formatIqd(
                              s.inventoryValuation!.activeCostValue,
                              localeCode,
                            ),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.inventoryRetailValue),
                          trailing: Text(
                            AppFormatters.formatIqd(
                              s.inventoryValuation!.activeRetailValue,
                              localeCode,
                            ),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.expiredStockValue),
                          trailing: Text(
                            AppFormatters.formatIqd(
                              s.inventoryValuation!.expiredCostValue,
                              localeCode,
                            ),
                            style: const TextStyle(color: AppColors.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth >= 820;
                    final payCard = AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.paymentBreakdownTitle,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          if (s.paymentBreakdown.isEmpty)
                            Text(l10n.noSalesYet)
                          else
                            ...s.paymentBreakdown.map(
                              (p) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  l10n.paymentMethodName(p.paymentMethod),
                                ),
                                subtitle: Text('${p.invoiceCount}'),
                                trailing: Text(
                                  AppFormatters.formatIqd(
                                    p.totalAmount,
                                    localeCode,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                    final movCard = AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.movementSummaryTitle,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          if (s.movementSummary.isEmpty)
                            Text(l10n.noMovementsEmpty)
                          else
                            ...s.movementSummary.map(
                              (m) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  l10n.movementTypeName(m.movementType),
                                ),
                                trailing: Text(l10n.unitsCount(m.totalUnits)),
                              ),
                            ),
                        ],
                      ),
                    );
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: payCard),
                          const SizedBox(width: 16),
                          Expanded(child: movCard),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        payCard,
                        const SizedBox(height: 16),
                        movCard,
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

import 'package:fl_chart/fl_chart.dart';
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
import 'package:pharmex/domain/entities/dashboard_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/dashboard/cubit/dashboard_cubit.dart';
import 'package:pharmex/presentation/dashboard/cubit/dashboard_state.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId != null) {
      context.read<DashboardCubit>().loadDashboard(pharmacyId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;
    final pharmacy = authState.pharmacy;

    return RefreshIndicator(
      onRefresh: () async {
        if (pharmacy != null) {
          final authCubit = context.read<AuthCubit>();
          final dashCubit = context.read<DashboardCubit>();
          await authCubit.refreshSubscriptionStatus();
          await dashCubit.loadDashboard(pharmacy.id);
        }
      },
      child: ListView(
        padding: MediaQuery.sizeOf(context).width >= 720
            ? AppSpacing.pagePaddingDesktop
            : AppSpacing.pagePaddingMobile,
        children: [
          AppPageHeader(
            title: l10n.dashboardTitle,
            subtitle: pharmacy?.name,
            actions: [
              AppButton(
                label: l10n.navPos,
                icon: Icons.point_of_sale_rounded,
                compact: true,
                onPressed: () => context.go(AppRoutes.pos),
              ),
              AppButton(
                label: l10n.addMedicineTitle,
                variant: AppButtonVariant.secondary,
                icon: Icons.add_rounded,
                compact: true,
                onPressed: () => context.push(AppRoutes.addMedicine),
              ),
            ],
          ),
          if (!authState.hasActiveSubscription) const SubscriptionGuardBanner(),
          BlocBuilder<DashboardCubit, DashboardState>(
            builder: (context, state) {
              if (state.isLoading && state.metrics == null) {
                return const AppLoadingSkeleton(itemCount: 4, height: 110);
              }
              if (state.error != null && state.metrics == null) {
                return AppEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: ErrorMapper.localizedMessage(l10n, state.error!),
                  actionLabel: l10n.retry,
                  onAction: _load,
                );
              }

              final metrics = state.metrics;
              if (metrics == null) {
                return const AppLoadingSkeleton(itemCount: 3, height: 96);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MetricsGrid(metrics: metrics, localeCode: localeCode),
                  const SizedBox(height: 20),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final chartCard = _SalesTrendCard(
                        series: metrics.salesSeries,
                        localeCode: localeCode,
                      );
                      final bestSellingCard = _BestSellingCard(
                        items: metrics.bestSellingMedicines,
                        localeCode: localeCode,
                      );
                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: chartCard),
                            const SizedBox(width: 16),
                            Expanded(flex: 2, child: bestSellingCard),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          chartCard,
                          const SizedBox(height: 16),
                          bestSellingCard,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final recentCard = _RecentTransactionsCard(
                        metrics: metrics,
                        localeCode: localeCode,
                      );
                      final lowStockCard = _LowStockCard(
                        items: metrics.lowStockMedicines,
                        localeCode: localeCode,
                      );
                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: recentCard),
                            const SizedBox(width: 16),
                            Expanded(flex: 2, child: lowStockCard),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          recentCard,
                          const SizedBox(height: 16),
                          lowStockCard,
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.metrics, required this.localeCode});

  final DashboardMetrics metrics;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 1060 ? 4 : (w >= 620 ? 2 : 1);
        const gap = 12.0;
        final cardWidth = (w - (gap * (cols - 1))) / cols;

        final cards = [
          AppMetricCard(
            title: l10n.todaySales,
            value: AppFormatters.formatIqd(metrics.todaySales, localeCode),
            icon: Icons.today_rounded,
            accentColor: AppColors.primary,
            onTap: () => context.go(AppRoutes.salesHistory),
          ),
          AppMetricCard(
            title: l10n.weeklySales,
            value: AppFormatters.formatIqd(metrics.weeklySales, localeCode),
            icon: Icons.date_range_rounded,
            accentColor: AppColors.info,
            onTap: () => context.go(AppRoutes.reports),
          ),
          AppMetricCard(
            title: l10n.monthlySales,
            value: AppFormatters.formatIqd(metrics.monthlySales, localeCode),
            icon: Icons.calendar_month_rounded,
            accentColor: AppColors.primaryDark,
            onTap: () => context.go(AppRoutes.reports),
          ),
          AppMetricCard(
            title: l10n.totalInvoices,
            value: AppFormatters.formatNumber(metrics.totalInvoices, localeCode),
            icon: Icons.receipt_long_rounded,
            accentColor: AppColors.primary,
            onTap: () => context.go(AppRoutes.salesHistory),
          ),
          AppMetricCard(
            title: l10n.totalMedicines,
            value:
                AppFormatters.formatNumber(metrics.totalMedicines, localeCode),
            icon: Icons.medication_rounded,
            accentColor: AppColors.primary,
            onTap: () => context.go(AppRoutes.medicines),
          ),
          AppMetricCard(
            title: l10n.availableStock,
            value: l10n.unitsCount(metrics.totalAvailableStock),
            icon: Icons.inventory_2_rounded,
            accentColor: AppColors.info,
            onTap: () => context.go(AppRoutes.inventory),
          ),
          AppMetricCard(
            title: l10n.nearExpiryMedicines,
            value: AppFormatters.formatNumber(
              metrics.nearExpiryBatchesCount,
              localeCode,
            ),
            subtitle: l10n.unitsCount(metrics.nearExpiryUnits),
            icon: Icons.schedule_rounded,
            accentColor: AppColors.warning,
            onTap: () => context.go(AppRoutes.expiry),
          ),
          AppMetricCard(
            title: l10n.expiredMedicines,
            value: AppFormatters.formatNumber(
              metrics.expiredBatchesCount,
              localeCode,
            ),
            subtitle: l10n.unitsCount(metrics.expiredUnits),
            icon: Icons.warning_amber_rounded,
            accentColor: AppColors.danger,
            onTap: () => context.go(AppRoutes.expiry),
          ),
        ];

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((c) => SizedBox(width: cardWidth, child: c))
              .toList(),
        );
      },
    );
  }
}

class _SalesTrendCard extends StatelessWidget {
  const _SalesTrendCard({required this.series, required this.localeCode});

  final List<SalesSeriesPoint> series;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final recentPoints =
        series.length > 14 ? series.sublist(series.length - 14) : series;
    final maxY = recentPoints.fold<double>(
      1000,
      (prev, e) => e.totalSales > prev ? e.totalSales : prev,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.salesTrendTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => context.go(AppRoutes.reports),
                child: Text(l10n.viewAll),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: recentPoints.isEmpty
                ? Center(child: Text(l10n.noSalesYet))
                : LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: maxY * 1.15,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: (maxY * 1.15) / 4,
                      ),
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
                            getTitlesWidget: (val, _) => Text(
                              AppFormatters.formatNumber(val, localeCode),
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: recentPoints.length > 7 ? 3 : 1,
                            getTitlesWidget: (val, _) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= recentPoints.length) {
                                return const SizedBox.shrink();
                              }
                              final d = recentPoints[idx].day;
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${d.day}/${d.month}',
                                  style: theme.textTheme.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: AppColors.primary,
                          barWidth: 3,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.primary.withValues(alpha: 0.12),
                          ),
                          spots: [
                            for (int i = 0; i < recentPoints.length; i++)
                              FlSpot(i.toDouble(), recentPoints[i].totalSales),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BestSellingCard extends StatelessWidget {
  const _BestSellingCard({required this.items, required this.localeCode});

  final List<BestSellingMedicine> items;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.bestSellingTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(child: Text(l10n.noSalesYet)),
            )
          else
            ...items.take(5).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.medicineName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                l10n.unitsCount(item.totalUnitsSold),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          AppFormatters.formatIqd(
                            item.totalRevenue,
                            localeCode,
                          ),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _RecentTransactionsCard extends StatelessWidget {
  const _RecentTransactionsCard({
    required this.metrics,
    required this.localeCode,
  });

  final DashboardMetrics metrics;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.recentTransactionsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => context.go(AppRoutes.salesHistory),
                child: Text(l10n.viewAll),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (metrics.recentSales.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text(l10n.noInvoicesEmpty)),
            )
          else
            ...metrics.recentSales.take(5).map(
                  (sale) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(sale.invoiceNumber),
                    subtitle: Text(
                      AppFormatters.formatDateTime(sale.createdAt, localeCode),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppStatusBadge(
                          label: l10n.paymentMethodName(sale.paymentMethod),
                          tone: AppStatusTone.info,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          AppFormatters.formatIqd(sale.totalAmount, localeCode),
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    onTap: () =>
                        context.push(AppRoutes.invoiceDetails(sale.id)),
                  ),
                ),
        ],
      ),
    );
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard({required this.items, required this.localeCode});

  final List<LowStockMedicine> items;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.lowStockAlertsTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text(l10n.noLowStock)),
            )
          else
            ...items.take(5).map(
                  (item) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      item.medicineName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: AppStatusBadge(
                      label: l10n.unitsCount(item.availableStock),
                      tone: item.availableStock == 0
                          ? AppStatusTone.danger
                          : AppStatusTone.warning,
                    ),
                    onTap: () => context.push(
                      AppRoutes.medicineDetails(item.medicineId),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

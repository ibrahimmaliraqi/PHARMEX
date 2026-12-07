import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_empty_state.dart';
import 'package:pharmex/core/widgets/app_loading_skeleton.dart';
import 'package:pharmex/core/widgets/app_page_header.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_state.dart';

class SalesHistoryPage extends StatefulWidget {
  const SalesHistoryPage({super.key});

  @override
  State<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends State<SalesHistoryPage> {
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
      context.read<PosCubit>().loadSalesHistory(pharmacyId, query: query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;

    return RefreshIndicator(
      onRefresh: () async => _load(_searchController.text),
      child: ListView(
        padding: MediaQuery.sizeOf(context).width >= 720
            ? AppSpacing.pagePaddingDesktop
            : AppSpacing.pagePaddingMobile,
        children: [
          AppPageHeader(title: l10n.salesHistoryTitle),
          TextField(
            controller: _searchController,
            onChanged: (v) => _load(v),
            decoration: InputDecoration(
              hintText: l10n.searchInvoicesHint,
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
          const SizedBox(height: 16),
          BlocBuilder<PosCubit, PosState>(
            builder: (context, state) {
              if (state.isLoadingSales && state.salesHistory.isEmpty) {
                return const AppLoadingSkeleton(itemCount: 5, height: 80);
              }
              if (state.error != null && state.salesHistory.isEmpty) {
                return AppEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: ErrorMapper.localizedMessage(l10n, state.error!),
                  actionLabel: l10n.retry,
                  onAction: () => _load(),
                );
              }
              if (state.salesHistory.isEmpty) {
                return AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: l10n.noInvoicesEmpty,
                );
              }

              return Column(
                children: state.salesHistory
                    .map(
                      (sale) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          onTap: () => context.push(
                            AppRoutes.invoiceDetails(sale.id),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sale.invoiceNumber,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        AppFormatters.formatDateTime(
                                          sale.createdAt,
                                          localeCode,
                                        ),
                                        if (sale.customerName != null &&
                                            sale.customerName!.isNotEmpty)
                                          sale.customerName!,
                                      ].join(' • '),
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              AppStatusBadge(
                                label:
                                    l10n.paymentMethodName(sale.paymentMethod),
                                tone: AppStatusTone.info,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                AppFormatters.formatIqd(
                                  sale.totalAmount,
                                  localeCode,
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(color: AppColors.primary),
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
      ),
    );
  }
}

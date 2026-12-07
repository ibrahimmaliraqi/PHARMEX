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
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_state.dart';
import 'package:pharmex/presentation/pos/pages/cart_page.dart';

class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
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
      context.read<PosCubit>().loadCatalog(pharmacyId, query: query);
    }
  }

  Future<void> _scanAndAdd() async {
    final l10n = context.l10n;
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;

    final code = await context.push<String>(AppRoutes.scanner);
    if (code == null || code.isEmpty || !mounted) return;

    final med = await context.read<PosCubit>().addByBarcode(
          pharmacyId: pharmacyId,
          barcode: code,
        );
    if (med == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.barcodeNotFound(code)),
          backgroundColor: AppColors.warning,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;
    final splitView = MediaQuery.sizeOf(context).width >= 960;

    return BlocConsumer<PosCubit, PosState>(
      listener: (context, state) {
        if (state.error != null && !state.isSubmittingSale) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ErrorMapper.localizedMessage(l10n, state.error!)),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      },
      builder: (context, state) {
        final catalogPane = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: l10n.posTitle,
              actions: [
                AppButton(
                  label: l10n.navSalesHistory,
                  variant: AppButtonVariant.secondary,
                  icon: Icons.receipt_long_outlined,
                  compact: true,
                  onPressed: () => context.go(AppRoutes.salesHistory),
                ),
                AppButton(
                  label: l10n.scanBarcode,
                  icon: Icons.qr_code_scanner_rounded,
                  compact: true,
                  onPressed: _scanAndAdd,
                ),
              ],
            ),
            if (!authState.hasActiveSubscription)
              const SubscriptionGuardBanner(),
            TextField(
              controller: _searchController,
              onChanged: (v) => _load(v),
              decoration: InputDecoration(
                hintText: l10n.posSearchHint,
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
            const SizedBox(height: 14),
            Expanded(
              child: state.isLoadingCatalog && state.catalog.isEmpty
                  ? const AppLoadingSkeleton(itemCount: 5, height: 82)
                  : state.catalog.isEmpty
                      ? AppEmptyState(
                          icon: Icons.medication_outlined,
                          title: l10n.noMedicinesEmptyTitle,
                        )
                      : LayoutBuilder(
                          builder: (context, c) {
                            final cols = c.maxWidth >= 680 ? 2 : 1;
                            if (cols == 1) {
                              return ListView.separated(
                                itemCount: state.catalog.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, idx) => _PosMedicineTile(
                                  medicine: state.catalog[idx],
                                  inCartQty: state.quantityInCart(
                                    state.catalog[idx].id,
                                  ),
                                  localeCode: localeCode,
                                  enabled: authState.hasActiveSubscription,
                                ),
                              );
                            }
                            return GridView.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisExtent: 126,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemCount: state.catalog.length,
                              itemBuilder: (context, idx) => _PosMedicineTile(
                                medicine: state.catalog[idx],
                                inCartQty: state.quantityInCart(
                                  state.catalog[idx].id,
                                ),
                                localeCode: localeCode,
                                enabled: authState.hasActiveSubscription,
                              ),
                            );
                          },
                        ),
            ),
          ],
        );

        if (splitView) {
          return Padding(
            padding: AppSpacing.pagePaddingDesktop,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: catalogPane),
                const SizedBox(width: 20),
                const SizedBox(
                  width: 390,
                  child: AppCard(
                    padding: EdgeInsets.all(16),
                    child: CartContentPanel(),
                  ),
                ),
              ],
            ),
          );
        }

        return Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 86),
              child: catalogPane,
            ),
            if (state.cart.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: AppCard(
                  backgroundColor: AppColors.primaryDark,
                  borderColor: AppColors.primaryDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.viewCart(state.totalItemCount),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: AppColors.primaryLight),
                            ),
                            Text(
                              AppFormatters.formatIqd(
                                state.finalTotal,
                                localeCode,
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                        ),
                        onPressed: () => context.push(AppRoutes.cart),
                        child: Text(l10n.cartTitle),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PosMedicineTile extends StatelessWidget {
  const _PosMedicineTile({
    required this.medicine,
    required this.inCartQty,
    required this.localeCode,
    required this.enabled,
  });

  final dynamic medicine;
  final int inCartQty;
  final String localeCode;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final available = medicine.availableStock as int;
    final canAdd = enabled && available > inCartQty;

    return AppCard(
      onTap: canAdd ? () => context.read<PosCubit>().addToCart(medicine) : null,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  medicine.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${medicine.activeIngredient} • ${medicine.dosage}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      AppFormatters.formatIqd(medicine.salePrice, localeCode),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.primary,
                          ),
                    ),
                    AppStatusBadge(
                      label: available > 0
                          ? l10n.inStockCount(available)
                          : l10n.outOfStock,
                      tone: available > 0
                          ? AppStatusTone.success
                          : AppStatusTone.danger,
                    ),
                    if (inCartQty > 0)
                      AppStatusBadge(
                        label: '×$inCartQty',
                        tone: AppStatusTone.info,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed:
                canAdd ? () => context.read<PosCubit>().addToCart(medicine) : null,
            icon: const Icon(Icons.add_shopping_cart_rounded),
          ),
        ],
      ),
    );
  }
}

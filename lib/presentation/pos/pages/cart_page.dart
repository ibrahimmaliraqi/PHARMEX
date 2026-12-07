import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_empty_state.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_state.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cartTitle)),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: CartContentPanel(isStandalonePage: true),
      ),
    );
  }
}

class CartContentPanel extends StatefulWidget {
  const CartContentPanel({super.key, this.isStandalonePage = false});

  final bool isStandalonePage;

  @override
  State<CartContentPanel> createState() => _CartContentPanelState();
}

class _CartContentPanelState extends State<CartContentPanel> {
  final _discountController = TextEditingController(text: '0');
  final _customerController = TextEditingController();

  @override
  void dispose() {
    _discountController.dispose();
    _customerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;
    final authState = context.watch<AuthCubit>().state;

    return BlocBuilder<PosCubit, PosState>(
      builder: (context, state) {
        if (state.cart.isEmpty) {
          return AppEmptyState(
            icon: Icons.shopping_cart_outlined,
            title: l10n.cartEmptyTitle,
            subtitle: l10n.cartEmptySubtitle,
          );
        }

        final cubit = context.read<PosCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.cartTitle, style: theme.textTheme.titleLarge),
                TextButton(
                  onPressed: cubit.clearCart,
                  child: Text(l10n.clear),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: state.cart.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, idx) {
                  final item = state.cart[idx];
                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.medicine.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              AppFormatters.formatIqd(
                                item.medicine.salePrice,
                                localeCode,
                              ),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => cubit.updateItemQuantity(
                          item.medicine.id,
                          item.quantity - 1,
                        ),
                      ),
                      Text(
                        '${item.quantity}',
                        style: theme.textTheme.titleMedium,
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => cubit.updateItemQuantity(
                          item.medicine.id,
                          item.quantity + 1,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.danger,
                        ),
                        onPressed: () => cubit.removeFromCart(item.medicine.id),
                      ),
                    ],
                  );
                },
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),
            AppTextField(
              label: l10n.customerNameLabel,
              controller: _customerController,
              onChanged: cubit.setCustomerName,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: l10n.discountLabel,
                    controller: _discountController,
                    keyboardType: TextInputType.number,
                    onChanged: (v) =>
                        cubit.setDiscount(double.tryParse(v.trim()) ?? 0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.paymentMethodLabel,
                        style: theme.textTheme.labelMedium,
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: state.paymentMethod,
                        items: AppConstants.paymentMethods
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(l10n.paymentMethodName(m)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) cubit.setPaymentMethod(v);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.subtotalLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppFormatters.formatIqd(state.subtotal, localeCode),
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.totalLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppFormatters.formatIqd(state.finalTotal, localeCode),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppButton(
              label: l10n.completeSale,
              expanded: true,
              icon: Icons.check_circle_outline_rounded,
              isLoading: state.isSubmittingSale,
              onPressed: authState.hasActiveSubscription &&
                      authState.pharmacy != null
                  ? () async {
                      final sale = await cubit.completeSale(
                        authState.pharmacy!.id,
                      );
                      if (sale != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              l10n.saleCompletedSuccess(sale.invoiceNumber),
                            ),
                          ),
                        );
                        if (widget.isStandalonePage) {
                          context.pushReplacement(
                            AppRoutes.invoiceDetails(sale.id),
                          );
                        } else {
                          context.push(AppRoutes.invoiceDetails(sale.id));
                        }
                      }
                    }
                  : null,
            ),
          ],
        );
      },
    );
  }
}

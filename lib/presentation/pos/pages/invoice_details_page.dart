import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_empty_state.dart';
import 'package:pharmex/core/widgets/app_loading_skeleton.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_state.dart';
import 'package:printing/printing.dart';

class InvoiceDetailsPage extends StatefulWidget {
  const InvoiceDetailsPage({super.key, required this.saleId});

  final String saleId;

  @override
  State<InvoiceDetailsPage> createState() => _InvoiceDetailsPageState();
}

class _InvoiceDetailsPageState extends State<InvoiceDetailsPage> {
  @override
  void initState() {
    super.initState();
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId != null) {
      context.read<PosCubit>().loadSaleDetails(
            pharmacyId: pharmacyId,
            saleId: widget.saleId,
          );
    }
  }

  Future<void> _exportPdf(SaleRecord sale) async {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final pharmacy = context.read<AuthCubit>().state.pharmacy;
    final isRtl = localeCode == 'ar';

    pw.Font? regularFont;
    pw.Font? boldFont;
    try {
      regularFont = isRtl
          ? await PdfGoogleFonts.cairoRegular()
          : await PdfGoogleFonts.interRegular();
      boldFont = isRtl
          ? await PdfGoogleFonts.cairoBold()
          : await PdfGoogleFonts.interBold();
    } catch (_) {
      // Fallback to default PDF font if offline
    }

    final doc = pw.Document();
    final theme = (regularFont != null && boldFont != null)
        ? pw.ThemeData.withFont(base: regularFont, bold: boldFont)
        : null;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        textDirection: isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              pharmacy?.name ?? 'PHARMEX',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.Text('${l10n.invoiceNumberLabel}: ${sale.invoiceNumber}'),
            pw.Text(
              '${l10n.invoiceDateLabel}: ${AppFormatters.formatDateTime(sale.createdAt, localeCode)}',
            ),
            if (sale.customerName != null && sale.customerName!.isNotEmpty)
              pw.Text('${l10n.customerNameLabel}: ${sale.customerName}'),
            pw.Divider(),
            pw.TableHelper.fromTextArray(
              headers: [
                l10n.medicineNameLabel,
                l10n.batchNumberLabel,
                l10n.batchQuantityLabel,
                l10n.salePriceLabel,
                l10n.totalLabel,
              ],
              data: sale.items
                  .map(
                    (i) => [
                      i.medicineName,
                      i.batchNumber,
                      '${i.quantity}',
                      AppFormatters.formatIqd(i.unitPrice, localeCode),
                      AppFormatters.formatIqd(i.lineTotal, localeCode),
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              '${l10n.subtotalLabel}: ${AppFormatters.formatIqd(sale.subtotal, localeCode)}',
            ),
            pw.Text(
              '${l10n.discountLabel}: ${AppFormatters.formatIqd(sale.discountAmount, localeCode)}',
            ),
            pw.Text(
              '${l10n.totalLabel}: ${AppFormatters.formatIqd(sale.totalAmount, localeCode)}',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (_) => doc.save());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final pharmacy = context.watch<AuthCubit>().state.pharmacy;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.invoiceDetailsTitle)),
      body: BlocBuilder<PosCubit, PosState>(
        builder: (context, state) {
          if (state.isLoadingSales && state.selectedSale == null) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: AppLoadingSkeleton(itemCount: 3, height: 110),
            );
          }

          final sale = state.selectedSale;
          if (sale == null) {
            return AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: l10n.noInvoicesEmpty,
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
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: AppCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pharmacy?.name ?? l10n.appName,
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${l10n.invoiceNumberLabel}: ${sale.invoiceNumber}',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    AppFormatters.formatDateTime(
                                      sale.createdAt,
                                      localeCode,
                                    ),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppStatusBadge(
                              label: l10n.paymentMethodName(sale.paymentMethod),
                              tone: AppStatusTone.success,
                            ),
                          ],
                        ),
                        if (sale.customerName != null &&
                            sale.customerName!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text('${l10n.customerNameLabel}: ${sale.customerName}'),
                        ],
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(),
                        ),
                        ...sale.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.medicineName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      Text(
                                        l10n.batchAllocatedLabel(
                                          item.batchNumber,
                                          AppFormatters.formatDate(
                                            item.expiryDate,
                                            localeCode,
                                          ),
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      AppFormatters.formatIqd(
                                        item.lineTotal,
                                        localeCode,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge,
                                    ),
                                    Text(
                                      '${item.quantity} × ${AppFormatters.formatIqd(item.unitPrice, localeCode)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(),
                        const SizedBox(height: 10),
                        _SummaryRow(
                          label: l10n.subtotalLabel,
                          value: AppFormatters.formatIqd(
                            sale.subtotal,
                            localeCode,
                          ),
                        ),
                        _SummaryRow(
                          label: l10n.discountLabel,
                          value: AppFormatters.formatIqd(
                            sale.discountAmount,
                            localeCode,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.totalLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppFormatters.formatIqd(
                                sale.totalAmount,
                                localeCode,
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(color: AppColors.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: AppButton(
                            label: l10n.printOrSharePdf,
                            icon: Icons.print_outlined,
                            onPressed: () => _exportPdf(sale),
                          ),
                        ),
                      ],
                    ),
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: 8),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }
}

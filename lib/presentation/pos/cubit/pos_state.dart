import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';

class PosState extends Equatable {
  const PosState({
    this.isLoadingCatalog = false,
    this.isSubmittingSale = false,
    this.isLoadingSales = false,
    this.catalog = const [],
    this.cart = const [],
    this.discountAmount = 0,
    this.paymentMethod = 'cash',
    this.customerName = '',
    this.notes = '',
    this.searchQuery = '',
    this.salesHistory = const [],
    this.selectedSale,
    this.lastCompletedSale,
    this.error,
    this.stockWarningMedicineName,
  });

  final bool isLoadingCatalog;
  final bool isSubmittingSale;
  final bool isLoadingSales;
  final List<Medicine> catalog;
  final List<CartItem> cart;
  final double discountAmount;
  final String paymentMethod;
  final String customerName;
  final String notes;
  final String searchQuery;
  final List<SaleRecord> salesHistory;
  final SaleRecord? selectedSale;
  final SaleRecord? lastCompletedSale;
  final Object? error;
  final String? stockWarningMedicineName;

  double get subtotal =>
      cart.fold<double>(0, (sum, item) => sum + item.lineTotal);

  double get finalTotal =>
      (subtotal - discountAmount).clamp(0, double.infinity);

  int get totalItemCount =>
      cart.fold<int>(0, (sum, item) => sum + item.quantity);

  int quantityInCart(String medicineId) {
    for (final item in cart) {
      if (item.medicine.id == medicineId) return item.quantity;
    }
    return 0;
  }

  PosState copyWith({
    bool? isLoadingCatalog,
    bool? isSubmittingSale,
    bool? isLoadingSales,
    List<Medicine>? catalog,
    List<CartItem>? cart,
    double? discountAmount,
    String? paymentMethod,
    String? customerName,
    String? notes,
    String? searchQuery,
    List<SaleRecord>? salesHistory,
    SaleRecord? selectedSale,
    SaleRecord? lastCompletedSale,
    bool clearCompletedSale = false,
    Object? error,
    bool clearError = false,
    String? stockWarningMedicineName,
    bool clearStockWarning = false,
  }) {
    return PosState(
      isLoadingCatalog: isLoadingCatalog ?? this.isLoadingCatalog,
      isSubmittingSale: isSubmittingSale ?? this.isSubmittingSale,
      isLoadingSales: isLoadingSales ?? this.isLoadingSales,
      catalog: catalog ?? this.catalog,
      cart: cart ?? this.cart,
      discountAmount: discountAmount ?? this.discountAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      customerName: customerName ?? this.customerName,
      notes: notes ?? this.notes,
      searchQuery: searchQuery ?? this.searchQuery,
      salesHistory: salesHistory ?? this.salesHistory,
      selectedSale: selectedSale ?? this.selectedSale,
      lastCompletedSale: clearCompletedSale
          ? null
          : (lastCompletedSale ?? this.lastCompletedSale),
      error: clearError ? null : (error ?? this.error),
      stockWarningMedicineName: clearStockWarning
          ? null
          : (stockWarningMedicineName ?? this.stockWarningMedicineName),
    );
  }

  @override
  List<Object?> get props => [
        isLoadingCatalog,
        isSubmittingSale,
        isLoadingSales,
        catalog,
        cart,
        discountAmount,
        paymentMethod,
        customerName,
        notes,
        searchQuery,
        salesHistory,
        selectedSale,
        lastCompletedSale,
        error,
        stockWarningMedicineName,
      ];
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/error/app_exception.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:pharmex/domain/repositories/pos_repository.dart';
import 'package:pharmex/presentation/pos/cubit/pos_state.dart';

class PosCubit extends Cubit<PosState> {
  PosCubit(this._posRepo, this._medicineRepo) : super(const PosState());

  final PosRepository _posRepo;
  final MedicineRepository _medicineRepo;

  Future<void> loadCatalog(String pharmacyId, {String? query}) async {
    final effectiveQuery = query ?? state.searchQuery;
    emit(
      state.copyWith(
        isLoadingCatalog: true,
        searchQuery: effectiveQuery,
        clearError: true,
        clearStockWarning: true,
      ),
    );
    try {
      final list = await _medicineRepo.listMedicines(
        pharmacyId: pharmacyId,
        query: effectiveQuery,
      );
      emit(state.copyWith(isLoadingCatalog: false, catalog: list));
    } catch (e) {
      emit(state.copyWith(isLoadingCatalog: false, error: e));
    }
  }

  bool addToCart(Medicine medicine) {
    final currentQty = state.quantityInCart(medicine.id);
    if (medicine.availableStock <= currentQty) {
      emit(
        state.copyWith(
          error: InsufficientStockException(
            medicineName: medicine.name,
            availableQuantity: medicine.availableStock,
          ),
          stockWarningMedicineName: medicine.name,
        ),
      );
      return false;
    }

    final updated = List<CartItem>.from(state.cart);
    final idx = updated.indexWhere((e) => e.medicine.id == medicine.id);
    if (idx >= 0) {
      updated[idx] = updated[idx].copyWith(quantity: currentQty + 1);
    } else {
      updated.add(CartItem(medicine: medicine, quantity: 1));
    }
    emit(
      state.copyWith(
        cart: updated,
        clearError: true,
        clearStockWarning: true,
      ),
    );
    return true;
  }

  Future<Medicine?> addByBarcode({
    required String pharmacyId,
    required String barcode,
  }) async {
    try {
      final med = await _medicineRepo.findByBarcode(
        pharmacyId: pharmacyId,
        barcode: barcode,
      );
      if (med == null) return null;
      addToCart(med);
      return med;
    } catch (e) {
      emit(state.copyWith(error: e));
      return null;
    }
  }

  void updateItemQuantity(String medicineId, int newQuantity) {
    final updated = List<CartItem>.from(state.cart);
    final idx = updated.indexWhere((e) => e.medicine.id == medicineId);
    if (idx < 0) return;

    if (newQuantity <= 0) {
      updated.removeAt(idx);
      final newSubtotal =
          updated.fold<double>(0, (sum, i) => sum + i.lineTotal);
      emit(
        state.copyWith(
          cart: updated,
          discountAmount: state.discountAmount.clamp(0, newSubtotal),
          clearError: true,
          clearStockWarning: true,
        ),
      );
      return;
    }

    final med = updated[idx].medicine;
    if (newQuantity > med.availableStock) {
      emit(
        state.copyWith(
          error: InsufficientStockException(
            medicineName: med.name,
            availableQuantity: med.availableStock,
          ),
          stockWarningMedicineName: med.name,
        ),
      );
      return;
    }

    updated[idx] = updated[idx].copyWith(quantity: newQuantity);
    emit(
      state.copyWith(
        cart: updated,
        clearError: true,
        clearStockWarning: true,
      ),
    );
  }

  void removeFromCart(String medicineId) {
    final updated = state.cart
        .where((e) => e.medicine.id != medicineId)
        .toList();
    final newSubtotal = updated.fold<double>(0, (sum, i) => sum + i.lineTotal);
    emit(
      state.copyWith(
        cart: updated,
        discountAmount: state.discountAmount.clamp(0, newSubtotal),
        clearError: true,
        clearStockWarning: true,
      ),
    );
  }

  void clearCart() {
    emit(
      state.copyWith(
        cart: const [],
        discountAmount: 0,
        customerName: '',
        notes: '',
        clearError: true,
        clearStockWarning: true,
      ),
    );
  }

  void setDiscount(double discount) {
    final clamped = discount.clamp(0.0, state.subtotal);
    emit(state.copyWith(discountAmount: clamped, clearError: true));
  }

  void setPaymentMethod(String method) {
    emit(state.copyWith(paymentMethod: method));
  }

  void setCustomerName(String name) {
    emit(state.copyWith(customerName: name));
  }

  void setNotes(String notes) {
    emit(state.copyWith(notes: notes));
  }

  Future<SaleRecord?> completeSale(String pharmacyId) async {
    if (state.cart.isEmpty) return null;
    emit(
      state.copyWith(
        isSubmittingSale: true,
        clearError: true,
        clearCompletedSale: true,
      ),
    );
    try {
      final sale = await _posRepo.createSale(
        pharmacyId: pharmacyId,
        items: state.cart,
        discountAmount: state.discountAmount,
        paymentMethod: state.paymentMethod,
        customerName: state.customerName,
        notes: state.notes,
      );

      // Refresh catalog stock immediately after FEFO deduction
      await loadCatalog(pharmacyId);

      emit(
        state.copyWith(
          isSubmittingSale: false,
          cart: const [],
          discountAmount: 0,
          customerName: '',
          notes: '',
          selectedSale: sale,
          lastCompletedSale: sale,
        ),
      );
      return sale;
    } catch (e) {
      emit(state.copyWith(isSubmittingSale: false, error: e));
      return null;
    }
  }

  Future<void> loadSalesHistory(String pharmacyId, {String? query}) async {
    emit(state.copyWith(isLoadingSales: true, clearError: true));
    try {
      final sales = await _posRepo.listSales(
        pharmacyId: pharmacyId,
        query: query,
      );
      emit(state.copyWith(isLoadingSales: false, salesHistory: sales));
    } catch (e) {
      emit(state.copyWith(isLoadingSales: false, error: e));
    }
  }

  Future<void> loadSaleDetails({
    required String pharmacyId,
    required String saleId,
  }) async {
    emit(state.copyWith(isLoadingSales: true, clearError: true));
    try {
      final sale = await _posRepo.getSaleById(
        pharmacyId: pharmacyId,
        saleId: saleId,
      );
      emit(state.copyWith(isLoadingSales: false, selectedSale: sale));
    } catch (e) {
      emit(state.copyWith(isLoadingSales: false, error: e));
    }
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/domain/entities/inventory_entities.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/repositories/inventory_repository.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_state.dart';

class InventoryCubit extends Cubit<InventoryState> {
  InventoryCubit(this._inventoryRepo, this._medicineRepo)
      : super(const InventoryState());

  final InventoryRepository _inventoryRepo;
  final MedicineRepository _medicineRepo;

  Future<void> loadInventory(String pharmacyId) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final results = await Future.wait([
        _medicineRepo.listMedicines(pharmacyId: pharmacyId),
        _inventoryRepo.listMovements(pharmacyId: pharmacyId),
      ]);
      emit(
        state.copyWith(
          isLoading: false,
          medicines: results[0] as List<Medicine>,
          movements: results[1] as List<InventoryMovement>,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }

  Future<void> loadBatchesForMedicine({
    required String pharmacyId,
    required String medicineId,
  }) async {
    try {
      final batches = await _medicineRepo.listBatches(
        pharmacyId: pharmacyId,
        medicineId: medicineId,
      );
      emit(state.copyWith(selectedMedicineBatches: batches));
    } catch (e) {
      emit(state.copyWith(error: e));
    }
  }

  Future<bool> recordMovement({
    required String pharmacyId,
    required String batchId,
    required String movementType,
    required int quantity,
    String? notes,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _inventoryRepo.recordMovement(
        pharmacyId: pharmacyId,
        batchId: batchId,
        movementType: movementType,
        quantity: quantity,
        notes: notes,
      );
      await loadInventory(pharmacyId);
      emit(state.copyWith(isSubmitting: false));
      return true;
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e));
      return false;
    }
  }

  Future<void> loadExpiryBatches(
    String pharmacyId, {
    String? mode,
    int? startYear,
    int? startMonth,
    int? endYear,
    int? endMonth,
  }) async {
    final effectiveMode = mode ?? state.expiryMode;
    final sy = startYear ?? state.startYear;
    final sm = startMonth ?? state.startMonth;
    final ey = endYear ?? state.endYear;
    final em = endMonth ?? state.endMonth;

    emit(
      state.copyWith(
        isLoading: true,
        expiryMode: effectiveMode,
        startYear: sy,
        startMonth: sm,
        endYear: ey,
        endMonth: em,
        clearError: true,
      ),
    );
    try {
      final items = await _inventoryRepo.listExpiryBatches(
        pharmacyId: pharmacyId,
        mode: effectiveMode,
        startYear: effectiveMode == 'range' ? sy : null,
        startMonth: effectiveMode == 'range' ? sm : null,
        endYear: effectiveMode == 'range' ? ey : null,
        endMonth: effectiveMode == 'range' ? em : null,
      );
      emit(state.copyWith(isLoading: false, expiryBatches: items));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }
}

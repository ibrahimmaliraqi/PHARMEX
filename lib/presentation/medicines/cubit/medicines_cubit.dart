import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_state.dart';

class MedicinesCubit extends Cubit<MedicinesState> {
  MedicinesCubit(this._repo) : super(const MedicinesState());

  final MedicineRepository _repo;

  Future<void> loadMedicines(String pharmacyId, {String? query}) async {
    final effectiveQuery = query ?? state.searchQuery;
    emit(
      state.copyWith(
        isLoading: true,
        searchQuery: effectiveQuery,
        clearError: true,
        clearActionCode: true,
      ),
    );
    try {
      final list = await _repo.listMedicines(
        pharmacyId: pharmacyId,
        query: effectiveQuery,
      );
      emit(state.copyWith(isLoading: false, medicines: list));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }

  Future<void> loadMedicineDetails({
    required String pharmacyId,
    required String medicineId,
  }) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final results = await Future.wait([
        _repo.getMedicineById(pharmacyId: pharmacyId, medicineId: medicineId),
        _repo.listBatches(pharmacyId: pharmacyId, medicineId: medicineId),
      ]);
      emit(
        state.copyWith(
          isLoading: false,
          selectedMedicine: results[0] as Medicine?,
          batches: results[1] as List<MedicineBatch>,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }

  Future<Medicine?> findByBarcode({
    required String pharmacyId,
    required String barcode,
  }) async {
    try {
      return await _repo.findByBarcode(
        pharmacyId: pharmacyId,
        barcode: barcode,
      );
    } catch (e) {
      emit(state.copyWith(error: e));
      return null;
    }
  }

  Future<Medicine?> createMedicine({
    required String pharmacyId,
    required String name,
    required String activeIngredient,
    required String companyName,
    required String dosage,
    required String dosageForm,
    required double purchasePrice,
    required double salePrice,
    String? barcode,
    int lowStockThreshold = 10,
    String? notes,
    Uint8List? imageBytes,
    String? imageExtension,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final created = await _repo.createMedicine(
        pharmacyId: pharmacyId,
        name: name,
        activeIngredient: activeIngredient,
        companyName: companyName,
        dosage: dosage,
        dosageForm: dosageForm,
        purchasePrice: purchasePrice,
        salePrice: salePrice,
        barcode: barcode,
        lowStockThreshold: lowStockThreshold,
        notes: notes,
        imageBytes: imageBytes,
        imageExtension: imageExtension,
      );
      await loadMedicines(pharmacyId);
      emit(
        state.copyWith(
          isSubmitting: false,
          selectedMedicine: created,
          lastActionMessageCode: 'created',
        ),
      );
      return created;
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e));
      return null;
    }
  }

  Future<Medicine?> updateMedicine({
    required String pharmacyId,
    required String medicineId,
    required String name,
    required String activeIngredient,
    required String companyName,
    required String dosage,
    required String dosageForm,
    required double purchasePrice,
    required double salePrice,
    String? barcode,
    int lowStockThreshold = 10,
    String? notes,
    String? existingImageUrl,
    bool removeImage = false,
    Uint8List? newImageBytes,
    String? newImageExtension,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final updated = await _repo.updateMedicine(
        pharmacyId: pharmacyId,
        medicineId: medicineId,
        name: name,
        activeIngredient: activeIngredient,
        companyName: companyName,
        dosage: dosage,
        dosageForm: dosageForm,
        purchasePrice: purchasePrice,
        salePrice: salePrice,
        barcode: barcode,
        lowStockThreshold: lowStockThreshold,
        notes: notes,
        existingImageUrl: existingImageUrl,
        removeImage: removeImage,
        newImageBytes: newImageBytes,
        newImageExtension: newImageExtension,
      );
      await loadMedicines(pharmacyId);
      emit(
        state.copyWith(
          isSubmitting: false,
          selectedMedicine: updated,
          lastActionMessageCode: 'updated',
        ),
      );
      return updated;
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e));
      return null;
    }
  }

  Future<({bool deleted, bool archived})?> deleteMedicine({
    required String pharmacyId,
    required String medicineId,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final result = await _repo.deleteMedicine(
        pharmacyId: pharmacyId,
        medicineId: medicineId,
      );
      await loadMedicines(pharmacyId);
      emit(
        state.copyWith(
          isSubmitting: false,
          clearSelectedMedicine: true,
          lastActionMessageCode: result.archived ? 'archived' : 'deleted',
        ),
      );
      return result;
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e));
      return null;
    }
  }

  Future<bool> receiveBatch({
    required String pharmacyId,
    required String medicineId,
    required String batchNumber,
    required int quantity,
    required double purchasePrice,
    required double salePrice,
    required DateTime expiryDate,
    String? notes,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _repo.receiveBatch(
        pharmacyId: pharmacyId,
        medicineId: medicineId,
        batchNumber: batchNumber,
        quantity: quantity,
        purchasePrice: purchasePrice,
        salePrice: salePrice,
        expiryDate: expiryDate,
        notes: notes,
      );
      await loadMedicineDetails(
        pharmacyId: pharmacyId,
        medicineId: medicineId,
      );
      await loadMedicines(pharmacyId);
      emit(
        state.copyWith(
          isSubmitting: false,
          lastActionMessageCode: 'batch_added',
        ),
      );
      return true;
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e));
      return false;
    }
  }
}

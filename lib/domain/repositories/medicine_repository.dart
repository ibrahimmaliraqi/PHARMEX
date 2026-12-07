import 'dart:typed_data';

import 'package:pharmex/domain/entities/medicine_entities.dart';

abstract class MedicineRepository {
  Future<List<Medicine>> listMedicines({
    required String pharmacyId,
    String? query,
  });

  Future<Medicine?> getMedicineById({
    required String pharmacyId,
    required String medicineId,
  });

  Future<Medicine?> findByBarcode({
    required String pharmacyId,
    required String barcode,
  });

  Future<Medicine> createMedicine({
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
  });

  Future<Medicine> updateMedicine({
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
  });

  Future<({bool deleted, bool archived})> deleteMedicine({
    required String pharmacyId,
    required String medicineId,
  });

  Future<List<MedicineBatch>> listBatches({
    required String pharmacyId,
    required String medicineId,
  });

  Future<MedicineBatch> receiveBatch({
    required String pharmacyId,
    required String medicineId,
    required String batchNumber,
    required int quantity,
    required double purchasePrice,
    required double salePrice,
    required DateTime expiryDate,
    String? notes,
  });
}

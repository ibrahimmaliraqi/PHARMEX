import 'package:pharmex/domain/entities/inventory_entities.dart';

abstract class InventoryRepository {
  Future<void> recordMovement({
    required String pharmacyId,
    required String batchId,
    required String movementType,
    required int quantity,
    String? notes,
  });

  Future<List<InventoryMovement>> listMovements({
    required String pharmacyId,
    String? medicineId,
    int limit = 100,
  });

  Future<List<ExpiryBatchItem>> listExpiryBatches({
    required String pharmacyId,
    required String mode,
    int? startYear,
    int? startMonth,
    int? endYear,
    int? endMonth,
  });
}

import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/domain/entities/inventory_entities.dart';
import 'package:pharmex/domain/repositories/inventory_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<void> recordMovement({
    required String pharmacyId,
    required String batchId,
    required String movementType,
    required int quantity,
    String? notes,
  }) async {
    try {
      await _client.rpc(
        'record_inventory_movement',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_batch_id': batchId,
          'p_movement_type': movementType,
          'p_quantity': quantity,
          'p_notes': notes?.trim(),
        },
      );
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<List<InventoryMovement>> listMovements({
    required String pharmacyId,
    String? medicineId,
    int limit = 100,
  }) async {
    try {
      var query = _client
          .from('inventory_movements')
          .select('*, medicines(name), medicine_batches(batch_number)')
          .eq('pharmacy_id', pharmacyId);

      if (medicineId != null && medicineId.isNotEmpty) {
        query = query.eq('medicine_id', medicineId);
      }

      final rows =
          await query.order('created_at', ascending: false).limit(limit);

      return List<Map<String, dynamic>>.from(rows)
          .map(InventoryMovement.fromJson)
          .toList();
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<List<ExpiryBatchItem>> listExpiryBatches({
    required String pharmacyId,
    required String mode,
    int? startYear,
    int? startMonth,
    int? endYear,
    int? endMonth,
  }) async {
    try {
      final rows = await _client.rpc(
        'get_expiry_batches',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_mode': mode,
          'p_start_year': startYear,
          'p_start_month': startMonth,
          'p_end_year': endYear,
          'p_end_month': endMonth,
        },
      );

      final list = List<Map<String, dynamic>>.from(rows as List);
      return list.map(ExpiryBatchItem.fromJson).toList();
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }
}

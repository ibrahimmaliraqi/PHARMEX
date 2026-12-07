import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';
import 'package:pharmex/domain/repositories/pos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PosRepositoryImpl implements PosRepository {
  PosRepositoryImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<SaleRecord> createSale({
    required String pharmacyId,
    required List<CartItem> items,
    required double discountAmount,
    required String paymentMethod,
    String? customerName,
    String? notes,
  }) async {
    try {
      final payloadItems = items
          .map(
            (e) => {
              'medicine_id': e.medicine.id,
              'quantity': e.quantity,
            },
          )
          .toList();

      final res = await _client.rpc(
        'create_pos_sale',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_items': payloadItems,
          'p_discount_amount': discountAmount,
          'p_payment_method': paymentMethod,
          'p_customer_name': customerName?.trim(),
          'p_notes': notes?.trim(),
        },
      );

      final map = Map<String, dynamic>.from(res as Map);
      final saleJson = Map<String, dynamic>.from(map['sale'] as Map);
      final itemsList = (map['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SaleItemRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      return SaleRecord.fromJson(saleJson, items: itemsList);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<List<SaleRecord>> listSales({
    required String pharmacyId,
    String? query,
    int limit = 100,
  }) async {
    try {
      var builder = _client
          .from('sales')
          .select('*, sale_items(*)')
          .eq('pharmacy_id', pharmacyId);

      final clean = query?.replaceAll(RegExp(r'[,()]'), ' ').trim();
      if (clean != null && clean.isNotEmpty) {
        builder = builder.or(
          'invoice_number.ilike.%$clean%,customer_name.ilike.%$clean%',
        );
      }

      final rows =
          await builder.order('created_at', ascending: false).limit(limit);

      return List<Map<String, dynamic>>.from(rows)
          .map((row) => SaleRecord.fromJson(row))
          .toList();
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<SaleRecord?> getSaleById({
    required String pharmacyId,
    required String saleId,
  }) async {
    try {
      final row = await _client
          .from('sales')
          .select('*, sale_items(*)')
          .eq('pharmacy_id', pharmacyId)
          .eq('id', saleId)
          .maybeSingle();

      return row != null ? SaleRecord.fromJson(row) : null;
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }
}

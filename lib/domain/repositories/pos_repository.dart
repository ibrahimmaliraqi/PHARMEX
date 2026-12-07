import 'package:pharmex/domain/entities/pos_entities.dart';

abstract class PosRepository {
  Future<SaleRecord> createSale({
    required String pharmacyId,
    required List<CartItem> items,
    required double discountAmount,
    required String paymentMethod,
    String? customerName,
    String? notes,
  });

  Future<List<SaleRecord>> listSales({
    required String pharmacyId,
    String? query,
    int limit = 100,
  });

  Future<SaleRecord?> getSaleById({
    required String pharmacyId,
    required String saleId,
  });
}

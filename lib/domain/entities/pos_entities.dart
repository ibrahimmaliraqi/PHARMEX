import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';

class CartItem extends Equatable {
  const CartItem({
    required this.medicine,
    required this.quantity,
  });

  final Medicine medicine;
  final int quantity;

  double get lineTotal => medicine.salePrice * quantity;

  CartItem copyWith({Medicine? medicine, int? quantity}) {
    return CartItem(
      medicine: medicine ?? this.medicine,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  List<Object?> get props => [medicine, quantity];
}

class SaleItemRecord extends Equatable {
  const SaleItemRecord({
    required this.id,
    required this.saleId,
    required this.medicineId,
    required this.batchId,
    required this.medicineName,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantity,
    required this.unitPrice,
    required this.costPrice,
    required this.lineTotal,
  });

  final String id;
  final String saleId;
  final String medicineId;
  final String batchId;
  final String medicineName;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantity;
  final double unitPrice;
  final double costPrice;
  final double lineTotal;

  factory SaleItemRecord.fromJson(Map<String, dynamic> json) {
    return SaleItemRecord(
      id: json['id'].toString(),
      saleId: json['sale_id'].toString(),
      medicineId: json['medicine_id'].toString(),
      batchId: json['batch_id'].toString(),
      medicineName: (json['medicine_name'] ?? '').toString(),
      batchNumber: (json['batch_number'] ?? '').toString(),
      expiryDate: DateTime.parse(json['expiry_date'].toString()),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      costPrice: (json['cost_price'] as num?)?.toDouble() ?? 0,
      lineTotal: (json['line_total'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        saleId,
        medicineId,
        batchId,
        medicineName,
        batchNumber,
        expiryDate,
        quantity,
        unitPrice,
        costPrice,
        lineTotal,
      ];
}

class SaleRecord extends Equatable {
  const SaleRecord({
    required this.id,
    required this.pharmacyId,
    required this.invoiceNumber,
    required this.cashierUserId,
    required this.subtotal,
    required this.discountAmount,
    required this.totalAmount,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    this.customerName,
    this.notes,
    this.items = const [],
  });

  final String id;
  final String pharmacyId;
  final String invoiceNumber;
  final String cashierUserId;
  final String? customerName;
  final double subtotal;
  final double discountAmount;
  final double totalAmount;
  final String paymentMethod;
  final String? notes;
  final String status;
  final DateTime createdAt;
  final List<SaleItemRecord> items;

  factory SaleRecord.fromJson(
    Map<String, dynamic> json, {
    List<SaleItemRecord>? items,
  }) {
    final nestedItems = json['sale_items'];
    final parsedItems = items ??
        (nestedItems is List
            ? nestedItems
                .whereType<Map<String, dynamic>>()
                .map(SaleItemRecord.fromJson)
                .toList()
            : const <SaleItemRecord>[]);

    return SaleRecord(
      id: json['id'].toString(),
      pharmacyId: (json['pharmacy_id'] ?? '').toString(),
      invoiceNumber: (json['invoice_number'] ?? '').toString(),
      cashierUserId: (json['cashier_user_id'] ?? '').toString(),
      customerName: json['customer_name']?.toString(),
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: (json['payment_method'] ?? 'cash').toString(),
      notes: json['notes']?.toString(),
      status: (json['status'] ?? 'completed').toString(),
      createdAt: DateTime.parse(json['created_at'].toString()),
      items: parsedItems,
    );
  }

  @override
  List<Object?> get props => [
        id,
        pharmacyId,
        invoiceNumber,
        cashierUserId,
        customerName,
        subtotal,
        discountAmount,
        totalAmount,
        paymentMethod,
        notes,
        status,
        createdAt,
        items,
      ];
}

import 'package:equatable/equatable.dart';

class InventoryMovement extends Equatable {
  const InventoryMovement({
    required this.id,
    required this.pharmacyId,
    required this.medicineId,
    required this.batchId,
    required this.movementType,
    required this.quantity,
    required this.quantityDelta,
    required this.balanceAfter,
    required this.createdAt,
    this.medicineName,
    this.batchNumber,
    this.referenceId,
    this.notes,
  });

  final String id;
  final String pharmacyId;
  final String medicineId;
  final String batchId;
  final String movementType;
  final int quantity;
  final int quantityDelta;
  final int balanceAfter;
  final DateTime createdAt;
  final String? medicineName;
  final String? batchNumber;
  final String? referenceId;
  final String? notes;

  factory InventoryMovement.fromJson(Map<String, dynamic> json) {
    final med = json['medicines'];
    final batch = json['medicine_batches'];
    return InventoryMovement(
      id: json['id'].toString(),
      pharmacyId: json['pharmacy_id'].toString(),
      medicineId: json['medicine_id'].toString(),
      batchId: json['batch_id'].toString(),
      movementType: (json['movement_type'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      quantityDelta: (json['quantity_delta'] as num?)?.toInt() ?? 0,
      balanceAfter: (json['balance_after'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'].toString()),
      medicineName: med is Map<String, dynamic>
          ? med['name']?.toString()
          : json['medicine_name']?.toString(),
      batchNumber: batch is Map<String, dynamic>
          ? batch['batch_number']?.toString()
          : json['batch_number']?.toString(),
      referenceId: json['reference_id']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        pharmacyId,
        medicineId,
        batchId,
        movementType,
        quantity,
        quantityDelta,
        balanceAfter,
        createdAt,
        medicineName,
        batchNumber,
        referenceId,
        notes,
      ];
}

class ExpiryBatchItem extends Equatable {
  const ExpiryBatchItem({
    required this.batchId,
    required this.medicineId,
    required this.medicineName,
    required this.activeIngredient,
    required this.companyName,
    required this.dosage,
    required this.dosageForm,
    required this.batchNumber,
    required this.quantity,
    required this.purchasePrice,
    required this.salePrice,
    required this.expiryDate,
    required this.daysUntilExpiry,
    required this.expiryStatus,
    this.barcode,
  });

  final String batchId;
  final String medicineId;
  final String medicineName;
  final String activeIngredient;
  final String companyName;
  final String? barcode;
  final String dosage;
  final String dosageForm;
  final String batchNumber;
  final int quantity;
  final double purchasePrice;
  final double salePrice;
  final DateTime expiryDate;
  final int daysUntilExpiry;
  final String expiryStatus;

  factory ExpiryBatchItem.fromJson(Map<String, dynamic> json) {
    return ExpiryBatchItem(
      batchId: json['batch_id'].toString(),
      medicineId: json['medicine_id'].toString(),
      medicineName: (json['medicine_name'] ?? '').toString(),
      activeIngredient: (json['active_ingredient'] ?? '').toString(),
      companyName: (json['company_name'] ?? '').toString(),
      barcode: json['barcode']?.toString(),
      dosage: (json['dosage'] ?? '').toString(),
      dosageForm: (json['dosage_form'] ?? 'tablet').toString(),
      batchNumber: (json['batch_number'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      purchasePrice: (json['purchase_price'] as num?)?.toDouble() ?? 0,
      salePrice: (json['sale_price'] as num?)?.toDouble() ?? 0,
      expiryDate: DateTime.parse(json['expiry_date'].toString()),
      daysUntilExpiry: (json['days_until_expiry'] as num?)?.toInt() ?? 0,
      expiryStatus: (json['expiry_status'] ?? 'valid').toString(),
    );
  }

  @override
  List<Object?> get props => [
        batchId,
        medicineId,
        medicineName,
        batchNumber,
        quantity,
        expiryDate,
        daysUntilExpiry,
        expiryStatus,
      ];
}

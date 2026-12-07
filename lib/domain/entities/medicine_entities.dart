import 'package:equatable/equatable.dart';

class Medicine extends Equatable {
  const Medicine({
    required this.id,
    required this.pharmacyId,
    required this.name,
    required this.activeIngredient,
    required this.companyName,
    required this.dosage,
    required this.dosageForm,
    required this.purchasePrice,
    required this.salePrice,
    required this.lowStockThreshold,
    required this.isActive,
    this.barcode,
    this.imageUrl,
    this.signedImageUrl,
    this.notes,
    this.availableStock = 0,
    this.nearestExpiryDate,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String pharmacyId;
  final String? barcode;
  final String name;
  final String activeIngredient;
  final String companyName;
  final String dosage;
  final String dosageForm;
  final double purchasePrice;
  final double salePrice;
  final String? imageUrl;
  final String? signedImageUrl;
  final int lowStockThreshold;
  final String? notes;
  final bool isActive;
  final int availableStock;
  final DateTime? nearestExpiryDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Medicine.fromJson(
    Map<String, dynamic> json, {
    int availableStock = 0,
    DateTime? nearestExpiryDate,
    String? signedImageUrl,
  }) {
    return Medicine(
      id: json['id'].toString(),
      pharmacyId: json['pharmacy_id'].toString(),
      barcode: json['barcode']?.toString(),
      name: (json['name'] ?? '').toString(),
      activeIngredient: (json['active_ingredient'] ?? '').toString(),
      companyName: (json['company_name'] ?? '').toString(),
      dosage: (json['dosage'] ?? '').toString(),
      dosageForm: (json['dosage_form'] ?? 'tablet').toString(),
      purchasePrice: (json['purchase_price'] as num?)?.toDouble() ?? 0,
      salePrice: (json['sale_price'] as num?)?.toDouble() ?? 0,
      imageUrl: json['image_url']?.toString(),
      signedImageUrl: signedImageUrl,
      lowStockThreshold: (json['low_stock_threshold'] as num?)?.toInt() ?? 10,
      notes: json['notes']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      availableStock: availableStock,
      nearestExpiryDate: nearestExpiryDate,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Medicine copyWith({
    int? availableStock,
    DateTime? nearestExpiryDate,
    String? signedImageUrl,
  }) {
    return Medicine(
      id: id,
      pharmacyId: pharmacyId,
      barcode: barcode,
      name: name,
      activeIngredient: activeIngredient,
      companyName: companyName,
      dosage: dosage,
      dosageForm: dosageForm,
      purchasePrice: purchasePrice,
      salePrice: salePrice,
      imageUrl: imageUrl,
      signedImageUrl: signedImageUrl ?? this.signedImageUrl,
      lowStockThreshold: lowStockThreshold,
      notes: notes,
      isActive: isActive,
      availableStock: availableStock ?? this.availableStock,
      nearestExpiryDate: nearestExpiryDate ?? this.nearestExpiryDate,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        pharmacyId,
        barcode,
        name,
        activeIngredient,
        companyName,
        dosage,
        dosageForm,
        purchasePrice,
        salePrice,
        imageUrl,
        signedImageUrl,
        lowStockThreshold,
        notes,
        isActive,
        availableStock,
        nearestExpiryDate,
        createdAt,
        updatedAt,
      ];
}

class MedicineBatch extends Equatable {
  const MedicineBatch({
    required this.id,
    required this.pharmacyId,
    required this.medicineId,
    required this.batchNumber,
    required this.quantity,
    required this.purchasePrice,
    required this.salePrice,
    required this.expiryDate,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String pharmacyId;
  final String medicineId;
  final String batchNumber;
  final int quantity;
  final double purchasePrice;
  final double salePrice;
  final DateTime expiryDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool isExpiredAt(DateTime referenceDate) {
    final today = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final exp = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return exp.isBefore(today);
  }

  int daysUntilExpiryAt(DateTime referenceDate) {
    final today = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final exp = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return exp.difference(today).inDays;
  }

  factory MedicineBatch.fromJson(Map<String, dynamic> json) {
    return MedicineBatch(
      id: json['id'].toString(),
      pharmacyId: json['pharmacy_id'].toString(),
      medicineId: json['medicine_id'].toString(),
      batchNumber: (json['batch_number'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      purchasePrice: (json['purchase_price'] as num?)?.toDouble() ?? 0,
      salePrice: (json['sale_price'] as num?)?.toDouble() ?? 0,
      expiryDate: DateTime.parse(json['expiry_date'].toString()),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        pharmacyId,
        medicineId,
        batchNumber,
        quantity,
        purchasePrice,
        salePrice,
        expiryDate,
        createdAt,
        updatedAt,
      ];
}

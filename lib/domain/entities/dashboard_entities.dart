import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';

class SalesSeriesPoint extends Equatable {
  const SalesSeriesPoint({
    required this.day,
    required this.totalSales,
    required this.invoiceCount,
  });

  final DateTime day;
  final double totalSales;
  final int invoiceCount;

  factory SalesSeriesPoint.fromJson(Map<String, dynamic> json) {
    return SalesSeriesPoint(
      day: DateTime.parse(json['day'].toString()),
      totalSales: (json['total_sales'] as num?)?.toDouble() ?? 0,
      invoiceCount: (json['invoice_count'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [day, totalSales, invoiceCount];
}

class BestSellingMedicine extends Equatable {
  const BestSellingMedicine({
    required this.medicineId,
    required this.medicineName,
    required this.totalUnitsSold,
    required this.totalRevenue,
  });

  final String medicineId;
  final String medicineName;
  final int totalUnitsSold;
  final double totalRevenue;

  factory BestSellingMedicine.fromJson(Map<String, dynamic> json) {
    return BestSellingMedicine(
      medicineId: json['medicine_id'].toString(),
      medicineName: (json['medicine_name'] ?? '').toString(),
      totalUnitsSold: (json['total_units_sold'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        medicineId,
        medicineName,
        totalUnitsSold,
        totalRevenue,
      ];
}

class LowStockMedicine extends Equatable {
  const LowStockMedicine({
    required this.medicineId,
    required this.medicineName,
    required this.lowStockThreshold,
    required this.availableStock,
  });

  final String medicineId;
  final String medicineName;
  final int lowStockThreshold;
  final int availableStock;

  factory LowStockMedicine.fromJson(Map<String, dynamic> json) {
    return LowStockMedicine(
      medicineId: json['medicine_id'].toString(),
      medicineName: (json['medicine_name'] ?? '').toString(),
      lowStockThreshold: (json['low_stock_threshold'] as num?)?.toInt() ?? 10,
      availableStock: (json['available_stock'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        medicineId,
        medicineName,
        lowStockThreshold,
        availableStock,
      ];
}

class PaymentBreakdownItem extends Equatable {
  const PaymentBreakdownItem({
    required this.paymentMethod,
    required this.invoiceCount,
    required this.totalAmount,
  });

  final String paymentMethod;
  final int invoiceCount;
  final double totalAmount;

  factory PaymentBreakdownItem.fromJson(Map<String, dynamic> json) {
    return PaymentBreakdownItem(
      paymentMethod: (json['payment_method'] ?? 'cash').toString(),
      invoiceCount: (json['invoice_count'] as num?)?.toInt() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props => [paymentMethod, invoiceCount, totalAmount];
}

class MovementSummaryItem extends Equatable {
  const MovementSummaryItem({
    required this.movementType,
    required this.eventCount,
    required this.totalUnits,
  });

  final String movementType;
  final int eventCount;
  final int totalUnits;

  factory MovementSummaryItem.fromJson(Map<String, dynamic> json) {
    return MovementSummaryItem(
      movementType: (json['movement_type'] ?? '').toString(),
      eventCount: (json['event_count'] as num?)?.toInt() ?? 0,
      totalUnits: (json['total_units'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [movementType, eventCount, totalUnits];
}

class InventoryValuation extends Equatable {
  const InventoryValuation({
    required this.activeCostValue,
    required this.activeRetailValue,
    required this.expiredCostValue,
  });

  final double activeCostValue;
  final double activeRetailValue;
  final double expiredCostValue;

  factory InventoryValuation.fromJson(Map<String, dynamic> json) {
    return InventoryValuation(
      activeCostValue: (json['active_cost_value'] as num?)?.toDouble() ?? 0,
      activeRetailValue: (json['active_retail_value'] as num?)?.toDouble() ?? 0,
      expiredCostValue: (json['expired_cost_value'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        activeCostValue,
        activeRetailValue,
        expiredCostValue,
      ];
}

class DashboardMetrics extends Equatable {
  const DashboardMetrics({
    required this.totalMedicines,
    required this.totalAvailableStock,
    required this.expiredBatchesCount,
    required this.expiredMedicinesCount,
    required this.expiredUnits,
    required this.nearExpiryBatchesCount,
    required this.nearExpiryMedicinesCount,
    required this.nearExpiryUnits,
    required this.todaySales,
    required this.weeklySales,
    required this.monthlySales,
    required this.rangeSales,
    required this.totalInvoices,
    required this.rangeInvoices,
    required this.rangeEstimatedProfit,
    required this.rangeDiscount,
    required this.nearExpiryDays,
    required this.bestSellingMedicines,
    required this.salesSeries,
    required this.recentSales,
    required this.lowStockMedicines,
    this.paymentBreakdown = const [],
    this.movementSummary = const [],
    this.inventoryValuation,
  });

  final int totalMedicines;
  final int totalAvailableStock;
  final int expiredBatchesCount;
  final int expiredMedicinesCount;
  final int expiredUnits;
  final int nearExpiryBatchesCount;
  final int nearExpiryMedicinesCount;
  final int nearExpiryUnits;
  final double todaySales;
  final double weeklySales;
  final double monthlySales;
  final double rangeSales;
  final int totalInvoices;
  final int rangeInvoices;
  final double rangeEstimatedProfit;
  final double rangeDiscount;
  final int nearExpiryDays;
  final List<BestSellingMedicine> bestSellingMedicines;
  final List<SalesSeriesPoint> salesSeries;
  final List<SaleRecord> recentSales;
  final List<LowStockMedicine> lowStockMedicines;
  final List<PaymentBreakdownItem> paymentBreakdown;
  final List<MovementSummaryItem> movementSummary;
  final InventoryValuation? inventoryValuation;

  factory DashboardMetrics.fromJson(Map<String, dynamic> json) {
    final bestList = (json['best_selling_medicines'] as List?) ?? const [];
    final seriesList = (json['sales_series'] as List?) ?? const [];
    final recentList = (json['recent_sales'] as List?) ?? const [];
    final lowList = (json['low_stock_medicines'] as List?) ?? const [];
    final payList = (json['payment_breakdown'] as List?) ?? const [];
    final movList = (json['movement_summary'] as List?) ?? const [];

    return DashboardMetrics(
      totalMedicines: (json['total_medicines'] as num?)?.toInt() ?? 0,
      totalAvailableStock:
          (json['total_available_stock'] as num?)?.toInt() ?? 0,
      expiredBatchesCount:
          (json['expired_batches_count'] as num?)?.toInt() ?? 0,
      expiredMedicinesCount:
          (json['expired_medicines_count'] as num?)?.toInt() ?? 0,
      expiredUnits: (json['expired_units'] as num?)?.toInt() ?? 0,
      nearExpiryBatchesCount:
          (json['near_expiry_batches_count'] as num?)?.toInt() ?? 0,
      nearExpiryMedicinesCount:
          (json['near_expiry_medicines_count'] as num?)?.toInt() ?? 0,
      nearExpiryUnits: (json['near_expiry_units'] as num?)?.toInt() ?? 0,
      todaySales: (json['today_sales'] as num?)?.toDouble() ?? 0,
      weeklySales: (json['weekly_sales'] as num?)?.toDouble() ?? 0,
      monthlySales: (json['monthly_sales'] as num?)?.toDouble() ?? 0,
      rangeSales: (json['range_sales'] as num?)?.toDouble() ?? 0,
      totalInvoices: (json['total_invoices'] as num?)?.toInt() ?? 0,
      rangeInvoices: (json['range_invoices'] as num?)?.toInt() ?? 0,
      rangeEstimatedProfit:
          (json['range_estimated_profit'] as num?)?.toDouble() ?? 0,
      rangeDiscount: (json['range_discount'] as num?)?.toDouble() ?? 0,
      nearExpiryDays: (json['near_expiry_days'] as num?)?.toInt() ?? 90,
      bestSellingMedicines: bestList
          .whereType<Map<String, dynamic>>()
          .map(BestSellingMedicine.fromJson)
          .toList(),
      salesSeries: seriesList
          .whereType<Map<String, dynamic>>()
          .map(SalesSeriesPoint.fromJson)
          .toList(),
      recentSales: recentList
          .whereType<Map<String, dynamic>>()
          .map(SaleRecord.fromJson)
          .toList(),
      lowStockMedicines: lowList
          .whereType<Map<String, dynamic>>()
          .map(LowStockMedicine.fromJson)
          .toList(),
      paymentBreakdown: payList
          .whereType<Map<String, dynamic>>()
          .map(PaymentBreakdownItem.fromJson)
          .toList(),
      movementSummary: movList
          .whereType<Map<String, dynamic>>()
          .map(MovementSummaryItem.fromJson)
          .toList(),
      inventoryValuation: json['inventory_valuation'] is Map<String, dynamic>
          ? InventoryValuation.fromJson(
              json['inventory_valuation'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  @override
  List<Object?> get props => [
        totalMedicines,
        totalAvailableStock,
        expiredBatchesCount,
        nearExpiryBatchesCount,
        todaySales,
        weeklySales,
        monthlySales,
        rangeSales,
        totalInvoices,
        rangeInvoices,
        rangeEstimatedProfit,
        bestSellingMedicines,
        salesSeries,
        recentSales,
        lowStockMedicines,
        paymentBreakdown,
        movementSummary,
        inventoryValuation,
      ];
}

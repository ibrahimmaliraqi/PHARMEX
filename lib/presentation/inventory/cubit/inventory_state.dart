import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/inventory_entities.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';

class InventoryState extends Equatable {
  const InventoryState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.medicines = const [],
    this.selectedMedicineBatches = const [],
    this.movements = const [],
    this.expiryBatches = const [],
    this.expiryMode = 'near_expiry',
    this.startYear = 2026,
    this.startMonth = 12,
    this.endYear = 2027,
    this.endMonth = 3,
    this.error,
  });

  final bool isLoading;
  final bool isSubmitting;
  final List<Medicine> medicines;
  final List<MedicineBatch> selectedMedicineBatches;
  final List<InventoryMovement> movements;
  final List<ExpiryBatchItem> expiryBatches;
  final String expiryMode;
  final int startYear;
  final int startMonth;
  final int endYear;
  final int endMonth;
  final Object? error;

  InventoryState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    List<Medicine>? medicines,
    List<MedicineBatch>? selectedMedicineBatches,
    List<InventoryMovement>? movements,
    List<ExpiryBatchItem>? expiryBatches,
    String? expiryMode,
    int? startYear,
    int? startMonth,
    int? endYear,
    int? endMonth,
    Object? error,
    bool clearError = false,
  }) {
    return InventoryState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      medicines: medicines ?? this.medicines,
      selectedMedicineBatches:
          selectedMedicineBatches ?? this.selectedMedicineBatches,
      movements: movements ?? this.movements,
      expiryBatches: expiryBatches ?? this.expiryBatches,
      expiryMode: expiryMode ?? this.expiryMode,
      startYear: startYear ?? this.startYear,
      startMonth: startMonth ?? this.startMonth,
      endYear: endYear ?? this.endYear,
      endMonth: endMonth ?? this.endMonth,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isSubmitting,
        medicines,
        selectedMedicineBatches,
        movements,
        expiryBatches,
        expiryMode,
        startYear,
        startMonth,
        endYear,
        endMonth,
        error,
      ];
}

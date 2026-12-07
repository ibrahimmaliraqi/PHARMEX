import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';

class MedicinesState extends Equatable {
  const MedicinesState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.medicines = const [],
    this.selectedMedicine,
    this.batches = const [],
    this.searchQuery = '',
    this.error,
    this.lastActionMessageCode,
  });

  final bool isLoading;
  final bool isSubmitting;
  final List<Medicine> medicines;
  final Medicine? selectedMedicine;
  final List<MedicineBatch> batches;
  final String searchQuery;
  final Object? error;
  final String? lastActionMessageCode;

  MedicinesState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    List<Medicine>? medicines,
    Medicine? selectedMedicine,
    bool clearSelectedMedicine = false,
    List<MedicineBatch>? batches,
    String? searchQuery,
    Object? error,
    bool clearError = false,
    String? lastActionMessageCode,
    bool clearActionCode = false,
  }) {
    return MedicinesState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      medicines: medicines ?? this.medicines,
      selectedMedicine: clearSelectedMedicine
          ? null
          : (selectedMedicine ?? this.selectedMedicine),
      batches: batches ?? this.batches,
      searchQuery: searchQuery ?? this.searchQuery,
      error: clearError ? null : (error ?? this.error),
      lastActionMessageCode: clearActionCode
          ? null
          : (lastActionMessageCode ?? this.lastActionMessageCode),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isSubmitting,
        medicines,
        selectedMedicine,
        batches,
        searchQuery,
        error,
        lastActionMessageCode,
      ];
}

import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/dashboard_entities.dart';

class ReportsState extends Equatable {
  const ReportsState({
    this.isLoading = false,
    required this.startDate,
    required this.endDate,
    this.summary,
    this.error,
  });

  factory ReportsState.initial() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return ReportsState(
      startDate: today.subtract(const Duration(days: 29)),
      endDate: today,
    );
  }

  final bool isLoading;
  final DateTime startDate;
  final DateTime endDate;
  final DashboardMetrics? summary;
  final Object? error;

  ReportsState copyWith({
    bool? isLoading,
    DateTime? startDate,
    DateTime? endDate,
    DashboardMetrics? summary,
    Object? error,
    bool clearError = false,
  }) {
    return ReportsState(
      isLoading: isLoading ?? this.isLoading,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      summary: summary ?? this.summary,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [isLoading, startDate, endDate, summary, error];
}

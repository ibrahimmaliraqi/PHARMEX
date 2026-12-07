import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/dashboard_entities.dart';

class DashboardState extends Equatable {
  const DashboardState({
    this.isLoading = false,
    this.metrics,
    this.error,
  });

  final bool isLoading;
  final DashboardMetrics? metrics;
  final Object? error;

  DashboardState copyWith({
    bool? isLoading,
    DashboardMetrics? metrics,
    Object? error,
    bool clearError = false,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      metrics: metrics ?? this.metrics,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [isLoading, metrics, error];
}

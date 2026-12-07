import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/domain/repositories/dashboard_repository.dart';
import 'package:pharmex/presentation/dashboard/cubit/dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._repo) : super(const DashboardState());

  final DashboardRepository _repo;

  Future<void> loadDashboard(
    String pharmacyId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final metrics = await _repo.getDashboardMetrics(
        pharmacyId: pharmacyId,
        startDate: startDate,
        endDate: endDate,
      );
      emit(state.copyWith(isLoading: false, metrics: metrics));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }
}

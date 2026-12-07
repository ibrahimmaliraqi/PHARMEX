import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/domain/repositories/dashboard_repository.dart';
import 'package:pharmex/presentation/reports/cubit/reports_state.dart';

class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit(this._repo) : super(ReportsState.initial());

  final DashboardRepository _repo;

  Future<void> loadReports(
    String pharmacyId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final start = startDate ?? state.startDate;
    final end = endDate ?? state.endDate;
    emit(
      state.copyWith(
        isLoading: true,
        startDate: start,
        endDate: end,
        clearError: true,
      ),
    );
    try {
      final summary = await _repo.getReportsSummary(
        pharmacyId: pharmacyId,
        startDate: start,
        endDate: end,
      );
      emit(state.copyWith(isLoading: false, summary: summary));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }
}

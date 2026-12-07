import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/domain/entities/dashboard_entities.dart';
import 'package:pharmex/domain/repositories/dashboard_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(this._client);

  final SupabaseClient _client;

  String _formatDateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<DashboardMetrics> getDashboardMetrics({
    required String pharmacyId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final res = await _client.rpc(
        'get_dashboard_metrics',
        params: {
          'p_pharmacy_id': pharmacyId,
          if (startDate != null) 'p_start_date': _formatDateOnly(startDate),
          if (endDate != null) 'p_end_date': _formatDateOnly(endDate),
        },
      );
      return DashboardMetrics.fromJson(Map<String, dynamic>.from(res as Map));
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<DashboardMetrics> getReportsSummary({
    required String pharmacyId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final res = await _client.rpc(
        'get_reports_summary',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_start_date': _formatDateOnly(startDate),
          'p_end_date': _formatDateOnly(endDate),
        },
      );
      return DashboardMetrics.fromJson(Map<String, dynamic>.from(res as Map));
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }
}

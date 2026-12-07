import 'package:pharmex/domain/entities/dashboard_entities.dart';

abstract class DashboardRepository {
  Future<DashboardMetrics> getDashboardMetrics({
    required String pharmacyId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<DashboardMetrics> getReportsSummary({
    required String pharmacyId,
    required DateTime startDate,
    required DateTime endDate,
  });
}

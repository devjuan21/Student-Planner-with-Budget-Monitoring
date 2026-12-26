import 'package:student_planner/features/dashboard/models/dashboard_summary.dart';
import 'package:student_planner/features/dashboard/repositories/dashboard_repository.dart';

/// Application service coordinating dashboard data retrieval.
class DashboardService {
  const DashboardService(this._repository);

  final DashboardRepository _repository;

  Future<DashboardSummary> loadSummary() => _repository.fetchSummary();
}

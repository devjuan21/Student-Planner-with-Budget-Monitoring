import 'package:student_planner/features/dashboard/models/dashboard_summary.dart';

/// Repository contract for loading dashboard summary data.
abstract interface class DashboardRepository {
  Future<DashboardSummary> fetchSummary();
}

/// Initial repository implementation returning an empty summary until
/// persistent storage or backend synchronization is configured.
class LocalDashboardRepository implements DashboardRepository {
  const LocalDashboardRepository();

  @override
  Future<DashboardSummary> fetchSummary() async {
    return const DashboardSummary.empty();
  }
}

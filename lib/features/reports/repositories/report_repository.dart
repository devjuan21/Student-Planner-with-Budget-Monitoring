import 'package:student_planner/features/reports/models/report_filter.dart';

/// Repository contract for loading report datasets.
abstract interface class ReportRepository {
  Future<bool> hasReportData(ReportFilter filter);
}

class LocalReportRepository implements ReportRepository {
  const LocalReportRepository();

  @override
  Future<bool> hasReportData(ReportFilter filter) async => false;
}

import 'package:student_planner/features/reports/models/report_filter.dart';
import 'package:student_planner/features/reports/repositories/report_repository.dart';

/// Application service coordinating report availability and generation.
class ReportService {
  const ReportService(this._repository);

  final ReportRepository _repository;

  Future<bool> hasData(ReportFilter filter) =>
      _repository.hasReportData(filter);
}

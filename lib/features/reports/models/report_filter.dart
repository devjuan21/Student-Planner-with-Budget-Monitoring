/// Domain model describing a reporting period filter.
class ReportFilter {
  const ReportFilter({this.startDate, this.endDate});

  final DateTime? startDate;
  final DateTime? endDate;
}

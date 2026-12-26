/// Domain model representing the high-level planner and budget summary.
class DashboardSummary {
  const DashboardSummary({
    required this.upcomingClassCount,
    required this.openTaskCount,
    required this.recordedTransactionCount,
  });

  const DashboardSummary.empty()
    : upcomingClassCount = 0,
      openTaskCount = 0,
      recordedTransactionCount = 0;

  final int upcomingClassCount;
  final int openTaskCount;
  final int recordedTransactionCount;

  bool get isEmpty =>
      upcomingClassCount == 0 &&
      openTaskCount == 0 &&
      recordedTransactionCount == 0;
}

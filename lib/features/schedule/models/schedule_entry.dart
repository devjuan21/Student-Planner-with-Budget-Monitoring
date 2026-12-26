/// Domain model for a recurring or one-time academic schedule entry.
class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.title,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    this.location,
  });

  final String id;
  final String title;
  final int dayOfWeek;
  final int startMinutes;
  final int endMinutes;
  final String? location;
}

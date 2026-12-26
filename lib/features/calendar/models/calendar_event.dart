/// Domain model for a date-bound calendar event.
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    this.endsAt,
  });

  final String id;
  final String title;
  final DateTime startsAt;
  final DateTime? endsAt;
}

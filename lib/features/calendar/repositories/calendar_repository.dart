import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/calendar/models/calendar_event.dart';

/// Repository contract for retrieving calendar events.
abstract interface class CalendarRepository
    implements BaseRepository<CalendarEvent> {}

class LocalCalendarRepository implements CalendarRepository {
  const LocalCalendarRepository();

  @override
  Future<List<CalendarEvent>> fetchAll() async => const <CalendarEvent>[];
}

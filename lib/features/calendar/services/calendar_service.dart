import 'package:student_planner/features/calendar/models/calendar_event.dart';
import 'package:student_planner/features/calendar/repositories/calendar_repository.dart';

/// Application service for calendar queries.
class CalendarService {
  const CalendarService(this._repository);

  final CalendarRepository _repository;

  Future<List<CalendarEvent>> getEvents() => _repository.fetchAll();
}

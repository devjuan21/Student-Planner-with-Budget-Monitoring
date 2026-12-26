import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';

/// Application service for schedule operations.
class ScheduleService {
  const ScheduleService(this._repository);

  final ScheduleRepository _repository;

  Future<List<ScheduleEntry>> getSchedule() => _repository.fetchAll();
}

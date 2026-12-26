import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';

/// Repository contract for managing schedule entries.
abstract interface class ScheduleRepository
    implements BaseRepository<ScheduleEntry> {}

class LocalScheduleRepository implements ScheduleRepository {
  const LocalScheduleRepository();

  @override
  Future<List<ScheduleEntry>> fetchAll() async => const <ScheduleEntry>[];
}

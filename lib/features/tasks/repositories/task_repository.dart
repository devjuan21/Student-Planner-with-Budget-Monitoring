import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';

/// Repository contract for managing tasks and assignments.
abstract interface class TaskRepository implements BaseRepository<TaskItem> {}

class LocalTaskRepository implements TaskRepository {
  const LocalTaskRepository();

  @override
  Future<List<TaskItem>> fetchAll() async => const <TaskItem>[];
}

import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';

/// Application service for task operations.
class TaskService {
  const TaskService(this._repository);

  final TaskRepository _repository;

  Future<List<TaskItem>> getTasks() => _repository.fetchAll();
}

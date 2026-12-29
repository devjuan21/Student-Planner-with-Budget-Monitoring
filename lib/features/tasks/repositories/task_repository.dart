import 'package:sqflite/sqflite.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';

/// Repository contract for managing tasks and assignments.
abstract interface class TaskRepository implements BaseRepository<TaskItem> {
  /// Fetches only open (non-completed) tasks required for the initial
  /// Dashboard upcoming & overdue summaries.
  Future<List<TaskItem>> fetchOpenForStartup();
  Future<void> upsert(TaskItem task);
  Future<void> deleteById(String id);

  /// Updates tasks associated with [oldSubject] (case/whitespace-insensitive)
  /// to [newSubject] when a Class schedule's subject is renamed.
  Future<void> renameSubject({
    required String oldSubject,
    required String newSubject,
  });
}

class SqliteTaskRepository implements TaskRepository {
  const SqliteTaskRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<TaskItem>> fetchAll() async {
    final rows = await _database.raw.query(
      'tasks',
      orderBy: 'due_date_iso IS NULL, due_date_iso ASC, created_at_iso DESC',
    );
    return rows.map(TaskItem.fromMap).toList(growable: false);
  }

  @override
  Future<List<TaskItem>> fetchOpenForStartup() async {
    final rows = await _database.raw.query(
      'tasks',
      where: "status != 'completed'",
      orderBy: 'due_date_iso IS NULL, due_date_iso ASC, created_at_iso DESC',
    );
    return rows.map(TaskItem.fromMap).toList(growable: false);
  }

  @override
  Future<void> upsert(TaskItem task) async {
    await _database.raw.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteById(String id) async {
    await _database.raw.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> renameSubject({
    required String oldSubject,
    required String newSubject,
  }) async {
    await _database.raw.rawUpdate(
      'UPDATE tasks SET subject = ? '
      'WHERE subject IS NOT NULL AND LOWER(TRIM(subject)) = LOWER(TRIM(?))',
      <Object?>[newSubject, oldSubject],
    );
  }
}

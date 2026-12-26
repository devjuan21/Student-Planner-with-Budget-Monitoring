import 'package:student_planner/features/tasks/models/task_item.dart';

/// Sort ordering options for the Tasks screen.
enum TaskSortOrder {
  dueDate('Due Date'),
  priority('Priority'),
  newest('Newest');

  const TaskSortOrder(this.label);
  final String label;
}

/// Pure domain logic for task analytics, filtering, and sorting.
abstract final class TaskLogic {
  static int priorityWeight(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.high => 3,
      TaskPriority.medium => 2,
      TaskPriority.low => 1,
    };
  }

  static List<TaskItem> filterAndSort(
    List<TaskItem> tasks, {
    TaskStatus? statusFilter,
    TaskPriority? priorityFilter,
    bool overdueOnly = false,
    String query = '',
    TaskSortOrder sortOrder = TaskSortOrder.dueDate,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final q = query.trim().toLowerCase();

    final filtered = tasks.where((task) {
      if (statusFilter != null && task.status != statusFilter) return false;
      if (priorityFilter != null && task.priority != priorityFilter) {
        return false;
      }
      if (overdueOnly && !task.isOverdueAt(current)) return false;
      if (q.isNotEmpty) {
        final inTitle = task.title.toLowerCase().contains(q);
        final inSubject = (task.subject ?? '').toLowerCase().contains(q);
        final inDesc = (task.description ?? '').toLowerCase().contains(q);
        if (!inTitle && !inSubject && !inDesc) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortOrder) {
        TaskSortOrder.dueDate => _compareDueDate(a, b),
        TaskSortOrder.priority => priorityWeight(
          b.priority,
        ).compareTo(priorityWeight(a.priority)),
        TaskSortOrder.newest => b.createdAt.compareTo(a.createdAt),
      };
    });

    return filtered;
  }

  static int _compareDueDate(TaskItem a, TaskItem b) {
    final da = a.dueDateTime;
    final db = b.dueDateTime;
    if (da == null && db == null) return b.createdAt.compareTo(a.createdAt);
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }

  static double completionPercentage(List<TaskItem> tasks) {
    if (tasks.isEmpty) return 0;
    final completed = tasks.where((t) => t.isCompleted).length;
    return (completed / tasks.length) * 100.0;
  }

  static List<TaskItem> overdueTasks(List<TaskItem> tasks, DateTime now) {
    return tasks.where((t) => t.isOverdueAt(now)).toList(growable: false);
  }
}

/// Domain model for an academic task or assignment.
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.isCompleted,
    this.dueDate,
    this.notes,
  });

  final String id;
  final String title;
  final bool isCompleted;
  final DateTime? dueDate;
  final String? notes;
}

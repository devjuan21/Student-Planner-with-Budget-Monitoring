import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/utils/app_formatters.dart';

/// Priority level for an academic task.
enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);
  final String label;
}

/// Workflow status for a task.
enum TaskStatus {
  pending('Pending'),
  inProgress('In Progress'),
  completed('Completed');

  const TaskStatus(this.label);
  final String label;
}

/// Domain model for an academic task or assignment.
@immutable
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.description,
    this.subject,
    this.dueDate,
    this.dueMinutes,
    this.reminderMinutesBefore,
    this.completedAt,
  });

  final String id;
  final String title;
  final String? description;
  final String? subject;
  final DateTime? dueDate;
  final int? dueMinutes;
  final TaskPriority priority;
  final TaskStatus status;
  final int? reminderMinutesBefore;
  final DateTime createdAt;
  final DateTime? completedAt;

  bool get isCompleted => status == TaskStatus.completed;

  /// Combined due [DateTime] when [dueDate] is set.
  DateTime? get dueDateTime {
    if (dueDate == null) return null;
    final mins = dueMinutes ?? (23 * 60 + 59);
    return DateTime(
      dueDate!.year,
      dueDate!.month,
      dueDate!.day,
      mins ~/ 60,
      mins % 60,
    );
  }

  /// True when the task is not completed and its due date/time has passed.
  bool isOverdueAt(DateTime now) {
    if (isCompleted) return false;
    final due = dueDateTime;
    if (due == null) return false;
    return due.isBefore(now);
  }

  TaskItem copyWith({
    String? id,
    String? title,
    String? description,
    bool clearDescription = false,
    String? subject,
    bool clearSubject = false,
    DateTime? dueDate,
    bool clearDueDate = false,
    int? dueMinutes,
    bool clearDueMinutes = false,
    TaskPriority? priority,
    TaskStatus? status,
    int? reminderMinutesBefore,
    bool clearReminder = false,
    DateTime? createdAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      subject: clearSubject ? null : (subject ?? this.subject),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      dueMinutes: clearDueMinutes ? null : (dueMinutes ?? this.dueMinutes),
      priority: priority ?? this.priority,
      status: status ?? this.status,
      reminderMinutesBefore: clearReminder
          ? null
          : (reminderMinutesBefore ?? this.reminderMinutesBefore),
      createdAt: createdAt ?? this.createdAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'description': description,
      'subject': subject,
      'due_date_iso': dueDate != null
          ? AppFormatters.dateToIso(dueDate!)
          : null,
      'due_minutes': dueMinutes,
      'priority': priority.name,
      'status': status.name,
      'reminder_minutes_before': reminderMinutesBefore,
      'created_at_iso': createdAt.toIso8601String(),
      'completed_at_iso': completedAt?.toIso8601String(),
    };
  }

  factory TaskItem.fromMap(Map<String, Object?> map) {
    return TaskItem(
      id: map['id']! as String,
      title: map['title']! as String,
      description: map['description'] as String?,
      subject: map['subject'] as String?,
      dueDate: (map['due_date_iso'] as String?) != null
          ? AppFormatters.parseIsoDate(map['due_date_iso']! as String)
          : null,
      dueMinutes: map['due_minutes'] as int?,
      priority: TaskPriority.values.firstWhere(
        (p) => p.name == (map['priority'] as String?),
        orElse: () => TaskPriority.medium,
      ),
      status: TaskStatus.values.firstWhere(
        (s) => s.name == (map['status'] as String?),
        orElse: () => TaskStatus.pending,
      ),
      reminderMinutesBefore: map['reminder_minutes_before'] as int?,
      createdAt: DateTime.parse(map['created_at_iso']! as String),
      completedAt: (map['completed_at_iso'] as String?) != null
          ? DateTime.parse(map['completed_at_iso']! as String)
          : null,
    );
  }
}

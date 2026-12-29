import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/utils/app_formatters.dart';

/// Category classification for schedule entries.
enum ScheduleCategory {
  classSession('Class'),
  exam('Exam'),
  study('Study'),
  schoolEvent('School Event'),
  personal('Personal');

  const ScheduleCategory(this.label);
  final String label;
}

/// Recurrence pattern for a schedule entry.
enum ScheduleRecurrence {
  none('One-time'),
  daily('Daily'),
  weekly('Weekly');

  const ScheduleRecurrence(this.label);
  final String label;
}

/// Domain model for a single or recurring schedule entry.
@immutable
class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.title,
    required this.date,
    required this.startMinutes,
    required this.endMinutes,
    required this.category,
    required this.recurrence,
    required this.createdAt,
    this.subject,
    this.description,
    this.instructor,
    this.location,
    this.recurrenceDays = const <int>[],
    this.recurrenceUntil,
    this.excludedDates = const <String>[],
    this.reminderMinutesBefore,
  });

  final String id;
  final String title;

  /// Dedicated academic subject name when [category] is
  /// [ScheduleCategory.classSession]; `null` for non-Class schedule types.
  final String? subject;

  final String? description;
  final String? instructor;
  final String? location;
  final DateTime date;
  final int startMinutes;
  final int endMinutes;
  final ScheduleCategory category;
  final ScheduleRecurrence recurrence;

  /// ISO weekday numbers (`1` = Monday .. `7` = Sunday) for weekly recurrence.
  final List<int> recurrenceDays;
  final DateTime? recurrenceUntil;

  /// YYYY-MM-DD dates excluded when a single occurrence is deleted or modified.
  final List<String> excludedDates;
  final int? reminderMinutesBefore;
  final DateTime createdAt;

  /// Returns true if this schedule occurs on [targetDate].
  bool occursOn(DateTime targetDate) {
    final day = AppFormatters.dateOnly(targetDate);
    final base = AppFormatters.dateOnly(date);
    if (day.isBefore(base)) return false;
    if (recurrenceUntil != null &&
        day.isAfter(AppFormatters.dateOnly(recurrenceUntil!))) {
      return false;
    }
    final iso = AppFormatters.dateToIso(day);
    if (excludedDates.contains(iso)) return false;

    return switch (recurrence) {
      ScheduleRecurrence.none => AppFormatters.isSameDay(day, base),
      ScheduleRecurrence.daily => true,
      ScheduleRecurrence.weekly =>
        recurrenceDays.isEmpty
            ? day.weekday == base.weekday
            : recurrenceDays.contains(day.weekday),
    };
  }

  /// Checks whether this schedule's time interval overlaps with [other] on the
  /// same calendar day.
  bool overlapsTimeWith(ScheduleEntry other) {
    return startMinutes < other.endMinutes && endMinutes > other.startMinutes;
  }

  ScheduleEntry copyWith({
    String? id,
    String? title,
    String? subject,
    bool clearSubject = false,
    String? description,
    bool clearDescription = false,
    String? instructor,
    bool clearInstructor = false,
    String? location,
    bool clearLocation = false,
    DateTime? date,
    int? startMinutes,
    int? endMinutes,
    ScheduleCategory? category,
    ScheduleRecurrence? recurrence,
    List<int>? recurrenceDays,
    DateTime? recurrenceUntil,
    bool clearRecurrenceUntil = false,
    List<String>? excludedDates,
    int? reminderMinutesBefore,
    bool clearReminder = false,
    DateTime? createdAt,
  }) {
    return ScheduleEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: clearSubject ? null : (subject ?? this.subject),
      description: clearDescription ? null : (description ?? this.description),
      instructor: clearInstructor ? null : (instructor ?? this.instructor),
      location: clearLocation ? null : (location ?? this.location),
      date: date ?? this.date,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      category: category ?? this.category,
      recurrence: recurrence ?? this.recurrence,
      recurrenceDays: recurrenceDays ?? this.recurrenceDays,
      recurrenceUntil: clearRecurrenceUntil
          ? null
          : (recurrenceUntil ?? this.recurrenceUntil),
      excludedDates: excludedDates ?? this.excludedDates,
      reminderMinutesBefore: clearReminder
          ? null
          : (reminderMinutesBefore ?? this.reminderMinutesBefore),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'subject': category == ScheduleCategory.classSession ? subject : null,
      'description': description,
      'instructor': instructor,
      'location': location,
      'date_iso': AppFormatters.dateToIso(date),
      'start_minutes': startMinutes,
      'end_minutes': endMinutes,
      'category': category.name,
      'recurrence': recurrence.name,
      'recurrence_days': recurrenceDays.join(','),
      'recurrence_until_iso': recurrenceUntil != null
          ? AppFormatters.dateToIso(recurrenceUntil!)
          : null,
      'excluded_dates_iso': excludedDates.join(','),
      'reminder_minutes_before': reminderMinutesBefore,
      'created_at_iso': createdAt.toIso8601String(),
    };
  }

  factory ScheduleEntry.fromMap(Map<String, Object?> map) {
    final daysRaw = (map['recurrence_days'] as String?) ?? '';
    final days = daysRaw.isEmpty
        ? const <int>[]
        : daysRaw
              .split(',')
              .where((s) => s.isNotEmpty)
              .map(int.parse)
              .toList(growable: false);

    final excludedRaw = (map['excluded_dates_iso'] as String?) ?? '';
    final excluded = excludedRaw.isEmpty
        ? const <String>[]
        : excludedRaw
              .split(',')
              .where((s) => s.isNotEmpty)
              .toList(growable: false);

    final category = ScheduleCategory.values.firstWhere(
      (c) => c.name == (map['category'] as String?),
      orElse: () => ScheduleCategory.classSession,
    );
    final rawSubject = (map['subject'] as String?)?.trim();

    return ScheduleEntry(
      id: map['id']! as String,
      title: map['title']! as String,
      subject:
          category == ScheduleCategory.classSession &&
              rawSubject != null &&
              rawSubject.isNotEmpty
          ? rawSubject
          : null,
      description: map['description'] as String?,
      instructor: map['instructor'] as String?,
      location: map['location'] as String?,
      date: AppFormatters.parseIsoDate(map['date_iso']! as String),
      startMinutes: map['start_minutes']! as int,
      endMinutes: map['end_minutes']! as int,
      category: category,
      recurrence: ScheduleRecurrence.values.firstWhere(
        (r) => r.name == (map['recurrence'] as String?),
        orElse: () => ScheduleRecurrence.none,
      ),
      recurrenceDays: days,
      recurrenceUntil: (map['recurrence_until_iso'] as String?) != null
          ? AppFormatters.parseIsoDate(map['recurrence_until_iso']! as String)
          : null,
      excludedDates: excluded,
      reminderMinutesBefore: map['reminder_minutes_before'] as int?,
      createdAt: DateTime.parse(map['created_at_iso']! as String),
    );
  }
}

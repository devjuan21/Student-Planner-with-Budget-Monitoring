import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';

/// Resolved concrete occurrence of a [ScheduleEntry] on a specific calendar date.
class ScheduleOccurrence {
  const ScheduleOccurrence({required this.entry, required this.occurrenceDate});

  final ScheduleEntry entry;
  final DateTime occurrenceDate;

  DateTime get startDateTime => DateTime(
    occurrenceDate.year,
    occurrenceDate.month,
    occurrenceDate.day,
    entry.startMinutes ~/ 60,
    entry.startMinutes % 60,
  );

  DateTime get endDateTime => DateTime(
    occurrenceDate.year,
    occurrenceDate.month,
    occurrenceDate.day,
    entry.endMinutes ~/ 60,
    entry.endMinutes % 60,
  );
}

/// Pure domain logic for schedule expansion, conflict detection, and Class
/// subject normalization/deduplication.
abstract final class ScheduleLogic {
  static final RegExp _multiSpaceRegex = RegExp(r'\s+');

  /// Trims leading/trailing whitespace and collapses internal runs of
  /// whitespace into single spaces. Returns `null` when empty.
  static String? normalizeSubject(String? raw) {
    if (raw == null) return null;
    final collapsed = raw.trim().replaceAll(_multiSpaceRegex, ' ');
    return collapsed.isEmpty ? null : collapsed;
  }

  /// Case- and whitespace-insensitive comparison key for subject deduplication.
  static String? canonicalSubjectKey(String? raw) {
    final normalized = normalizeSubject(raw);
    return normalized?.toLowerCase();
  }

  /// Extracts unique, sorted subject names exclusively from schedules whose
  /// category is [ScheduleCategory.classSession].
  ///
  /// Deduplicates subjects differing only in capitalization or whitespace.
  static List<String> extractUniqueClassSubjects(List<ScheduleEntry> entries) {
    final canonicalToDisplay = <String, String>{};
    for (final entry in entries) {
      if (entry.category != ScheduleCategory.classSession) continue;
      final normalized = normalizeSubject(entry.subject);
      if (normalized == null) continue;
      final key = normalized.toLowerCase();
      canonicalToDisplay.putIfAbsent(key, () => normalized);
    }

    final result = canonicalToDisplay.values.toList(growable: false);
    final sorted = List<String>.of(result)
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sorted;
  }

  /// Resolves a candidate subject against [existingClassSubjects] so creating
  /// another class for an existing subject reuses the canonical display name
  /// rather than creating case variants (unless intentionally renaming).
  static String? resolveCanonicalSubject(
    String? raw, {
    required Iterable<String> existingClassSubjects,
    bool preferExistingCasing = true,
  }) {
    final normalized = normalizeSubject(raw);
    if (normalized == null) return null;
    if (!preferExistingCasing) return normalized;

    final key = normalized.toLowerCase();
    for (final existing in existingClassSubjects) {
      final cleanExisting = normalizeSubject(existing);
      if (cleanExisting != null && cleanExisting.toLowerCase() == key) {
        return cleanExisting;
      }
    }
    return normalized;
  }

  /// Returns all occurrences falling on [date], sorted by start time.
  static List<ScheduleOccurrence> occurrencesForDate(
    List<ScheduleEntry> entries,
    DateTime date,
  ) {
    final day = AppFormatters.dateOnly(date);
    final matches =
        entries
            .where((e) => e.occursOn(day))
            .map((e) => ScheduleOccurrence(entry: e, occurrenceDate: day))
            .toList()
          ..sort(
            (a, b) => a.entry.startMinutes.compareTo(b.entry.startMinutes),
          );
    return matches;
  }

  /// Returns upcoming schedule occurrences within the next [daysAhead] days
  /// starting from [now].
  static List<ScheduleOccurrence> upcomingOccurrences(
    List<ScheduleEntry> entries,
    DateTime now, {
    int daysAhead = 7,
  }) {
    final today = AppFormatters.dateOnly(now);
    final result = <ScheduleOccurrence>[];
    for (var offset = 0; offset <= daysAhead; offset++) {
      final date = today.add(Duration(days: offset));
      for (final occ in occurrencesForDate(entries, date)) {
        if (occ.endDateTime.isAfter(now)) {
          result.add(occ);
        }
      }
    }
    result.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return result;
  }

  /// Detects existing schedule entries that overlap in time with [candidate].
  ///
  /// Checks the next 14 days from [candidate.date] (covering both single-day
  /// and recurring weekly/daily patterns) and excludes entries with the same
  /// `id` as [candidate].
  static List<ScheduleEntry> findConflicts(
    List<ScheduleEntry> existing,
    ScheduleEntry candidate,
  ) {
    final baseDate = AppFormatters.dateOnly(candidate.date);
    final checkHorizon = candidate.recurrence == ScheduleRecurrence.none
        ? 1
        : 14;
    final conflicts = <String, ScheduleEntry>{};

    for (var dayOffset = 0; dayOffset < checkHorizon; dayOffset++) {
      final date = baseDate.add(Duration(days: dayOffset));
      if (!candidate.occursOn(date)) continue;

      for (final other in existing) {
        if (other.id == candidate.id) continue;
        if (!other.occursOn(date)) continue;
        if (candidate.overlapsTimeWith(other)) {
          conflicts[other.id] = other;
        }
      }
    }

    return conflicts.values.toList(growable: false);
  }
}

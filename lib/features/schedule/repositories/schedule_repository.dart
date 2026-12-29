import 'package:sqflite/sqflite.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';

/// Repository contract for managing schedule entries.
abstract interface class ScheduleRepository
    implements BaseRepository<ScheduleEntry> {
  /// Fetches only schedules relevant to the initial Dashboard (recurring series
  /// that have not ended before [today] plus one-time entries on/after [today]).
  Future<List<ScheduleEntry>> fetchForStartup(DateTime today);
  Future<void> upsert(ScheduleEntry entry);
  Future<void> deleteById(String id);
  Future<void> excludeOccurrence(ScheduleEntry series, DateTime occurrenceDate);
}

class SqliteScheduleRepository implements ScheduleRepository {
  const SqliteScheduleRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<ScheduleEntry>> fetchAll() async {
    final rows = await _database.raw.query(
      'schedules',
      orderBy: 'date_iso ASC, start_minutes ASC',
    );
    return rows.map(ScheduleEntry.fromMap).toList(growable: false);
  }

  @override
  Future<List<ScheduleEntry>> fetchForStartup(DateTime today) async {
    final todayIso = AppFormatters.dateToIso(today);
    final rows = await _database.raw.query(
      'schedules',
      where:
          "category = 'classSession' "
          "OR (recurrence != 'none' AND (recurrence_until_iso IS NULL OR recurrence_until_iso >= ?)) "
          'OR date_iso >= ?',
      whereArgs: <Object?>[todayIso, todayIso],
      orderBy: 'date_iso ASC, start_minutes ASC',
    );
    return rows.map(ScheduleEntry.fromMap).toList(growable: false);
  }

  @override
  Future<void> upsert(ScheduleEntry entry) async {
    await _database.raw.insert(
      'schedules',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteById(String id) async {
    await _database.raw.delete('schedules', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> excludeOccurrence(
    ScheduleEntry series,
    DateTime occurrenceDate,
  ) async {
    final iso = AppFormatters.dateToIso(occurrenceDate);
    if (series.excludedDates.contains(iso)) return;
    final updated = series.copyWith(
      excludedDates: <String>[...series.excludedDates, iso],
    );
    await upsert(updated);
  }
}

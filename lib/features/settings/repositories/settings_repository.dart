import 'package:sqflite/sqflite.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';

/// Repository contract for reading and persisting application settings.
abstract interface class SettingsRepository {
  Future<AppSettings> loadSettings();
  Future<void> saveSettings(AppSettings settings);
}

class SqliteSettingsRepository implements SettingsRepository {
  const SqliteSettingsRepository(this._database);

  final AppDatabase _database;

  @override
  Future<AppSettings> loadSettings() async {
    final rows = await _database.raw.query(
      'app_settings',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) return const AppSettings();
    return AppSettings.fromMap(rows.first);
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await _database.raw.insert(
      'app_settings',
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

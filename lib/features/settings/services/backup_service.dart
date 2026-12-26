import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:student_planner/data/database/app_database.dart';

/// Metadata for a saved local backup file.
class BackupFileInfo {
  const BackupFileInfo({
    required this.path,
    required this.name,
    required this.modifiedAt,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final DateTime modifiedAt;
  final int sizeBytes;
}

/// Manages JSON export/import and SQLite database file backups in the app's
/// documents directory.
class BackupService {
  const BackupService(this._database);

  final AppDatabase _database;

  Future<Directory> _backupDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'backups'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Exports all application data to a timestamped JSON file.
  Future<File> exportJsonBackup() async {
    final dir = await _backupDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(dir.path, 'student_planner_$stamp.json'));
    final jsonContent = await _database.exportToJson();
    return file.writeAsString(jsonContent);
  }

  /// Creates a raw copy of the SQLite database file in the backup directory.
  Future<File> backupDatabaseFile() async {
    final dir = await _backupDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final srcPath = p.join(
      await getDatabasesPath(),
      AppDatabase.databaseFileName,
    );
    final srcFile = File(srcPath);
    if (!srcFile.existsSync()) {
      throw const FileSystemException('Database file not found.');
    }
    final destPath = p.join(dir.path, 'student_planner_$stamp.db');
    return srcFile.copy(destPath);
  }

  /// Lists available JSON backup files sorted newest-first.
  Future<List<BackupFileInfo>> listJsonBackups() async {
    final dir = await _backupDirectory();
    final entries = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.json'))
        .toList();
    final infos = <BackupFileInfo>[];
    for (final file in entries) {
      final stat = await file.stat();
      infos.add(
        BackupFileInfo(
          path: file.path,
          name: p.basename(file.path),
          modifiedAt: stat.modified,
          sizeBytes: stat.size,
        ),
      );
    }
    infos.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return infos;
  }

  /// Restores application data from a JSON backup file at [filePath].
  Future<void> restoreFromJsonFile(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw FileSystemException('Backup file not found.', filePath);
    }
    final content = await file.readAsString();
    await _database.importFromJson(content);
  }
}

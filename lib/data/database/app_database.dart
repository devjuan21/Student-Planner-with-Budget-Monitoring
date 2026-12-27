import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database manager for Student Planner & Budget Tracker.
///
/// The initial database is completely empty (no demo schedules, sample
/// transactions, or fabricated records).
class AppDatabase {
  AppDatabase._(this._db);

  static const String databaseFileName = 'student_planner.db';
  static const int currentVersion = 2;

  final Database _db;
  Database get raw => _db;

  /// Opens (or creates) the production SQLite database.
  static Future<AppDatabase> open({String? customPath}) async {
    final dbPath =
        customPath ?? p.join(await getDatabasesPath(), databaseFileName);
    final db = await openDatabase(
      dbPath,
      version: currentVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return AppDatabase._(db);
  }

  /// Wraps an already-opened [Database] (e.g., in-memory FFI database in tests).
  static Future<AppDatabase> openWithFactory(
    DatabaseFactory factory, {
    String path = inMemoryDatabasePath,
  }) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: currentVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE schedules (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        instructor TEXT,
        location TEXT,
        date_iso TEXT NOT NULL,
        start_minutes INTEGER NOT NULL,
        end_minutes INTEGER NOT NULL,
        category TEXT NOT NULL,
        recurrence TEXT NOT NULL,
        recurrence_days TEXT,
        recurrence_until_iso TEXT,
        excluded_dates_iso TEXT,
        reminder_minutes_before INTEGER,
        created_at_iso TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_schedules_date ON schedules(date_iso)');

    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        subject TEXT,
        due_date_iso TEXT,
        due_minutes INTEGER,
        priority TEXT NOT NULL,
        status TEXT NOT NULL,
        reminder_minutes_before INTEGER,
        created_at_iso TEXT NOT NULL,
        completed_at_iso TEXT
      )
    ''');
    await db.execute('CREATE INDEX idx_tasks_status ON tasks(status)');
    await db.execute('CREATE INDEX idx_tasks_due ON tasks(due_date_iso)');

    await db.execute('''
      CREATE TABLE monthly_budgets (
        year_month TEXT PRIMARY KEY,
        allowance_cents INTEGER NOT NULL DEFAULT 0,
        allowance_frequency TEXT NOT NULL DEFAULT 'monthly',
        allowance_start_date_iso TEXT,
        allowance_notes TEXT,
        spending_limit_cents INTEGER,
        savings_goal_cents INTEGER,
        updated_at_iso TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE budget_categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        is_custom INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE budget_transactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount_cents INTEGER NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        source TEXT,
        notes TEXT,
        occurred_at_iso TEXT NOT NULL,
        created_at_iso TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transactions_date ON budget_transactions(occurred_at_iso)',
    );

    await db.execute('''
      CREATE TABLE app_settings (
        id INTEGER PRIMARY KEY,
        theme_mode TEXT NOT NULL DEFAULT 'system',
        currency_code TEXT NOT NULL DEFAULT 'USD',
        currency_symbol TEXT NOT NULL DEFAULT '\$',
        week_start_day INTEGER NOT NULL DEFAULT 1,
        date_format TEXT NOT NULL DEFAULT 'MMM d, yyyy',
        use_24_hour_time INTEGER NOT NULL DEFAULT 0,
        notifications_enabled INTEGER NOT NULL DEFAULT 1,
        class_reminders_enabled INTEGER NOT NULL DEFAULT 1,
        task_reminders_enabled INTEGER NOT NULL DEFAULT 1,
        exam_reminders_enabled INTEGER NOT NULL DEFAULT 1,
        default_reminder_minutes INTEGER NOT NULL DEFAULT 15
      )
    ''');
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE monthly_budgets ADD COLUMN allowance_frequency TEXT NOT NULL DEFAULT 'monthly'",
      );
      await db.execute(
        'ALTER TABLE monthly_budgets ADD COLUMN allowance_start_date_iso TEXT',
      );
      await db.execute(
        'ALTER TABLE monthly_budgets ADD COLUMN allowance_notes TEXT',
      );
    }
  }

  /// Exports all user data and settings to a versioned JSON backup string.
  Future<String> exportToJson() async {
    final payload = <String, Object?>{
      'schemaVersion': currentVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'schedules': await _db.query('schedules'),
      'tasks': await _db.query('tasks'),
      'monthly_budgets': await _db.query('monthly_budgets'),
      'budget_categories': await _db.query('budget_categories'),
      'budget_transactions': await _db.query('budget_transactions'),
      'app_settings': await _db.query('app_settings'),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Restores all tables from a previously exported JSON backup string inside
  /// a single atomic SQLite transaction.
  Future<void> importFromJson(String jsonString) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid backup format: expected JSON object.',
      );
    }
    const tables = <String>[
      'schedules',
      'tasks',
      'monthly_budgets',
      'budget_categories',
      'budget_transactions',
      'app_settings',
    ];
    for (final table in tables) {
      if (decoded[table] != null && decoded[table] is! List) {
        throw FormatException('Invalid backup table format for "$table".');
      }
    }

    await _db.transaction((txn) async {
      for (final table in tables) {
        await txn.delete(table);
        final rows = decoded[table] as List<dynamic>?;
        if (rows == null) continue;
        for (final row in rows) {
          if (row is Map<String, dynamic>) {
            await txn.insert(
              table,
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }
    });
  }

  /// Clears all user records while preserving settings.
  Future<void> clearAllUserData() async {
    await _db.transaction((txn) async {
      await txn.delete('schedules');
      await txn.delete('tasks');
      await txn.delete('monthly_budgets');
      await txn.delete('budget_categories');
      await txn.delete('budget_transactions');
    });
  }

  Future<void> close() => _db.close();
}

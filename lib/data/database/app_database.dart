import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Local SQLite database manager for Student Planner & Budget Tracker.
///
/// - Preserves a single reusable connection for the default production DB so
///   SQLite is never opened or migrated more than once per app session.
/// - Enables WAL mode on file-backed storage for non-blocking concurrent reads.
/// - Runs schema migrations strictly when SQLite's `user_version` is behind
///   [currentVersion].
/// - The initial database is completely empty (no demo schedules, sample
///   transactions, or fabricated records).
class AppDatabase {
  AppDatabase._(this._db, {this.isDefaultInstance = false});

  static const String databaseFileName = 'student_planner.db';
  static const int currentVersion = 4;

  static AppDatabase? _defaultInstance;
  static Future<AppDatabase>? _defaultOpeningFuture;

  final Database _db;
  final bool isDefaultInstance;

  Database get raw => _db;
  bool get isOpen => _db.isOpen;

  /// Opens (or reuses) the production SQLite database.
  ///
  /// When [customPath] is omitted, reuses the singleton connection or shares
  /// the in-flight open Future so duplicate connections cannot occur, and passes
  /// [databaseFileName] directly to `openDatabase` to avoid an extra
  /// `getDatabasesPath()` platform-channel round-trip.
  static Future<AppDatabase> open({String? customPath}) {
    if (customPath != null) {
      return _openInternal(path: customPath, isDefault: false);
    }

    final existing = _defaultInstance;
    if (existing != null && existing._db.isOpen) {
      return Future<AppDatabase>.value(existing);
    }

    final inFlight = _defaultOpeningFuture;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _openInternal(path: databaseFileName, isDefault: true);
    _defaultOpeningFuture = future;
    return future.whenComplete(() {
      if (identical(_defaultOpeningFuture, future)) {
        _defaultOpeningFuture = null;
      }
    });
  }

  static Future<AppDatabase> _openInternal({
    required String path,
    required bool isDefault,
  }) async {
    final isInMemory = path == inMemoryDatabasePath;
    final db = await openDatabase(
      path,
      version: currentVersion,
      onConfigure: (db) => _configureDatabase(db, enableWal: !isInMemory),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    final wrapped = AppDatabase._(db, isDefaultInstance: isDefault);
    if (isDefault) {
      _defaultInstance = wrapped;
    }
    return wrapped;
  }

  /// Wraps a database opened through [factory] (e.g., `sqflite_common_ffi` in
  /// unit and migration tests).
  static Future<AppDatabase> openWithFactory(
    DatabaseFactory factory, {
    String path = inMemoryDatabasePath,
  }) async {
    final isInMemory = path == inMemoryDatabasePath;
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: currentVersion,
        onConfigure: (db) => _configureDatabase(db, enableWal: !isInMemory),
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _configureDatabase(
    Database db, {
    required bool enableWal,
  }) async {
    await db.execute('PRAGMA foreign_keys = ON');
    if (enableWal) {
      try {
        await db.rawQuery('PRAGMA journal_mode = WAL');
      } catch (_) {
        // Fallback gracefully if the underlying VFS does not support WAL.
      }
    }
  }

  /// Executes all 5 essential initial-viewport startup queries in a single
  /// native SQLite [Batch] IPC round-trip so startup never pays 5 separate
  /// platform-channel hops while the splash animation is running.
  Future<List<List<Map<String, Object?>>>> queryEssentialStartupBatch({
    required String todayIso,
    required String windowStartIso,
    required String windowEndIso,
    required List<String> relevantMonths,
  }) async {
    final uniqueMonths = relevantMonths.toSet().toList(growable: false);
    final monthPlaceholders = List<String>.filled(
      uniqueMonths.length,
      '?',
    ).join(', ');

    final batch = _db.batch();
    // 0: app_settings (PRIMARY KEY lookup)
    batch.query('app_settings', where: 'id = ?', whereArgs: [1], limit: 1);
    // 1: active, today, & all Class schedules (for immediate subject dropdown)
    batch.query(
      'schedules',
      where:
          "category = 'classSession' "
          "OR (recurrence != 'none' AND (recurrence_until_iso IS NULL OR recurrence_until_iso >= ?)) "
          'OR date_iso >= ?',
      whereArgs: <Object?>[todayIso, todayIso],
      orderBy: 'date_iso ASC, start_minutes ASC',
    );
    // 2: open tasks (idx_tasks_status_due)
    batch.query(
      'tasks',
      where: "status != 'completed'",
      orderBy: 'due_date_iso IS NULL, due_date_iso ASC, created_at_iso DESC',
    );
    // 3: active period monthly budget configs (PRIMARY KEY IN)
    batch.query(
      'monthly_budgets',
      where: 'year_month IN ($monthPlaceholders)',
      whereArgs: uniqueMonths,
      orderBy: 'year_month DESC',
    );
    // 4: active window budget transactions (idx_transactions_occurred_created)
    batch.query(
      'budget_transactions',
      where: 'occurred_at_iso >= ? AND occurred_at_iso <= ?',
      whereArgs: <Object?>[windowStartIso, windowEndIso],
      orderBy: 'occurred_at_iso DESC, created_at_iso DESC',
    );

    final rawResults = await batch.commit(noResult: false);
    return rawResults
        .map((entry) => (entry as List<Object?>).cast<Map<String, Object?>>())
        .toList(growable: false);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE schedules (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        subject TEXT,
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

    await _createPerformanceIndexes(db);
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
    if (oldVersion < 3) {
      await _createPerformanceIndexes(db);
    }
    if (oldVersion < 4) {
      await _migrateSchedulesSubjectColumn(db);
      await _createPerformanceIndexes(db);
    }
  }

  static Future<void> _migrateSchedulesSubjectColumn(Database db) async {
    final tables = (await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'schedules'",
    ));
    if (tables.isEmpty) return;

    final columns = (await db.rawQuery('PRAGMA table_info(schedules)'))
        .map((r) => r['name'] as String?)
        .whereType<String>()
        .toSet();

    if (!columns.contains('subject')) {
      await db.execute('ALTER TABLE schedules ADD COLUMN subject TEXT');
      // Backfill existing Class schedules created prior to v4 so their titles
      // remain available as selectable Class subjects without data loss.
      await db.execute(
        'UPDATE schedules SET subject = TRIM(title) '
        "WHERE category = 'classSession' AND (subject IS NULL OR TRIM(subject) = '')",
      );
    }
  }

  /// Creates composite indexes matching startup and dashboard query patterns.
  ///
  /// Checks table existence before creating each index so partial legacy test
  /// schemas (e.g. migration unit tests creating only budget tables) upgrade
  /// cleanly without errors.
  static Future<void> _createPerformanceIndexes(Database db) async {
    final existingTables = (await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    )).map((row) => row['name'] as String?).whereType<String>().toSet();

    if (existingTables.contains('schedules')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_schedules_recurrence_date '
        'ON schedules(recurrence, date_iso, start_minutes)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_schedules_category_subject '
        'ON schedules(category, subject)',
      );
    }
    if (existingTables.contains('tasks')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_tasks_status_due '
        'ON tasks(status, due_date_iso)',
      );
    }
    if (existingTables.contains('budget_transactions')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_occurred_created '
        'ON budget_transactions(occurred_at_iso DESC, created_at_iso DESC)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_type_date '
        'ON budget_transactions(type, occurred_at_iso)',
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

  Future<void> close() async {
    if (identical(_defaultInstance, this)) {
      _defaultInstance = null;
    }
    await _db.close();
  }
}

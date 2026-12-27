import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';

void main() {
  sqfliteFfiInit();

  test(
    'initial database is empty and supports CRUD + persistence across reopen',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('sp_db_test_');
      final dbPath = p.join(tempDir.path, 'test_planner.db');

      try {
        final db1 = await AppDatabase.openWithFactory(
          databaseFactoryFfi,
          path: dbPath,
        );
        final scheduleRepo1 = SqliteScheduleRepository(db1);
        final taskRepo1 = SqliteTaskRepository(db1);
        final budgetRepo1 = SqliteBudgetRepository(db1);
        final settingsRepo1 = SqliteSettingsRepository(db1);

        // Initial database must be completely empty
        expect(await scheduleRepo1.fetchAll(), isEmpty);
        expect(await taskRepo1.fetchAll(), isEmpty);
        expect(await budgetRepo1.fetchAll(), isEmpty);
        expect(await budgetRepo1.fetchAllMonthlyConfigs(), isEmpty);

        // Insert real records across every table
        await scheduleRepo1.upsert(
          ScheduleEntry(
            id: 'sch-1',
            title: 'Algorithms',
            date: DateTime(2026, 12, 28),
            startMinutes: 540,
            endMinutes: 630,
            category: ScheduleCategory.classSession,
            recurrence: ScheduleRecurrence.weekly,
            recurrenceDays: const [DateTime.monday],
            createdAt: DateTime(2026, 12, 26),
          ),
        );
        await taskRepo1.upsert(
          TaskItem(
            id: 'tsk-1',
            title: 'Problem Set 1',
            priority: TaskPriority.high,
            status: TaskStatus.pending,
            dueDate: DateTime(2026, 12, 29),
            createdAt: DateTime(2026, 12, 26),
          ),
        );
        await budgetRepo1.upsertMonthlyConfig(
          MonthlyBudgetConfig(
            yearMonth: '2026-12',
            allowanceCents: 150000,
            spendingLimitCents: 100000,
            updatedAt: DateTime(2026, 12, 26),
          ),
        );
        await budgetRepo1.upsertTransaction(
          BudgetTransaction(
            id: 'tx-1',
            title: 'Notebook',
            amountCents: 850,
            type: BudgetTransactionType.expense,
            category: 'School Supplies',
            occurredAt: DateTime(2026, 12, 26),
            createdAt: DateTime(2026, 12, 26),
          ),
        );
        await settingsRepo1.saveSettings(
          const AppSettings(
            themeMode: ThemeMode.dark,
            currencyCode: 'PHP',
            currencySymbol: '₱',
            use24HourTime: true,
          ),
        );

        final exportedJson = await db1.exportToJson();
        await db1.close();

        // Reopen database and verify all records survived restart
        final db2 = await AppDatabase.openWithFactory(
          databaseFactoryFfi,
          path: dbPath,
        );
        expect((await SqliteScheduleRepository(db2).fetchAll()).length, 1);
        expect((await SqliteTaskRepository(db2).fetchAll()).length, 1);
        expect((await SqliteBudgetRepository(db2).fetchAll()).length, 1);
        final loadedSettings = await SqliteSettingsRepository(db2)
            .loadSettings();
        expect(loadedSettings.themeMode, ThemeMode.dark);
        expect(loadedSettings.currencyCode, 'PHP');
        expect(loadedSettings.use24HourTime, isTrue);

        // Clear user data and verify JSON restore brings it all back
        await db2.clearAllUserData();
        expect(await SqliteTaskRepository(db2).fetchAll(), isEmpty);
        expect(await SqliteBudgetRepository(db2).fetchAll(), isEmpty);

        await db2.importFromJson(exportedJson);
        expect((await SqliteScheduleRepository(db2).fetchAll()).length, 1);
        expect((await SqliteTaskRepository(db2).fetchAll()).length, 1);
        expect((await SqliteBudgetRepository(db2).fetchAll()).length, 1);

        await db2.close();
      } finally {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      }
    },
  );

  test(
    'migrates v1 monthly_budgets to v2 preserving records and persists weekly allowance edits',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('sp_mig_test_');
      final dbPath = p.join(tempDir.path, 'mig_planner.db');

      try {
        // Create a legacy v1 database with an existing monthly allowance row
        final legacyDb = await databaseFactoryFfi.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: (db, version) async {
              await db.execute('''
                CREATE TABLE monthly_budgets (
                  year_month TEXT PRIMARY KEY,
                  allowance_cents INTEGER NOT NULL DEFAULT 0,
                  spending_limit_cents INTEGER,
                  savings_goal_cents INTEGER,
                  updated_at_iso TEXT NOT NULL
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
              await db.insert('monthly_budgets', {
                'year_month': '2026-12',
                'allowance_cents': 120000,
                'spending_limit_cents': 90000,
                'savings_goal_cents': null,
                'updated_at_iso': DateTime(2026, 12, 1).toIso8601String(),
              });
              await db.insert('budget_transactions', {
                'id': 'hist-1',
                'title': 'Textbooks',
                'amount_cents': 4500,
                'type': 'expense',
                'category': 'Books & Printing',
                'source': null,
                'notes': null,
                'occurred_at_iso': '2026-12-10',
                'created_at_iso': DateTime(2026, 12, 10).toIso8601String(),
              });
            },
          ),
        );
        await legacyDb.close();

        // Open with AppDatabase (v2) to trigger migration
        final upgraded = await AppDatabase.openWithFactory(
          databaseFactoryFfi,
          path: dbPath,
        );
        final repo = SqliteBudgetRepository(upgraded);
        final configs = await repo.fetchAllMonthlyConfigs();
        expect(configs.length, 1);
        expect(configs.first.allowanceCents, 120000);
        expect(configs.first.allowanceFrequency, AllowanceFrequency.monthly);
        expect((await repo.fetchAll()).length, 1);

        // Edit allowance frequency to weekly without creating duplicates
        await repo.upsertMonthlyConfig(
          configs.first.copyWith(
            allowanceCents: 30000,
            allowanceFrequency: AllowanceFrequency.weekly,
            allowanceStartDate: DateTime(2026, 12, 21),
            allowanceNotes: 'Switched to weekly allowance',
            updatedAt: DateTime(2026, 12, 27),
          ),
        );
        await upgraded.close();

        // Reopen and verify persistence + no duplicates + intact history
        final reopened = await AppDatabase.openWithFactory(
          databaseFactoryFfi,
          path: dbPath,
        );
        final repo2 = SqliteBudgetRepository(reopened);
        final after = await repo2.fetchAllMonthlyConfigs();
        expect(after.length, 1);
        expect(after.first.allowanceCents, 30000);
        expect(after.first.allowanceFrequency, AllowanceFrequency.weekly);
        expect(after.first.allowanceStartDate, DateTime(2026, 12, 21));
        expect(after.first.allowanceNotes, 'Switched to weekly allowance');
        expect((await repo2.fetchAll()).length, 1);
        await reopened.close();
      } finally {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      }
    },
  );

  test('migrates v1 monthly_budgets to v2 preserving records and persists weekly allowance edits', () async {
    final tempDir = await Directory.systemTemp.createTemp('sp_mig_test_');
    final dbPath = p.join(tempDir.path, 'mig_planner.db');

    try {
      // Create a legacy v1 database with an existing monthly allowance row
      final legacyDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
                CREATE TABLE monthly_budgets (
                  year_month TEXT PRIMARY KEY,
                  allowance_cents INTEGER NOT NULL DEFAULT 0,
                  spending_limit_cents INTEGER,
                  savings_goal_cents INTEGER,
                  updated_at_iso TEXT NOT NULL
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
            await db.insert('monthly_budgets', {
              'year_month': '2026-12',
              'allowance_cents': 120000,
              'spending_limit_cents': 90000,
              'savings_goal_cents': null,
              'updated_at_iso': DateTime(2026, 12, 1).toIso8601String(),
            });
            await db.insert('budget_transactions', {
              'id': 'hist-1',
              'title': 'Textbooks',
              'amount_cents': 4500,
              'type': 'expense',
              'category': 'Books & Printing',
              'source': null,
              'notes': null,
              'occurred_at_iso': '2026-12-10',
              'created_at_iso': DateTime(2026, 12, 10).toIso8601String(),
            });
          },
        ),
      );
      await legacyDb.close();

      // Open with AppDatabase (v2) to trigger migration
      final upgraded = await AppDatabase.openWithFactory(
        databaseFactoryFfi,
        path: dbPath,
      );
      final repo = SqliteBudgetRepository(upgraded);
      final configs = await repo.fetchAllMonthlyConfigs();
      expect(configs.length, 1);
      expect(configs.first.allowanceCents, 120000);
      expect(configs.first.allowanceFrequency, AllowanceFrequency.monthly);
      expect((await repo.fetchAll()).length, 1);

      // Edit allowance frequency to weekly without creating duplicates
      await repo.upsertMonthlyConfig(
        configs.first.copyWith(
          allowanceCents: 30000,
          allowanceFrequency: AllowanceFrequency.weekly,
          allowanceStartDate: DateTime(2026, 12, 21),
          allowanceNotes: 'Switched to weekly allowance',
          updatedAt: DateTime(2026, 12, 27),
        ),
      );
      await upgraded.close();

      // Reopen and verify persistence + no duplicates + intact history
      final reopened = await AppDatabase.openWithFactory(
        databaseFactoryFfi,
        path: dbPath,
      );
      final repo2 = SqliteBudgetRepository(reopened);
      final after = await repo2.fetchAllMonthlyConfigs();
      expect(after.length, 1);
      expect(after.first.allowanceCents, 30000);
      expect(after.first.allowanceFrequency, AllowanceFrequency.weekly);
      expect(after.first.allowanceStartDate, DateTime(2026, 12, 21));
      expect(after.first.allowanceNotes, 'Switched to weekly allowance');
      expect((await repo2.fetchAll()).length, 1);
      await reopened.close();
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}

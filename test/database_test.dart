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
}

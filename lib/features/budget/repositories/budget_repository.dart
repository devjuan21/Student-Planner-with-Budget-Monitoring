import 'package:sqflite/sqflite.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';

/// Repository contract for managing budget transactions, monthly budgets,
/// and custom categories.
abstract interface class BudgetRepository
    implements BaseRepository<BudgetTransaction> {
  Future<void> upsertTransaction(BudgetTransaction tx);
  Future<void> deleteTransaction(String id);
  Future<List<MonthlyBudgetConfig>> fetchAllMonthlyConfigs();
  Future<void> upsertMonthlyConfig(MonthlyBudgetConfig config);
  Future<List<BudgetCategory>> fetchCustomCategories();
  Future<void> upsertCustomCategory(BudgetCategory category);
  Future<void> deleteCustomCategory(String id);
}

class SqliteBudgetRepository implements BudgetRepository {
  const SqliteBudgetRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<BudgetTransaction>> fetchAll() async {
    final rows = await _database.raw.query(
      'budget_transactions',
      orderBy: 'occurred_at_iso DESC, created_at_iso DESC',
    );
    return rows.map(BudgetTransaction.fromMap).toList(growable: false);
  }

  @override
  Future<void> upsertTransaction(BudgetTransaction tx) async {
    await _database.raw.insert(
      'budget_transactions',
      tx.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _database.raw.delete(
      'budget_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<MonthlyBudgetConfig>> fetchAllMonthlyConfigs() async {
    final rows = await _database.raw.query(
      'monthly_budgets',
      orderBy: 'year_month DESC',
    );
    return rows.map(MonthlyBudgetConfig.fromMap).toList(growable: false);
  }

  @override
  Future<void> upsertMonthlyConfig(MonthlyBudgetConfig config) async {
    await _database.raw.insert(
      'monthly_budgets',
      config.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<BudgetCategory>> fetchCustomCategories() async {
    final rows = await _database.raw.query(
      'budget_categories',
      orderBy: 'name ASC',
    );
    return rows.map(BudgetCategory.fromMap).toList(growable: false);
  }

  @override
  Future<void> upsertCustomCategory(BudgetCategory category) async {
    await _database.raw.insert(
      'budget_categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCustomCategory(String id) async {
    await _database.raw.delete(
      'budget_categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

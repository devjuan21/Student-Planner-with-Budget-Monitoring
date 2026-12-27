import 'package:sqflite/sqflite.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';

/// Repository contract for managing budget transactions, monthly budgets,
/// and custom categories.
abstract interface class BudgetRepository
    implements BaseRepository<BudgetTransaction> {
  /// Fetches only transactions within the inclusive `[start, end]` date window
  /// using the `occurred_at_iso` index so startup does not scan historical rows.
  Future<List<BudgetTransaction>> fetchTransactionsInRange({
    required DateTime start,
    required DateTime end,
  });

  /// Fetches the most recent [limit] transactions for lazy secondary views
  /// (such as the Dashboard Activity compartment).
  Future<List<BudgetTransaction>> fetchRecentTransactions({int limit = 3});

  /// Fetches a paginated slice of transactions ordered newest-first.
  Future<List<BudgetTransaction>> fetchTransactionsPage({
    required int limit,
    required int offset,
  });

  /// Fetches only the monthly budget configurations matching [yearMonths].
  Future<List<MonthlyBudgetConfig>> fetchMonthlyConfigsForKeys(
    List<String> yearMonths,
  );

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
  Future<List<BudgetTransaction>> fetchTransactionsInRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final startIso = AppFormatters.dateToIso(start);
    final endIso = AppFormatters.dateToIso(end);
    final rows = await _database.raw.query(
      'budget_transactions',
      where: 'occurred_at_iso >= ? AND occurred_at_iso <= ?',
      whereArgs: <Object?>[startIso, endIso],
      orderBy: 'occurred_at_iso DESC, created_at_iso DESC',
    );
    return rows.map(BudgetTransaction.fromMap).toList(growable: false);
  }

  @override
  Future<List<BudgetTransaction>> fetchRecentTransactions({
    int limit = 3,
  }) async {
    final rows = await _database.raw.query(
      'budget_transactions',
      orderBy: 'occurred_at_iso DESC, created_at_iso DESC',
      limit: limit,
    );
    return rows.map(BudgetTransaction.fromMap).toList(growable: false);
  }

  @override
  Future<List<BudgetTransaction>> fetchTransactionsPage({
    required int limit,
    required int offset,
  }) async {
    final rows = await _database.raw.query(
      'budget_transactions',
      orderBy: 'occurred_at_iso DESC, created_at_iso DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(BudgetTransaction.fromMap).toList(growable: false);
  }

  @override
  Future<List<MonthlyBudgetConfig>> fetchMonthlyConfigsForKeys(
    List<String> yearMonths,
  ) async {
    if (yearMonths.isEmpty) return const <MonthlyBudgetConfig>[];
    final uniqueKeys = yearMonths.toSet().toList(growable: false);
    final placeholders = List<String>.filled(uniqueKeys.length, '?').join(', ');
    final rows = await _database.raw.query(
      'monthly_budgets',
      where: 'year_month IN ($placeholders)',
      whereArgs: uniqueKeys,
      orderBy: 'year_month DESC',
    );
    return rows.map(MonthlyBudgetConfig.fromMap).toList(growable: false);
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

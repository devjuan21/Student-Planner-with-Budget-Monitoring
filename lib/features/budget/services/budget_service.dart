import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';

/// Application service for budget calculations and retrieval.
class BudgetService {
  const BudgetService(this._repository);

  final BudgetRepository _repository;

  Future<List<BudgetTransaction>> getTransactions() => _repository.fetchAll();
}

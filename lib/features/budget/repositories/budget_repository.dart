import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';

/// Repository contract for managing budget transactions.
abstract interface class BudgetRepository
    implements BaseRepository<BudgetTransaction> {}

class LocalBudgetRepository implements BudgetRepository {
  const LocalBudgetRepository();

  @override
  Future<List<BudgetTransaction>> fetchAll() async =>
      const <BudgetTransaction>[];
}

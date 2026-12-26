/// Classification of a budget transaction.
enum BudgetTransactionType { income, expense }

/// Domain model for a student budget transaction.
class BudgetTransaction {
  const BudgetTransaction({
    required this.id,
    required this.title,
    required this.amountMinorUnits,
    required this.type,
    required this.occurredAt,
    this.category,
  });

  final String id;
  final String title;
  final int amountMinorUnits;
  final BudgetTransactionType type;
  final DateTime occurredAt;
  final String? category;
}

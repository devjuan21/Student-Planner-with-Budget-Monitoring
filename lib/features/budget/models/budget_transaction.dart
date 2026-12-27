import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/utils/app_formatters.dart';

/// Classification of a budget transaction.
enum BudgetTransactionType {
  income('Income'),
  expense('Expense');

  const BudgetTransactionType(this.label);
  final String label;
}

/// Cadence of a student's configured allowance.
enum AllowanceFrequency {
  monthly('Monthly'),
  weekly('Weekly');

  const AllowanceFrequency(this.label);
  final String label;
}

/// Built-in default category labels offered in forms (no transactions created).
const List<String> defaultExpenseCategories = <String>[
  'Food & Dining',
  'Transport',
  'School Supplies',
  'Books & Printing',
  'Utilities & Load',
  'Personal',
  'Other',
];

const List<String> defaultIncomeCategories = <String>[
  'Scholarship',
  'Part-time Job',
  'Family Support',
  'Freelance',
  'Other',
];

/// Domain model for a user-created custom budget category.
@immutable
class BudgetCategory {
  const BudgetCategory({
    required this.id,
    required this.name,
    required this.type,
    this.isCustom = true,
  });

  final String id;
  final String name;
  final BudgetTransactionType type;
  final bool isCustom;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'type': type.name,
      'is_custom': isCustom ? 1 : 0,
    };
  }

  factory BudgetCategory.fromMap(Map<String, Object?> map) {
    return BudgetCategory(
      id: map['id']! as String,
      name: map['name']! as String,
      type: BudgetTransactionType.values.firstWhere(
        (t) => t.name == (map['type'] as String?),
        orElse: () => BudgetTransactionType.expense,
      ),
      isCustom: ((map['is_custom'] as int?) ?? 1) == 1,
    );
  }
}

/// Budget & allowance configuration for a specific `YYYY-MM` period.
@immutable
class MonthlyBudgetConfig {
  const MonthlyBudgetConfig({
    required this.yearMonth,
    required this.allowanceCents,
    required this.updatedAt,
    this.allowanceFrequency = AllowanceFrequency.monthly,
    this.allowanceStartDate,
    this.allowanceNotes,
    this.spendingLimitCents,
    this.savingsGoalCents,
  });

  final String yearMonth;
  final int allowanceCents;
  final AllowanceFrequency allowanceFrequency;
  final DateTime? allowanceStartDate;
  final String? allowanceNotes;
  final int? spendingLimitCents;
  final int? savingsGoalCents;
  final DateTime updatedAt;

  MonthlyBudgetConfig copyWith({
    String? yearMonth,
    int? allowanceCents,
    AllowanceFrequency? allowanceFrequency,
    DateTime? allowanceStartDate,
    bool clearAllowanceStartDate = false,
    String? allowanceNotes,
    bool clearAllowanceNotes = false,
    int? spendingLimitCents,
    bool clearSpendingLimit = false,
    int? savingsGoalCents,
    bool clearSavingsGoal = false,
    DateTime? updatedAt,
  }) {
    return MonthlyBudgetConfig(
      yearMonth: yearMonth ?? this.yearMonth,
      allowanceCents: allowanceCents ?? this.allowanceCents,
      allowanceFrequency: allowanceFrequency ?? this.allowanceFrequency,
      allowanceStartDate: clearAllowanceStartDate
          ? null
          : (allowanceStartDate ?? this.allowanceStartDate),
      allowanceNotes: clearAllowanceNotes
          ? null
          : (allowanceNotes ?? this.allowanceNotes),
      spendingLimitCents: clearSpendingLimit
          ? null
          : (spendingLimitCents ?? this.spendingLimitCents),
      savingsGoalCents: clearSavingsGoal
          ? null
          : (savingsGoalCents ?? this.savingsGoalCents),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'year_month': yearMonth,
      'allowance_cents': allowanceCents,
      'allowance_frequency': allowanceFrequency.name,
      'allowance_start_date_iso': allowanceStartDate != null
          ? AppFormatters.dateToIso(allowanceStartDate!)
          : null,
      'allowance_notes': allowanceNotes,
      'spending_limit_cents': spendingLimitCents,
      'savings_goal_cents': savingsGoalCents,
      'updated_at_iso': updatedAt.toIso8601String(),
    };
  }

  factory MonthlyBudgetConfig.fromMap(Map<String, Object?> map) {
    final startIso = map['allowance_start_date_iso'] as String?;
    return MonthlyBudgetConfig(
      yearMonth: map['year_month']! as String,
      allowanceCents: (map['allowance_cents'] as int?) ?? 0,
      allowanceFrequency: AllowanceFrequency.values.firstWhere(
        (f) => f.name == (map['allowance_frequency'] as String?),
        orElse: () => AllowanceFrequency.monthly,
      ),
      allowanceStartDate: startIso != null && startIso.isNotEmpty
          ? AppFormatters.parseIsoDate(startIso)
          : null,
      allowanceNotes: map['allowance_notes'] as String?,
      spendingLimitCents: map['spending_limit_cents'] as int?,
      savingsGoalCents: map['savings_goal_cents'] as int?,
      updatedAt: DateTime.parse(map['updated_at_iso']! as String),
    );
  }
}

/// Domain model for a student budget transaction (additional income or expense).
///
/// Amounts are stored in integer minor units ([amountCents]) to avoid floating
/// point rounding drift.
@immutable
class BudgetTransaction {
  const BudgetTransaction({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.type,
    required this.category,
    required this.occurredAt,
    required this.createdAt,
    this.source,
    this.notes,
  });

  final String id;
  final String title;
  final int amountCents;
  final BudgetTransactionType type;
  final String category;
  final String? source;
  final String? notes;
  final DateTime occurredAt;
  final DateTime createdAt;

  BudgetTransaction copyWith({
    String? id,
    String? title,
    int? amountCents,
    BudgetTransactionType? type,
    String? category,
    String? source,
    bool clearSource = false,
    String? notes,
    bool clearNotes = false,
    DateTime? occurredAt,
    DateTime? createdAt,
  }) {
    return BudgetTransaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amountCents: amountCents ?? this.amountCents,
      type: type ?? this.type,
      category: category ?? this.category,
      source: clearSource ? null : (source ?? this.source),
      notes: clearNotes ? null : (notes ?? this.notes),
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'amount_cents': amountCents,
      'type': type.name,
      'category': category,
      'source': source,
      'notes': notes,
      'occurred_at_iso': AppFormatters.dateToIso(occurredAt),
      'created_at_iso': createdAt.toIso8601String(),
    };
  }

  factory BudgetTransaction.fromMap(Map<String, Object?> map) {
    return BudgetTransaction(
      id: map['id']! as String,
      title: map['title']! as String,
      amountCents: map['amount_cents']! as int,
      type: BudgetTransactionType.values.firstWhere(
        (t) => t.name == (map['type'] as String?),
        orElse: () => BudgetTransactionType.expense,
      ),
      category: (map['category'] as String?) ?? 'Other',
      source: map['source'] as String?,
      notes: map['notes'] as String?,
      occurredAt: AppFormatters.parseIsoDate(map['occurred_at_iso']! as String),
      createdAt: DateTime.parse(map['created_at_iso']! as String),
    );
  }
}

/// Computed summary for a budget period (week, month, or custom date range).
@immutable
class BudgetSummary {
  const BudgetSummary({
    required this.allowanceCents,
    required this.additionalIncomeCents,
    required this.totalExpensesCents,
    required this.categoryTotalsCents,
    this.allowanceFrequency,
    this.periodStart,
    this.periodEnd,
    this.spendingLimitCents,
    this.savingsGoalCents,
  });

  final int allowanceCents;
  final int additionalIncomeCents;
  final int totalExpensesCents;
  final AllowanceFrequency? allowanceFrequency;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final int? spendingLimitCents;
  final int? savingsGoalCents;
  final Map<String, int> categoryTotalsCents;

  int get totalIncomeCents => allowanceCents + additionalIncomeCents;
  int get remainingBalanceCents => totalIncomeCents - totalExpensesCents;

  bool get hasBudgetData =>
      allowanceCents > 0 ||
      additionalIncomeCents > 0 ||
      totalExpensesCents > 0 ||
      spendingLimitCents != null ||
      savingsGoalCents != null;

  double? get spendingLimitProgress {
    final limit = spendingLimitCents;
    if (limit == null || limit <= 0) return null;
    return (totalExpensesCents / limit).clamp(0.0, 2.0);
  }

  double? get savingsGoalProgress {
    final goal = savingsGoalCents;
    if (goal == null || goal <= 0) return null;
    if (remainingBalanceCents <= 0) return 0.0;
    return (remainingBalanceCents / goal).clamp(0.0, 1.0);
  }
}

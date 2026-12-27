import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_date_picker.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

Future<void> showMonthlyBudgetSheet(
  BuildContext context, {
  required DateTime month,
  MonthlyBudgetConfig? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _MonthlyBudgetSheet(month: month, existing: existing),
  );
}

Future<void> showTransactionFormSheet(
  BuildContext context, {
  BudgetTransaction? existing,
  BudgetTransactionType initialType = BudgetTransactionType.expense,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) =>
        _TransactionFormSheet(existing: existing, initialType: initialType),
  );
}

Future<void> showTransactionDetailSheet(
  BuildContext context,
  WidgetRef ref,
  BudgetTransaction tx,
) {
  final settings = ref.read(settingsProvider).value ?? const AppSettings();
  final textTheme = Theme.of(context).textTheme;
  final colorScheme = Theme.of(context).colorScheme;
  final neu = NeumorphicTheme.of(context);
  final signedAmount = tx.type == BudgetTransactionType.income
      ? '+${AppFormatters.formatCurrency(tx.amountCents, settings)}'
      : '-${AppFormatters.formatCurrency(tx.amountCents, settings)}';

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    builder: (ctx) => NeumorphicSheetWrapper(
      scrollable: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(tx.title, style: textTheme.titleLarge)),
              Text(
                signedAmount,
                style: textTheme.titleLarge?.copyWith(
                  color: tx.type == BudgetTransactionType.income
                      ? neu.accentColor
                      : colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${tx.type.label} • ${tx.category} • ${AppFormatters.formatDate(tx.occurredAt, settings)}',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (tx.source != null && tx.source!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Source: ${tx.source}'),
          ],
          if (tx.notes != null && tx.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              tx.notes!,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              NeumorphicPillButton(
                label: 'Edit',
                icon: Icons.edit_outlined,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  showTransactionFormSheet(context, existing: tx);
                },
              ),
              NeumorphicPillButton(
                label: 'Delete',
                icon: Icons.delete_outline,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Delete Transaction'),
                      content: const Text(
                        'Are you sure you want to delete this transaction?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dCtx).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok != true || !ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  await ref
                      .read(budgetProvider.notifier)
                      .deleteTransaction(tx.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Transaction deleted.')),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _MonthlyBudgetSheet extends ConsumerStatefulWidget {
  const _MonthlyBudgetSheet({required this.month, this.existing});

  final DateTime month;
  final MonthlyBudgetConfig? existing;

  @override
  ConsumerState<_MonthlyBudgetSheet> createState() =>
      _MonthlyBudgetSheetState();
}

class _MonthlyBudgetSheetState extends ConsumerState<_MonthlyBudgetSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _allowanceCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _limitCtrl;
  late final TextEditingController _goalCtrl;
  late AllowanceFrequency _frequency;
  late DateTime _startDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _frequency = e?.allowanceFrequency ?? AllowanceFrequency.monthly;
    final today = AppFormatters.dateOnly(DateTime.now());
    final defaultStart =
        (today.year == widget.month.year && today.month == widget.month.month)
        ? today
        : DateTime(widget.month.year, widget.month.month, 1);
    _startDate = e?.allowanceStartDate ?? defaultStart;
    _allowanceCtrl = TextEditingController(
      text: e != null && e.allowanceCents > 0
          ? (e.allowanceCents / 100.0).toStringAsFixed(2)
          : '',
    );
    _notesCtrl = TextEditingController(text: e?.allowanceNotes ?? '');
    _limitCtrl = TextEditingController(
      text: e?.spendingLimitCents != null
          ? (e!.spendingLimitCents! / 100.0).toStringAsFixed(2)
          : '',
    );
    _goalCtrl = TextEditingController(
      text: e?.savingsGoalCents != null
          ? (e!.savingsGoalCents! / 100.0).toStringAsFixed(2)
          : '',
    );
  }

  @override
  void dispose() {
    _allowanceCtrl.dispose();
    _notesCtrl.dispose();
    _limitCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    final picked = await showNeumorphicDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      weekStartDay: settings.weekStartDay,
      title: 'Start Date',
    );
    if (picked != null) {
      setState(() => _startDate = AppFormatters.dateOnly(picked));
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final allowanceCents = _allowanceCtrl.text.trim().isEmpty
          ? 0
          : AppFormatters.parseCurrencyToCents(_allowanceCtrl.text)!;
      final limitCents = _limitCtrl.text.trim().isEmpty
          ? null
          : AppFormatters.parseCurrencyToCents(_limitCtrl.text);
      final goalCents = _goalCtrl.text.trim().isEmpty
          ? null
          : AppFormatters.parseCurrencyToCents(_goalCtrl.text);
      final notes = _notesCtrl.text.trim().isEmpty
          ? null
          : _notesCtrl.text.trim();

      // Update the existing record's yearMonth when editing so we never create
      // duplicate allowances for the same period.
      final targetYearMonth =
          widget.existing?.yearMonth ?? AppFormatters.yearMonthKey(_startDate);

      final config = MonthlyBudgetConfig(
        yearMonth: targetYearMonth,
        allowanceCents: allowanceCents,
        allowanceFrequency: _frequency,
        allowanceStartDate: _startDate,
        allowanceNotes: notes,
        spendingLimitCents: limitCents,
        savingsGoalCents: goalCents,
        updatedAt: DateTime.now(),
      );
      await ref.read(budgetProvider.notifier).saveMonthlyConfig(config);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(content: Text('${_frequency.label} allowance saved.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _validateOptionalAmount(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (AppFormatters.parseCurrencyToCents(value) == null) {
      return 'Enter a valid non-negative amount';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isEditing =
        widget.existing != null && widget.existing!.allowanceCents > 0;

    return NeumorphicSheetWrapper(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isEditing ? 'Edit Allowance' : 'Add Allowance',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              _frequency == AllowanceFrequency.weekly
                  ? 'Resets every week starting on ${settings.weekStartDay == DateTime.sunday ? 'Sunday' : 'Monday'}.'
                  : 'Applied as your budget allowance for the month.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            NeumorphicSegmentedTrack(
              labels: const <String>['Monthly', 'Weekly'],
              selectedIndex: _frequency == AllowanceFrequency.monthly ? 0 : 1,
              onSelected: (index) => setState(
                () => _frequency = index == 0
                    ? AllowanceFrequency.monthly
                    : AllowanceFrequency.weekly,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _allowanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText:
                      '${_frequency.label} Allowance (${settings.currencySymbol})',
                ),
                validator: _validateOptionalAmount,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicPillButton(
              label:
                  'Start Date: ${AppFormatters.formatDate(_startDate, settings)}',
              icon: Icons.calendar_today_outlined,
              onPressed: _pickStartDate,
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _limitCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText:
                      'Spending Limit (${settings.currencySymbol}, optional)',
                ),
                validator: _validateOptionalAmount,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _goalCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText:
                      'Savings Goal (${settings.currencySymbol}, optional)',
                ),
                validator: _validateOptionalAmount,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _isSaving ? null : _submit,
              child: Text(
                _isSaving ? 'Saving...' : 'Save ${_frequency.label} Allowance',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionFormSheet extends ConsumerStatefulWidget {
  const _TransactionFormSheet({this.existing, required this.initialType});

  final BudgetTransaction? existing;
  final BudgetTransactionType initialType;

  @override
  ConsumerState<_TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<_TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _sourceCtrl;
  late final TextEditingController _notesCtrl;

  late BudgetTransactionType _type;
  late String _category;
  late DateTime _occurredAt;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing;
    _type = tx?.type ?? widget.initialType;
    _titleCtrl = TextEditingController(text: tx?.title ?? '');
    _amountCtrl = TextEditingController(
      text: tx != null ? (tx.amountCents / 100.0).toStringAsFixed(2) : '',
    );
    _sourceCtrl = TextEditingController(text: tx?.source ?? '');
    _notesCtrl = TextEditingController(text: tx?.notes ?? '');
    _occurredAt = tx?.occurredAt ?? AppFormatters.dateOnly(DateTime.now());
    _category =
        tx?.category ??
        (_type == BudgetTransactionType.expense
            ? defaultExpenseCategories.first
            : defaultIncomeCategories.first);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _sourceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCustomCategory() async {
    final created = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (_) => const _CustomCategoryDialog(),
    );
    if (created != null && created.isNotEmpty && mounted) {
      await ref.read(budgetProvider.notifier).addCustomCategory(created, _type);
      if (mounted) {
        setState(() => _category = created);
      }
    }
  }

  Future<void> _pickDate() async {
    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    final picked = await showNeumorphicDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      weekStartDay: settings.weekStartDay,
      title: 'Transaction Date',
    );
    if (picked != null) {
      setState(() => _occurredAt = AppFormatters.dateOnly(picked));
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final amountCents = AppFormatters.parseCurrencyToCents(_amountCtrl.text);
    if (amountCents == null || amountCents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Amount must be greater than zero.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final tx = BudgetTransaction(
        id: widget.existing?.id ?? _uuid.v4(),
        title: _titleCtrl.text.trim(),
        amountCents: amountCents,
        type: _type,
        category: _category,
        source: _sourceCtrl.text.trim().isEmpty
            ? null
            : _sourceCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        occurredAt: _occurredAt,
        createdAt: widget.existing?.createdAt ?? DateTime.now(),
      );
      await ref.read(budgetProvider.notifier).saveTransaction(tx);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? '${_type.label} recorded.'
                  : '${_type.label} updated.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final neu = NeumorphicTheme.of(context);
    final budgetState = ref.watch(budgetProvider).value;
    final categories =
        budgetState?.categoriesForType(_type) ??
        (_type == BudgetTransactionType.expense
            ? defaultExpenseCategories
            : defaultIncomeCategories);
    if (!categories.contains(_category)) {
      _category = categories.first;
    }

    final textTheme = Theme.of(context).textTheme;

    return NeumorphicSheetWrapper(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.existing == null
                  ? 'Add ${_type.label}'
                  : 'Edit ${_type.label}',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            NeumorphicSegmentedTrack(
              labels: const <String>['Expense', 'Income'],
              selectedIndex: _type == BudgetTransactionType.expense ? 0 : 1,
              onSelected: (index) {
                setState(() {
                  _type = index == 0
                      ? BudgetTransactionType.expense
                      : BudgetTransactionType.income;
                  final nextCats =
                      budgetState?.categoriesForType(_type) ??
                      (_type == BudgetTransactionType.expense
                          ? defaultExpenseCategories
                          : defaultIncomeCategories);
                  _category = nextCats.first;
                });
              },
            ),
            const SizedBox(height: AppSpacing.md),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Title *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Title required' : null,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount (${settings.currencySymbol}) *',
                ),
                validator: (v) {
                  final parsed = AppFormatters.parseCurrencyToCents(v ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid amount > 0';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: NeumorphicFieldBox(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(
                        '${_type.name}:$_category:${categories.length}',
                      ),
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        for (final c in categories)
                          DropdownMenuItem(value: c, child: Text(c)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _category = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                NeumorphicCircleButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Add Custom Category',
                  size: NeumorphicSizes.circleActionSm,
                  iconColor: neu.accentColor,
                  onPressed: _addCustomCategory,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicPillButton(
              label: 'Date: ${AppFormatters.formatDate(_occurredAt, settings)}',
              icon: Icons.calendar_today_outlined,
              onPressed: _pickDate,
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _sourceCtrl,
                decoration: InputDecoration(
                  labelText: _type == BudgetTransactionType.income
                      ? 'Income Source'
                      : 'Store / Merchant',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _isSaving ? null : _submit,
              child: Text(_isSaving ? 'Saving...' : 'Save ${_type.label}'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stateful dialog that owns and safely disposes its [TextEditingController]
/// only after the dialog route's exit animation completes.
class _CustomCategoryDialog extends StatefulWidget {
  const _CustomCategoryDialog();

  @override
  State<_CustomCategoryDialog> createState() => _CustomCategoryDialogState();
}

class _CustomCategoryDialogState extends State<_CustomCategoryDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Custom Category'),
      content: NeumorphicFieldBox(
        child: TextField(
          controller: _ctrl,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
          decoration: const InputDecoration(hintText: 'Category name'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: const Text('Add'),
        ),
      ],
    );
  }
}

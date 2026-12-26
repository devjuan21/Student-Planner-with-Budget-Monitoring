import 'package:material_ui/material_ui.dart';

/// Supported currency options in Settings.
class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.label,
  });

  final String code;
  final String symbol;
  final String label;
}

const List<CurrencyOption> supportedCurrencies = <CurrencyOption>[
  CurrencyOption(code: 'USD', symbol: r'$', label: r'USD ($)'),
  CurrencyOption(code: 'PHP', symbol: '₱', label: 'PHP (₱)'),
  CurrencyOption(code: 'EUR', symbol: '€', label: 'EUR (€)'),
  CurrencyOption(code: 'GBP', symbol: '£', label: 'GBP (£)'),
  CurrencyOption(code: 'JPY', symbol: '¥', label: 'JPY (¥)'),
];

const List<String> supportedDateFormats = <String>[
  'MMM d, yyyy',
  'dd/MM/yyyy',
  'MM/dd/yyyy',
  'yyyy-MM-dd',
];

/// Persistent user preferences for appearance, localization, and reminders.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.currencyCode = 'USD',
    this.currencySymbol = r'$',
    this.weekStartDay = DateTime.monday,
    this.dateFormat = 'MMM d, yyyy',
    this.use24HourTime = false,
    this.notificationsEnabled = true,
    this.classRemindersEnabled = true,
    this.taskRemindersEnabled = true,
    this.examRemindersEnabled = true,
    this.defaultReminderMinutes = 15,
  });

  final ThemeMode themeMode;
  final String currencyCode;
  final String currencySymbol;
  final int weekStartDay;
  final String dateFormat;
  final bool use24HourTime;
  final bool notificationsEnabled;
  final bool classRemindersEnabled;
  final bool taskRemindersEnabled;
  final bool examRemindersEnabled;
  final int defaultReminderMinutes;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? currencyCode,
    String? currencySymbol,
    int? weekStartDay,
    String? dateFormat,
    bool? use24HourTime,
    bool? notificationsEnabled,
    bool? classRemindersEnabled,
    bool? taskRemindersEnabled,
    bool? examRemindersEnabled,
    int? defaultReminderMinutes,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      dateFormat: dateFormat ?? this.dateFormat,
      use24HourTime: use24HourTime ?? this.use24HourTime,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      classRemindersEnabled:
          classRemindersEnabled ?? this.classRemindersEnabled,
      taskRemindersEnabled: taskRemindersEnabled ?? this.taskRemindersEnabled,
      examRemindersEnabled: examRemindersEnabled ?? this.examRemindersEnabled,
      defaultReminderMinutes:
          defaultReminderMinutes ?? this.defaultReminderMinutes,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': 1,
      'theme_mode': themeMode.name,
      'currency_code': currencyCode,
      'currency_symbol': currencySymbol,
      'week_start_day': weekStartDay,
      'date_format': dateFormat,
      'use_24_hour_time': use24HourTime ? 1 : 0,
      'notifications_enabled': notificationsEnabled ? 1 : 0,
      'class_reminders_enabled': classRemindersEnabled ? 1 : 0,
      'task_reminders_enabled': taskRemindersEnabled ? 1 : 0,
      'exam_reminders_enabled': examRemindersEnabled ? 1 : 0,
      'default_reminder_minutes': defaultReminderMinutes,
    };
  }

  factory AppSettings.fromMap(Map<String, Object?> map) {
    final modeName = map['theme_mode'] as String? ?? 'system';
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );
    return AppSettings(
      themeMode: themeMode,
      currencyCode: map['currency_code'] as String? ?? 'USD',
      currencySymbol: map['currency_symbol'] as String? ?? r'$',
      weekStartDay: (map['week_start_day'] as int?) ?? DateTime.monday,
      dateFormat: map['date_format'] as String? ?? 'MMM d, yyyy',
      use24HourTime: ((map['use_24_hour_time'] as int?) ?? 0) == 1,
      notificationsEnabled: ((map['notifications_enabled'] as int?) ?? 1) == 1,
      classRemindersEnabled:
          ((map['class_reminders_enabled'] as int?) ?? 1) == 1,
      taskRemindersEnabled: ((map['task_reminders_enabled'] as int?) ?? 1) == 1,
      examRemindersEnabled: ((map['exam_reminders_enabled'] as int?) ?? 1) == 1,
      defaultReminderMinutes: (map['default_reminder_minutes'] as int?) ?? 15,
    );
  }
}

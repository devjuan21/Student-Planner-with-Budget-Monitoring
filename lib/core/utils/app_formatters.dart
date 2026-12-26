import 'package:intl/intl.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';

/// Shared date, time, and currency formatting utilities driven by [AppSettings].
abstract final class AppFormatters {
  static String dateToIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parseIsoDate(String iso) {
    final parts = iso.split('-');
    if (parts.length != 3) {
      return DateTime.parse(iso);
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String yearMonthKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String formatDate(DateTime date, AppSettings settings) {
    try {
      return DateFormat(settings.dateFormat).format(date);
    } catch (_) {
      return DateFormat('MMM d, yyyy').format(date);
    }
  }

  static String formatMinutes(int minutes, {required bool use24Hour}) {
    final clamped = minutes.clamp(0, 1439);
    final hour = clamped ~/ 60;
    final minute = clamped % 60;
    final dt = DateTime(2026, 1, 1, hour, minute);
    return DateFormat(use24Hour ? 'HH:mm' : 'h:mm a').format(dt);
  }

  static String formatTimeRange(
    int startMinutes,
    int endMinutes, {
    required bool use24Hour,
  }) {
    return '${formatMinutes(startMinutes, use24Hour: use24Hour)} – '
        '${formatMinutes(endMinutes, use24Hour: use24Hour)}';
  }

  static String formatCurrency(int amountCents, AppSettings settings) {
    final negative = amountCents < 0;
    final absValue = amountCents.abs() / 100.0;
    final formatted = NumberFormat('#,##0.00').format(absValue);
    return '${negative ? '-' : ''}${settings.currencySymbol}$formatted';
  }

  /// Parses a user-entered currency string into integer minor units (cents).
  /// Returns null if invalid or negative.
  static int? parseCurrencyToCents(String input) {
    final cleaned = input.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
      return null;
    }
    return (parsed * 100).round();
  }
}

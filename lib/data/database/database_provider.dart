import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_planner/data/database/app_database.dart';

/// Root provider holding the active [AppDatabase] instance.
///
/// Overridden in `main.dart` with the persistent SQLite database, and in tests
/// with an in-memory `sqflite_common_ffi` database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError(
    'appDatabaseProvider must be overridden inside ProviderScope.',
  );
});

import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';

/// Application service coordinating settings updates.
class SettingsService {
  const SettingsService(this._repository);

  final SettingsRepository _repository;

  Future<AppSettings> getSettings() => _repository.loadSettings();

  Future<void> updateSettings(AppSettings settings) =>
      _repository.saveSettings(settings);
}

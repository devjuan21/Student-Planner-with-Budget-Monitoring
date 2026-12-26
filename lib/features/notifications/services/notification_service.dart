import 'package:student_planner/features/notifications/models/app_notification.dart';
import 'package:student_planner/features/notifications/repositories/notification_repository.dart';

/// Application service for managing reminder notifications.
class NotificationService {
  const NotificationService(this._repository);

  final NotificationRepository _repository;

  Future<List<AppNotification>> getScheduledNotifications() =>
      _repository.fetchAll();
}

import 'package:student_planner/data/repositories/base_repository.dart';
import 'package:student_planner/features/notifications/models/app_notification.dart';

/// Repository contract for managing scheduled notifications.
abstract interface class NotificationRepository
    implements BaseRepository<AppNotification> {}

class LocalNotificationRepository implements NotificationRepository {
  const LocalNotificationRepository();

  @override
  Future<List<AppNotification>> fetchAll() async => const <AppNotification>[];
}

/// Domain model for a scheduled local or push notification reminder.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime scheduledAt;
}

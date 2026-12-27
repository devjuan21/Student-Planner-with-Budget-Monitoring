import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:timezone/timezone.dart' as tz;

/// Contract for scheduling, updating, and cancelling local reminders.
abstract interface class NotificationScheduler {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> scheduleForScheduleEntry(
    ScheduleEntry entry,
    AppSettings settings,
  );
  Future<void> scheduleForTask(TaskItem task, AppSettings settings);
  Future<void> cancelForRecordId(String recordId);
  Future<void> cancelAll();
  Future<void> showTestNotification();
  Future<void> resyncAll({
    required List<ScheduleEntry> schedules,
    required List<TaskItem> tasks,
    required AppSettings settings,
  });
}

/// No-op implementation used in headless unit and widget tests.
class NoOpNotificationScheduler implements NotificationScheduler {
  const NoOpNotificationScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleForScheduleEntry(
    ScheduleEntry entry,
    AppSettings settings,
  ) async {}

  @override
  Future<void> scheduleForTask(TaskItem task, AppSettings settings) async {}

  @override
  Future<void> cancelForRecordId(String recordId) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> showTestNotification() async {}

  @override
  Future<void> resyncAll({
    required List<ScheduleEntry> schedules,
    required List<TaskItem> tasks,
    required AppSettings settings,
  }) async {}
}

/// Real local notification manager backed by `flutter_local_notifications`
/// and `timezone`.
///
/// Initialization is coalesced onto a single Future and uses the built-in
/// `tz.UTC` location directly (since all fire timestamps are converted via
/// `fireAt.toUtc()`), avoiding synchronous main-isolate parsing of the full
/// global IANA timezone database binary during startup.
class LocalNotificationService implements NotificationScheduler {
  LocalNotificationService() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  Future<void>? _initializingFuture;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'student_planner_reminders',
        'Planner Reminders',
        channelDescription:
            'Reminders for upcoming classes, exams, tasks, and events.',
        importance: Importance.high,
        priority: Priority.high,
      );

  static const DarwinNotificationDetails _iosDetails =
      DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: _androidDetails,
    iOS: _iosDetails,
  );

  /// Deterministic positive 31-bit integer ID per record to avoid duplicates.
  static int notificationIdFor(String recordId) =>
      recordId.hashCode & 0x7FFFFFFF;

  @override
  Future<void> initialize() {
    if (_initialized) return Future<void>.value();
    final inFlight = _initializingFuture;
    if (inFlight != null) return inFlight;

    final future = _doInitialize();
    _initializingFuture = future;
    return future.whenComplete(() {
      if (identical(_initializingFuture, future)) {
        _initializingFuture = null;
      }
    });
  }

  Future<void> _doInitialize() async {
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return true;
  }

  @override
  Future<void> scheduleForScheduleEntry(
    ScheduleEntry entry,
    AppSettings settings,
  ) async {
    await initialize();
    final id = notificationIdFor('schedule:${entry.id}');
    await _plugin.cancel(id: id);

    if (!settings.notificationsEnabled) return;
    if (entry.category == ScheduleCategory.exam &&
        !settings.examRemindersEnabled) {
      return;
    }
    if (entry.category != ScheduleCategory.exam &&
        !settings.classRemindersEnabled) {
      return;
    }

    final reminderMins = entry.reminderMinutesBefore;
    if (reminderMins == null) return;

    final now = DateTime.now();
    final upcoming = ScheduleLogic.upcomingOccurrences(
      <ScheduleEntry>[entry],
      now,
      daysAhead: 14,
    );
    if (upcoming.isEmpty) return;

    final nextStart = upcoming.first.startDateTime;
    final fireAt = nextStart.subtract(Duration(minutes: reminderMins));
    if (!fireAt.isAfter(now)) return;

    final scheduledTz = tz.TZDateTime.from(fireAt.toUtc(), tz.UTC);
    final locationSuffix =
        (entry.location != null && entry.location!.trim().isNotEmpty)
        ? ' • ${entry.location}'
        : '';

    await _plugin.zonedSchedule(
      id: id,
      title: '${entry.category.label}: ${entry.title}',
      body: 'Starts in $reminderMins min$locationSuffix',
      scheduledDate: scheduledTz,
      notificationDetails: _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: 'schedule:${entry.id}',
    );
  }

  @override
  Future<void> scheduleForTask(TaskItem task, AppSettings settings) async {
    await initialize();
    final id = notificationIdFor('task:${task.id}');
    await _plugin.cancel(id: id);

    // Never notify for completed tasks or when notifications are disabled.
    if (task.isCompleted ||
        !settings.notificationsEnabled ||
        !settings.taskRemindersEnabled) {
      return;
    }

    final due = task.dueDateTime;
    final reminderMins = task.reminderMinutesBefore;
    if (due == null || reminderMins == null) return;

    final now = DateTime.now();
    final fireAt = due.subtract(Duration(minutes: reminderMins));
    if (!fireAt.isAfter(now)) return;

    final scheduledTz = tz.TZDateTime.from(fireAt.toUtc(), tz.UTC);
    final subjectSuffix =
        (task.subject != null && task.subject!.trim().isNotEmpty)
        ? ' (${task.subject})'
        : '';

    await _plugin.zonedSchedule(
      id: id,
      title: 'Task Reminder: ${task.title}',
      body: 'Due in $reminderMins min$subjectSuffix',
      scheduledDate: scheduledTz,
      notificationDetails: _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: 'task:${task.id}',
    );
  }

  @override
  Future<void> cancelForRecordId(String recordId) async {
    await initialize();
    await _plugin.cancel(id: notificationIdFor(recordId));
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  @override
  Future<void> showTestNotification() async {
    await initialize();
    await _plugin.show(
      id: notificationIdFor('test_notification'),
      title: 'Student Planner Reminders Active',
      body: 'Local notifications are working on this device.',
      notificationDetails: _notificationDetails,
    );
  }

  @override
  Future<void> resyncAll({
    required List<ScheduleEntry> schedules,
    required List<TaskItem> tasks,
    required AppSettings settings,
  }) async {
    await initialize();
    await _plugin.cancelAll();
    if (!settings.notificationsEnabled) return;
    for (final entry in schedules) {
      await scheduleForScheduleEntry(entry, settings);
    }
    for (final task in tasks) {
      await scheduleForTask(task, settings);
    }
  }
}

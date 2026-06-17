import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'database_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    // Initialize Timezone data
    tz.initializeTimeZones();

    // Android Initialization
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS Initialization
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // FIX 1: initialize now strictly requires the named parameter 'settings'
    await _notificationsPlugin.initialize(settings: initSettings);

    // Request Android 13+ Permissions
    _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  static Future<void> scheduleEveningReminder() async {
    // Cancel existing notifications so we don't spam the user
    await _notificationsPlugin.cancelAll();

    // Fetch the most recent project to use its description for motivation
    final projects = await DatabaseService.instance.getAllProjects();
    String motivation = "Time to hit your target and build your momentum!";
    String projectTitle = "your projects";

    if (projects.isNotEmpty) {
      projectTitle = projects.first['title'];
      if (projects.first['description'] != null &&
          projects.first['description'].toString().isNotEmpty) {
        motivation = "Remember your vision: ${projects.first['description']}";
      }
    }

    // Set time to 7:00 PM today
    final now = tz.TZDateTime.now(tz.local);
    var scheduledTime = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      19,
      0,
    ); // 19 = 7 PM

    // If it's already past 7 PM, schedule for tomorrow
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'daily_reminder_channel',
          'Daily Reminders',
          channelDescription:
              'Reminds you to hit your daily productivity goals',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    // FIX 2: zonedSchedule now requires all named parameters.
    // FIX 3: uiLocalNotificationDateInterpretation has been removed entirely.
    await _notificationsPlugin.zonedSchedule(
      id: 0,
      title: 'Keep creating for $projectTitle! 🔥',
      body: motivation,
      scheduledDate: scheduledTime,
      notificationDetails: platformDetails,
      matchDateTimeComponents:
          DateTimeComponents.time, // Repeats daily at this time
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }
}

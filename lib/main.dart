import 'package:flutter/material.dart';
import 'pages/project_dashboard_widget.dart';
import 'services/preferences_service.dart';
import 'services/notification_service.dart';

void main() async {
  // Required for async operations before runApp
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Boot the brain and log today's activity
  await PreferencesService.init();
  await PreferencesService.updateStreak();

  // 2. Initialize native notifications
  await NotificationService.init();

  // 3. Schedule the 7:00 PM reminder ONLY if the user has it enabled in Settings
  if (PreferencesService.reminders) {
    await NotificationService.scheduleEveningReminder();
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Infinite Board',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0D1117),
      ),
      home: const DashboardWidget(),
    );
  }
}

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:nutrisense_ai/models/reminder_entry.dart';
import 'package:flutter/foundation.dart';

// ============================================================
// TOP-LEVEL CALLBACKS (required by flutter_local_notifications)
// Must be top-level or static, annotated with @pragma to survive
// Dart tree-shaking and R8 code stripping in release builds.
// ============================================================

/// Foreground notification tap handler
@pragma('vm:entry-point')
void _onNotificationResponse(NotificationResponse details) {
  debugPrint('Notification tapped: ${details.payload}');
}

/// Background notification tap handler (runs in isolate)
@pragma('vm:entry-point')
void _onBackgroundNotificationResponse(NotificationResponse details) {
  debugPrint('Background notification tapped: ${details.payload}');
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    
    try {
      final dynamic timeZoneResult = await FlutterTimezone.getLocalTimezone();
      String timeZoneName = timeZoneResult.toString();
      
      if (timeZoneName.contains('Asia/Calcutta') || timeZoneName.contains('India')) {
        timeZoneName = 'Asia/Kolkata';
      }
      
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      debugPrint('DEBUG: Timezone locked to $timeZoneName');
    } catch (e) {
      debugPrint('DEBUG: Timezone sync failed, using static offset: $e');
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      } catch (_) {}
    }
    
    // BRANDING: Using launcher_icon for consistency
    const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
    
    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationResponse,
    );

    // Create persistent channels
    await _createNotificationChannels();
  }

  static Future<void> _createNotificationChannels() async {
    try {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidImplementation != null) {
        const metabolicChannel = AndroidNotificationChannel(
          'high_priority_reminders',
          'Metabolic Alarms',
          description: 'Critical health and reminder alerts',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
          ledColor: Color(0xFFD14D72),
        );

        const insightChannel = AndroidNotificationChannel(
          'daily_insights',
          'Daily Health Insights',
          description: 'Personalized AI-driven health summaries',
          importance: Importance.high,
          playSound: true,
        );

        const testChannel = AndroidNotificationChannel(
          'test_reminders',
          'Test Reminders',
          description: 'For testing notification scheduling',
          importance: Importance.max,
          playSound: true,
        );

        await androidImplementation.createNotificationChannel(metabolicChannel);
        await androidImplementation.createNotificationChannel(insightChannel);
        await androidImplementation.createNotificationChannel(testChannel);
        debugPrint('DEBUG: All notification channels created');
      }
    } catch (e) {
      debugPrint('DEBUG: Error creating notification channels: $e');
    }
  }

  static Future<bool> isBatteryOptimizationDisabled() async {
    final bool? result = await const MethodChannel('com.nutrisense.nutrisense_ai/settings')
        .invokeMethod('isBatteryOptimizationDisabled');
    return result ?? false;
  }

  static Future<void> requestDisableBatteryOptimization() async {
    await const MethodChannel('com.nutrisense.nutrisense_ai/settings')
        .invokeMethod('requestDisableBatteryOptimization');
  }

  static Future<bool> isExactAlarmPermissionGranted() async {
    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    final granted = await android.canScheduleExactNotifications();
    return granted ?? false;
  }

  static Future<void> openNotificationSettings() async {
    const MethodChannel('com.nutrisense.nutrisense_ai/settings')
        .invokeMethod('openNotificationSettings');
  }

  static Future<void> scheduleDailyLunchReminder() async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'health_reminders',
        'Health Reminders',
        channelDescription: 'Daily reminders to log your meals',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.reminder,
        icon: '@mipmap/launcher_icon',
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _notificationsPlugin.zonedSchedule(
        100,
        'Lunch Reminder',
        'It\'s time to log your lunch! Keep your metabolic profile updated.',
        _nextInstanceOfTime(14, 30),
        details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      try {
        await _notificationsPlugin.zonedSchedule(
          100,
          'Lunch Reminder',
          'It\'s time to log your lunch! Keep your metabolic profile updated.',
          _nextInstanceOfTime(14, 30),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e2) {
        debugPrint('Could not schedule lunch reminder: $e2');
      }
    }
  }

  static Future<void> scheduleCustomReminder(ReminderEntry reminder) async {
    if (!reminder.isActive) return;
    final id = reminder.id.hashCode.abs();
    int hour = 0;
    int minute = 0;

    try {
      final parts = reminder.time.trim().split(':');
      if (parts.length != 2) throw Exception('Expected HH:mm, got "${reminder.time}"');
      hour = int.parse(parts[0].trim());
      minute = int.parse(parts[1].trim());
    } catch (e) {
      debugPrint('ERROR: Could not parse reminder time "${reminder.time}": $e');
      return;
    }

    await _notificationsPlugin.cancel(id);

    const androidDetails = AndroidNotificationDetails(
      'high_priority_reminders',
      'Metabolic Alerts',
      channelDescription: 'Critical health and reminder alerts',
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: false,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      enableLights: true,
      enableVibration: true,
      color: Color(0xFFD14D72),
      ledColor: Color(0xFFD14D72),
      ledOnMs: 1000,
      ledOffMs: 500,
      playSound: true,
      icon: '@mipmap/launcher_icon',
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
    );

    const platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final nextTime = _nextInstanceOfTime(hour, minute);
    // Cascading fallback: alarmClock -> exactAllowWhileIdle -> inexact
    try {
      await _notificationsPlugin.zonedSchedule(
        id,
        reminder.title,
        reminder.subtitle,
        nextTime,
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      debugPrint('SUCCESS (alarmClock): "${reminder.title}" at $nextTime');
    } catch (e) {
      debugPrint('alarmClock failed: $e -- trying exactAllowWhileIdle...');
      try {
        await _notificationsPlugin.zonedSchedule(
          id,
          reminder.title,
          reminder.subtitle,
          _nextInstanceOfTime(hour, minute),
          platformDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
        debugPrint('SUCCESS (exact): "${reminder.title}" scheduled');
      } catch (e2) {
        debugPrint('exact failed: $e2 -- trying inexact...');
        try {
          await _notificationsPlugin.zonedSchedule(
            id,
            reminder.title,
            reminder.subtitle,
            _nextInstanceOfTime(hour, minute),
            platformDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
          debugPrint('SUCCESS (inexact): "${reminder.title}" scheduled');
        } catch (e3) {
          debugPrint('TOTAL FAILURE: Could not schedule reminder: $e3');
        }
      }
    }
  }

  static Future<void> cancelReminder(String reminderId) async {
    await _notificationsPlugin.cancel(reminderId.hashCode.abs());
    debugPrint('DEBUG: Cancelled reminder ID ${reminderId.hashCode.abs()}');
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now.add(const Duration(seconds: 10)))) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static Future<void> showTestNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'notification_channel_id',
      'NutriSense AI Notifications',
      channelDescription: 'Metabolic health reminders and insights',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
      icon: '@mipmap/launcher_icon',
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
    );
    const platformDetails = NotificationDetails(android: androidDetails);
    await _notificationsPlugin.show(
      0,
      'NutriSense AI: System Check 🧬',
      'Your metabolic dashboard is active and synchronized. Clinical analysis is running in background.',
      platformDetails,
      payload: 'test_payload',
    );
    debugPrint('DEBUG: Instant notification shown.');
  }

  static Future<void> scheduleTestNotification() async {
    debugPrint('DEBUG: Scheduling test notification for 5 seconds from now...');
    final DateTime targetTime = DateTime.now().add(const Duration(seconds: 5));
    final tz.TZDateTime testTime = tz.TZDateTime.from(targetTime, tz.local);

    const androidDetails = AndroidNotificationDetails(
      'test_reminders',
      'Test Reminders',
      channelDescription: 'For testing notification scheduling',
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: false,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/launcher_icon',
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
    );

    const platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    // Cascading fallback: alarmClock → exactAllowWhileIdle → inexact
    try {
      await _notificationsPlugin.zonedSchedule(
        9999,
        'Reminder: High Priority Metabolic Alert',
        'It is time to synchronize your data with NutriSense AI.',
        testTime,
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('SUCCESS: Test notification scheduled (alarmClock) for $testTime');
    } catch (e) {
      debugPrint('alarmClock failed: $e — trying exactAllowWhileIdle...');
      try {
        await _notificationsPlugin.zonedSchedule(
          9999,
          'Reminder: High Priority Metabolic Alert',
          'It is time to synchronize your data with NutriSense AI.',
          testTime,
          platformDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        debugPrint('SUCCESS: Test notification scheduled (exactAllowWhileIdle) for $testTime');
      } catch (e2) {
        debugPrint('exactAllowWhileIdle also failed: $e2 — trying inexact...');
        try {
          await _notificationsPlugin.zonedSchedule(
            9999,
            'Reminder: High Priority Metabolic Alert',
            'It is time to synchronize your data with NutriSense AI.',
            testTime,
            platformDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
          debugPrint('SUCCESS: Test notification scheduled (inexact) for $testTime');
        } catch (e3) {
          debugPrint('TOTAL FAILURE: Could not schedule test notification: $e3');
        }
      }
    }
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Presets for daily reminder messages.
class ReminderMessagePreset {
  const ReminderMessagePreset({
    required this.title,
    required this.body,
    required this.label,
    required this.emoji,
  });

  final String title;
  final String body;
  final String label;
  final String emoji;
}

/// Service managing scheduled and immediate local notifications.
class NotificationService {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int dailyReminderId = 1001;
  static const int testNotificationId = 1002;

  static const String channelId = 'daily_reminder_channel';
  static const String channelName = 'Daily Expense Reminder';
  static const String channelDescription =
      'Daily reminders to record expenses and keep your budget on track.';

  // SharedPreferences keys
  static const String _prefEnabledKey = 'notification_reminder_enabled';
  static const String _prefHourKey = 'notification_reminder_hour';
  static const String _prefMinuteKey = 'notification_reminder_minute';
  static const String _prefMessageIndexKey = 'notification_reminder_msg_idx';

  /// Available friendly message presets.
  static const List<ReminderMessagePreset> messagePresets = [
    ReminderMessagePreset(
      title: 'My Money · Daily Check-in 📝',
      body:
          'Did you spend anything today? Tap to record your expenses in My Money.',
      label: 'Friendly',
      emoji: '📝',
    ),
    ReminderMessagePreset(
      title: 'Keep Your Budget on Track! 🎯',
      body:
          'Take 30 seconds to log today\'s transactions and stay within your budget.',
      label: 'Goal Focused',
      emoji: '🎯',
    ),
    ReminderMessagePreset(
      title: 'Evening Expense Check 🌙',
      body:
          'Don\'t forget to track today\'s cash and digital spending before the day ends!',
      label: 'Evening',
      emoji: '🌙',
    ),
    ReminderMessagePreset(
      title: 'Financial Wellness 💡',
      body:
          'Tracking your money daily builds great financial habits. Add today\'s entry!',
      label: 'Habit',
      emoji: '💡',
    ),
  ];

  bool _initialized = false;
  bool _isReminderEnabled = true;
  int _reminderHour = 20; // 8:00 PM default
  int _reminderMinute = 0;
  int _messageIndex = 0;

  bool get isReminderEnabled => _isReminderEnabled;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;
  int get messageIndex => _messageIndex;

  TimeOfDay get reminderTime =>
      TimeOfDay(hour: _reminderHour, minute: _reminderMinute);

  ReminderMessagePreset get activePreset =>
      messagePresets[_messageIndex.clamp(0, messagePresets.length - 1)];

  /// Initializes the local notifications plugin and timezone database.
  Future<void> init() async {
    if (_initialized) return;

    // 1. Timezone initialization
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.local);
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('UTC'));
      } catch (_) {}
    }

    // 2. Settings for Android & iOS
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // App opened from notification
      },
    );

    // 3. Create high-importance Android channel
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.high,
        enableVibration: true,
      );
      await androidPlugin.createNotificationChannel(channel);
    }

    // 4. Load persisted preferences
    final prefs = await SharedPreferences.getInstance();
    _isReminderEnabled = prefs.getBool(_prefEnabledKey) ?? true;
    _reminderHour = prefs.getInt(_prefHourKey) ?? 20;
    _reminderMinute = prefs.getInt(_prefMinuteKey) ?? 0;
    _messageIndex = prefs.getInt(_prefMessageIndexKey) ?? 0;

    _initialized = true;

    // 5. Schedule if enabled
    if (_isReminderEnabled) {
      await _scheduleDaily(
        hour: _reminderHour,
        minute: _reminderMinute,
        preset: activePreset,
      );
    }
  }

  /// Requests notification permission (required on Android 13+ & iOS).
  Future<bool> requestPermission() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? false;
    }

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true;
  }

  /// Updates reminder settings and re-schedules notification.
  Future<void> updateSettings({
    required bool enabled,
    required int hour,
    required int minute,
    required int messageIndex,
  }) async {
    _isReminderEnabled = enabled;
    _reminderHour = hour;
    _reminderMinute = minute;
    _messageIndex = messageIndex.clamp(0, messagePresets.length - 1);

    // Persist
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabledKey, _isReminderEnabled);
    await prefs.setInt(_prefHourKey, _reminderHour);
    await prefs.setInt(_prefMinuteKey, _reminderMinute);
    await prefs.setInt(_prefMessageIndexKey, _messageIndex);

    if (_isReminderEnabled) {
      await requestPermission();
      await _scheduleDaily(
        hour: _reminderHour,
        minute: _reminderMinute,
        preset: activePreset,
      );
    } else {
      await _plugin.cancel(dailyReminderId);
    }
  }

  /// Schedules daily notification at [hour]:[minute].
  Future<void> _scheduleDaily({
    required int hour,
    required int minute,
    required ReminderMessagePreset preset,
  }) async {
    await _plugin.cancel(dailyReminderId);

    final scheduledDate = _nextInstanceOfTime(hour, minute);

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(
          preset.body,
          contentTitle: preset.title,
          summaryText: 'My Money Daily Reminder',
        ),
        color: const Color(0xFF1E88E5), // AppTheme.primary
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.zonedSchedule(
      dailyReminderId,
      preset.title,
      preset.body,
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Calculates the next TZDateTime for [hour]:[minute].
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  /// Sends an immediate test notification so the user can preview it.
  Future<void> showTestNotification({int? presetIndex}) async {
    final preset = presetIndex != null
        ? messagePresets[presetIndex.clamp(0, messagePresets.length - 1)]
        : activePreset;

    await requestPermission();

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(
          preset.body,
          contentTitle: preset.title,
          summaryText: 'Test Notification',
        ),
        color: const Color(0xFF1E88E5),
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.show(
      testNotificationId,
      preset.title,
      preset.body,
      details,
    );
  }
}

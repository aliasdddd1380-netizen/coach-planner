import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/class_session.dart';
import '../models/coach_class.dart';
import '../utils/jalali_helpers.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _timerNotificationId = 999001;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(android: android, iOS: ios);
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (_) {
      // Never block app CRUD actions if notification plugin fails to initialize
    }
  }

  Future<bool> requestPermission() async {
    await init();
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final iosImpl = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    bool granted = true;
    if (androidImpl != null) {
      granted = (await androidImpl.requestNotificationsPermission()) ?? false;
    }
    if (iosImpl != null) {
      final iosRes = await iosImpl.requestPermissions(alert: true, badge: true, sound: true);
      granted = granted && (iosRes ?? false);
    }
    return granted;
  }

  Future<void> scheduleSessionReminder(ClassSession session, CoachClass cls) async {
    await init();
    if (cls.leadMinutes <= 0 || session.completed) return;

    final j = JalaliHelpers.parseKey(session.dateKey);
    final g = j.toDateTime();
    final parts = cls.startTime.split(':');
    final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

    final startDateTime = DateTime(g.year, g.month, g.day, hour, minute);
    final notifyAt = startDateTime.subtract(Duration(minutes: cls.leadMinutes));
    if (notifyAt.isBefore(DateTime.now())) return;

    final id = session.id.hashCode & 0x7fffffff;
    final tzDate = tz.TZDateTime.from(notifyAt, tz.local);

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'coach_class_reminders',
        'یادآور کلاس‌های مربی علی اسدی',
        channelDescription: 'اعلان یادآور قبل از شروع کلاس‌های ورزشی',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.zonedSchedule(
        id,
        'یادآور کلاس: ${cls.name}',
        '${JalaliHelpers.toFa(cls.leadMinutes)} دقیقه تا شروع${cls.reminderNote.isNotEmpty ? ' • ${cls.reminderNote}' : ''}',
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      // Ignore alarm scheduling failures so UI updates remain instant
    }
  }

  Future<void> cancelSessionReminder(String sessionId) async {
    try {
      await init();
      await _plugin.cancel(sessionId.hashCode & 0x7fffffff);
    } catch (_) {
      // Ignore cancellation failures so deletions always complete immediately
    }
  }

  /// #37 اعلان پایدار وضعیت تایمر تمرین هنگام فعال‌بودن تایمر
  Future<void> showOngoingTimerNotification(String title, String body) async {
    await init();
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'coach_timer_status',
          'وضعیت تایمر تمرین',
          channelDescription: 'نمایش زمان باقی‌مانده یا سپری‌شده حین تمرین',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          onlyAlertOnce: true,
          showWhen: false,
        ),
        iOS: DarwinNotificationDetails(presentSound: false),
      );
      await _plugin.show(_timerNotificationId, title, body, details);
    } catch (_) {
      // Ignore if notification permission not granted
    }
  }

  Future<void> cancelTimerNotification() async {
    await init();
    try {
      await _plugin.cancel(_timerNotificationId);
    } catch (_) {
      // Ignore
    }
  }
}

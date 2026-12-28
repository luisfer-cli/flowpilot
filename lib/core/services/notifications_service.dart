import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

typedef TimerAlert = ({String title, String body});

typedef TimerNotice = ({
  String payload,
  String title,
  String body,
  String? toggleLabel,
  String? toggleAction,
  String stopLabel,
  DateTime? clock,
  DateTime? deadline,
  TimerAlert? completion,
});

/// Thin wrapper around flutter_local_notifications.
///
/// All calls are guarded so the app works even on platforms where the plugin
/// is unavailable (e.g. some Linux desktops or in widget tests).
class NotificationsService {
  NotificationsService._();
  static final NotificationsService instance = NotificationsService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get timerControlsAvailable => _initialized && isAndroid;

  // Reminders use non-negative IDs derived from their database identifiers.
  static const _timerId = -1;
  static const _timerCompletionId = -2;
  final _timerActions = StreamController<NotificationResponse>.broadcast();
  NotificationResponse? _pendingTimerAction;
  Future<void> _timerOperations = Future<void>.value();
  TimerNotice? _lastTimer;
  bool _completionScheduled = false;

  Stream<NotificationResponse> get timerActions => _timerActions.stream;

  NotificationResponse? takePendingTimerAction() {
    final action = _pendingTimerAction;
    _pendingTimerAction = null;
    return action;
  }

  void _receiveTimerAction(NotificationResponse response) {
    if (response.id != _timerId || response.actionId == null) return;
    if (_timerActions.hasListener) {
      _timerActions.add(response);
    } else {
      _pendingTimerAction = response;
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      tzdata.initializeTimeZones();
      final settings = InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: const DarwinInitializationSettings(),
        macOS: const DarwinInitializationSettings(),
        linux: const LinuxInitializationSettings(defaultActionName: 'Abrir'),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _receiveTimerAction,
      );
      if (isAndroid) {
        final launch = await _plugin.getNotificationAppLaunchDetails();
        final response = launch?.notificationResponse;
        if (launch?.didNotificationLaunchApp == true && response != null) {
          _receiveTimerAction(response);
        }
      }
      if (await _enabled()) await _requestPermissions();
      _initialized = true;
    } catch (e) {
      debugPrint('Notifications disabled: $e');
    }
  }

  /// Synchronizes the Android notification on transitions, not on each tick.
  Future<void> updateTimer(TimerNotice? notice) => _queueTimer(() async {
    final previous = _lastTimer;
    if (notice == previous && notice != null) return;
    _lastTimer = notice;
    if (previous?.completion != null || notice?.completion != null) {
      await _plugin.cancel(id: _timerCompletionId);
      _completionScheduled = false;
    }
    if (notice == null) {
      await _plugin.cancel(id: _timerId);
      return;
    }

    final remaining = notice.deadline?.difference(DateTime.now());
    if (remaining != null && remaining <= Duration.zero) return;
    final alert = notice.completion;
    if (alert != null && notice.deadline != null) {
      // Let the OS wake for completion if Flutter is suspended. Leave a
      // brief window for the live timer to post the same alert itself.
      _completionScheduled = await _scheduleTimerCompletion(
        alert,
        notice.deadline!.add(const Duration(seconds: 2)),
      );
    }
    await _plugin.show(
      id: _timerId,
      title: notice.title,
      body: notice.body,
      payload: notice.payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'flowpilot_active_timer',
          'FlowPilot · Timer',
          icon: 'ic_stat_timer',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          silent: true,
          onlyAlertOnce: true,
          category: AndroidNotificationCategory.stopwatch,
          showWhen: notice.clock != null,
          when: notice.clock?.millisecondsSinceEpoch,
          usesChronometer: notice.clock != null,
          chronometerCountDown: notice.deadline != null,
          timeoutAfter: remaining?.inMilliseconds,
          actions: [
            if (notice.toggleAction != null && notice.toggleLabel != null)
              AndroidNotificationAction(
                notice.toggleAction!,
                notice.toggleLabel!,
                showsUserInterface: true,
                cancelNotification: false,
              ),
            AndroidNotificationAction(
              'stop',
              notice.stopLabel,
              showsUserInterface: true,
              cancelNotification: false,
            ),
          ],
        ),
      ),
    );
  });

  Future<void> completeTimer(TimerAlert alert) => _queueTimer(() async {
    _lastTimer = null;
    await _plugin.cancel(id: _timerId);
    if (_completionScheduled) {
      _completionScheduled = false;
      final pending = await _plugin.pendingNotificationRequests();
      // Android removes the scheduled request after firing it. Don't alert
      // again if the user already saw (and possibly dismissed) the alert.
      if (!pending.any((request) => request.id == _timerCompletionId)) return;
      await _plugin.cancel(id: _timerCompletionId);
    }
    await _plugin.show(
      id: _timerCompletionId,
      title: alert.title,
      body: alert.body,
      notificationDetails: _timerAlertDetails,
    );
  });

  Future<void> clearTimerAlerts() => _queueTimer(() async {
    _lastTimer = null;
    _completionScheduled = false;
    await _plugin.cancel(id: _timerId);
    await _plugin.cancel(id: _timerCompletionId);
  });

  static const _timerAlertDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'flowpilot_timer_completion',
      'FlowPilot · Timer alerts',
      icon: 'ic_stat_timer',
      importance: Importance.high,
      priority: Priority.high,
      onlyAlertOnce: true,
    ),
  );

  Future<bool> _scheduleTimerCompletion(TimerAlert alert, DateTime at) async {
    Future<void> schedule(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: _timerCompletionId,
      title: alert.title,
      body: alert.body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _timerAlertDetails,
      androidScheduleMode: mode,
    );

    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (await android?.canScheduleExactNotifications() == true) {
        try {
          await schedule(AndroidScheduleMode.exactAllowWhileIdle);
          return true;
        } on PlatformException catch (error) {
          if (error.code != 'exact_alarms_not_permitted') rethrow;
        }
      }
      await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      return true;
    } catch (error) {
      debugPrint('Timer completion scheduling failed: $error');
      return false;
    }
  }

  Future<void> _queueTimer(Future<void> Function() operation) {
    if (!_initialized || !isAndroid) return Future<void>.value();
    return _timerOperations = _timerOperations.then((_) async {
      try {
        await operation();
      } catch (error) {
        debugPrint('Timer notification failed: $error');
      }
    });
  }

  Future<void> _requestPermissions() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('Permission request failed: $e');
    }
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      'flowpilot',
      'FlowPilot',
      channelDescription: 'Recordatorios, pomodoros y hábitos',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized || !await _enabled()) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
      );
    } catch (e) {
      debugPrint('Notification failed: $e');
    }
  }

  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    if (!_initialized || !await _enabled()) return;
    try {
      final when = tz.TZDateTime.from(at, tz.local);
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Scheduling failed: $e');
    }
  }

  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime dueDate,
  }) {
    final safeId = taskId.hashCode & 0x7fffffff;
    return schedule(
      id: safeId,
      title: 'FlowPilot · $title',
      body: 'Es hora de trabajar en esta tarea',
      at: dueDate,
    );
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Cancel failed: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('CancelAll failed: $e');
    }
  }

  Future<bool> _enabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('notifications_enabled') ?? true;
  }
}

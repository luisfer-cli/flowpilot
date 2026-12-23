import 'package:flutter/services.dart';

/// Synchronizes the small amount of data needed by native desktop/mobile
/// surfaces without giving those surfaces direct access to the SQLite file.
class WidgetBridge {
  static const _channel = MethodChannel('flowpilot/widgets');

  static Future<void> updateToday({
    required int completed,
    required int total,
    required List<String> taskTitles,
    required bool timerRunning,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateToday', {
        'completed': completed,
        'total': total,
        'tasks': taskTitles.take(4).toList(),
        'timerRunning': timerRunning,
      });
    } on MissingPluginException {
      // Desktop targets without a native widget use the in-app dashboard card.
    } on PlatformException {
      // A widget must never make the productivity app fail to load.
    }
  }

  static Future<void> configurePeriodicExport({
    required int days,
    String? databasePath,
  }) async {
    try {
      await _channel.invokeMethod<void>('configurePeriodicExport', {
        'days': days,
        'databasePath': databasePath,
      });
    } on MissingPluginException {
      // Non-Android targets use the in-process scheduler.
    } on PlatformException {
      // Keep settings usable when native scheduling is unavailable.
    }
  }
}

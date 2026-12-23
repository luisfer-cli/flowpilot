import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'widget_bridge.dart';
import '../../data/local/database.dart';

class PeriodicExportService {
  PeriodicExportService._();
  static final instance = PeriodicExportService._();

  Timer? _timer;
  bool _starting = false;
  bool _running = false;
  bool _checkedImmediately = false;
  int? _configuredDays;

  Future<void> start(FlowPilotDatabase database) async {
    if (_starting) return;
    _starting = true;
    try {
      final days =
          int.tryParse(
            await database.getSetting('periodic_export_days') ?? '',
          ) ??
          0;
      if (days != _configuredDays) {
        await WidgetBridge.configurePeriodicExport(
          days: days,
          databasePath: FlowPilotDatabase.databaseFilePath,
        );
        _configuredDays = days;
      }
      if (days <= 0) {
        _timer?.cancel();
        _timer = null;
        _checkedImmediately = false;
        return;
      }
      _timer ??= Timer.periodic(const Duration(minutes: 15), (_) {
        _exportIfDue(database);
      });
      if (!_checkedImmediately) {
        _checkedImmediately = true;
        _exportIfDue(database);
      }
    } on Object catch (error) {
      debugPrint('Could not start periodic exports: $error');
    } finally {
      _starting = false;
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _checkedImmediately = false;
    _configuredDays = 0;
    WidgetBridge.configurePeriodicExport(days: 0);
  }

  Future<void> _exportIfDue(FlowPilotDatabase database) async {
    if (_running) return;
    _running = true;
    try {
      final days =
          int.tryParse(
            await database.getSetting('periodic_export_days') ?? '',
          ) ??
          0;
      if (days <= 0) return;
      final last = DateTime.tryParse(
        await database.getSetting('periodic_export_last_at') ?? '',
      );
      if (last != null &&
          DateTime.now().difference(last) < Duration(days: days)) {
        return;
      }

      final root = await getApplicationSupportDirectory();
      final folder = Directory('${root.path}/flowpilot_exports');
      await folder.create(recursive: true);
      final stamp = DateTime.now().toIso8601String().substring(0, 10);
      final backupPath = '${folder.path}/flowpilot-backup-$stamp.json';
      await File(backupPath)
          .writeAsString(await database.exportCompleteBackup());

      final entries = await database.select(database.timeEntries).get();
      final csv = StringBuffer('start,end,minutes,category_id,task_id,note\n');
      for (final entry in entries) {
        csv.writeln(
          '${entry.start.toIso8601String()},'
          '${entry.end?.toIso8601String() ?? ''},'
          '${entry.durationMinutes ?? ''},'
          '"${_escape(entry.categoryId ?? '')}",'
          '"${_escape(entry.taskId ?? '')}",'
          '"${_escape(entry.note ?? '')}"',
        );
      }
      await File('${folder.path}/flowpilot-time-$stamp.csv')
          .writeAsString(csv.toString());
      await database.setSetting(
        'periodic_export_last_at',
        DateTime.now().toIso8601String(),
      );
    } on Object catch (error) {
      debugPrint('Periodic export failed: $error');
    } finally {
      _running = false;
    }
  }

  String _escape(String value) => value.replaceAll('"', '""');
}

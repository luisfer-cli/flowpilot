import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Areas,
    Goals,
    Projects,
    Milestones,
    TaskStatuses,
    Contexts,
    Categories,
    Tags,
    TaskTags,
    Tasks,
    RecurrenceRules,
    TimeBlocks,
    ScheduleTemplates,
    ScheduleTemplateBlocks,
    TimeEntries,
    ActivityCategories,
    CategoryTimeGoals,
    PomodoroSessions,
    Habits,
    HabitCompletions,
    Routines,
    RoutineCompletions,
    CalendarEvents,
    Reminders,
    Notes,
    Relations,
    EnergyLogs,
    AutomationRules,
    SettingsTable,
    JournalEntries,
  ],
)
class FlowPilotDatabase extends _$FlowPilotDatabase {
  static String? _databaseFilePath;

  FlowPilotDatabase(super.e);

  FlowPilotDatabase.overridden() : super(_openOverride());

  static String? get databaseFilePath => _databaseFilePath;

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(scheduleTemplates);
        await m.createTable(scheduleTemplateBlocks);
      }
      if (from < 3) {
        await m.addColumn(routines, routines.endTimeMinutes);
        await m.addColumn(routines, routines.categoryId);
        await customStatement('''
          INSERT OR IGNORE INTO categories (id, name)
          SELECT id, name FROM activity_categories
        ''');
        await customStatement('''
          UPDATE time_entries SET category_id = category_id
          WHERE category_id IS NOT NULL
        ''');
      }
      if (from < 4) {
        await m.addColumn(scheduleTemplates, scheduleTemplates.categoryId);
      }
      if (from < 5) {
        await customStatement('''
          UPDATE tasks
          SET status = 'Pendiente', is_archived = 1
          WHERE status = 'Cancelled'
        ''');
        await customStatement('''
          UPDATE tasks
          SET status = CASE
            WHEN status IN ('Next', 'In Progress') THEN 'En curso'
            WHEN status = 'Done' THEN 'Completada'
            ELSE 'Pendiente'
          END
          WHERE is_archived = 0
        ''');
        await customStatement('DELETE FROM task_statuses');
        await customStatement('''
          INSERT INTO task_statuses (name, order_index, color)
          VALUES ('Pendiente', 0, 0x9AA5B1),
                 ('En curso', 1, 0x9AA5B1),
                 ('Completada', 2, 0x9AA5B1)
        ''');
      }
      if (from < 6) {
        await m.createTable(routineCompletions);
      }
      if (from < 7) {
        await m.createTable(categoryTimeGoals);
      }
      if (from < 8) {
        await m.addColumn(goals, goals.categoryId);
        await m.addColumn(goals, goals.period);
      }
      if (from < 9) {
        await m.addColumn(categories, categories.icon);
      }
    },
  );

  static LazyDatabase _openOverride() {
    return LazyDatabase(() async {
      Directory dbFolder;
      try {
        dbFolder = await getApplicationDocumentsDirectory();
      } on Object {
        // Some Linux sessions (containers, minimal WMs, or missing XDG user
        // dirs) do not provide a documents directory. Keep the app usable by
        // falling back to a private folder in the user's home directory.
        final home = Platform.environment['HOME'];
        dbFolder = Directory(
          p.join(home ?? Directory.systemTemp.path, '.flowpilot'),
        );
        await dbFolder.create(recursive: true);
      }
      final file = File(p.join(dbFolder.path, 'flowpilot.sqlite'));
      _databaseFilePath = file.path;
      return NativeDatabase.createInBackground(file);
    });
  }

  Future<int> setSetting(String key, String? value) {
    return (into(settingsTable).insertOnConflictUpdate(
      SettingsTableCompanion.insert(key: key, value: Value(value)),
    ));
  }

  Future<String?> getSetting(String key) async {
    final row = await (select(
      settingsTable,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<Map<String, String?>> allSettings() async {
    final rows = await select(settingsTable).get();
    return {for (final r in rows) r.key: r.value};
  }

  /// Exports every user table, not just the task-related repositories.
  /// Keeping this at the database boundary makes new backup consumers unable
  /// to accidentally omit a feature's data.
  Future<String> exportCompleteBackup() async {
    final tables = _backupTables;
    final data = <String, Object?>{
      'format': 'flowpilot-database-backup-v2',
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': <String, Object?>{},
    };
    final output = data['tables']! as Map<String, Object?>;
    for (final table in tables) {
      final rows = await customSelect('SELECT * FROM "$table"').get();
      output[table] = rows.map((row) => row.data).toList();
    }
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Restores a v2 backup atomically. Existing rows are replaced so the
  /// result is an exact local snapshot rather than a partial merge.
  Future<void> restoreCompleteBackup(String source) async {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, Object?> ||
        decoded['format'] != 'flowpilot-database-backup-v2' ||
        decoded['tables'] is! Map) {
      throw const FormatException('Formato de backup no compatible');
    }
    final tables = decoded['tables']! as Map;
    await transaction(() async {
      for (final table in _backupTables.reversed) {
        await customStatement('DELETE FROM "$table"');
      }
      for (final table in _backupTables) {
        final rows = tables[table];
        if (rows is! List) continue;
        for (final row in rows.whereType<Map>()) {
          final values = <String, Object?>{
            for (final entry in row.entries) entry.key.toString(): entry.value,
          };
          if (values.isEmpty) continue;
          final columns = values.keys
              .where(
                (column) =>
                    RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$').hasMatch(column),
              )
              .toList();
          if (columns.isEmpty) continue;
          final placeholders = List.filled(columns.length, '?').join(', ');
          await customStatement(
            'INSERT OR REPLACE INTO "$table" '
            '(${columns.map((column) => '"$column"').join(', ')}) '
            'VALUES ($placeholders)',
            [for (final column in columns) values[column]],
          );
        }
      }
    });
  }

  static const _backupTables = <String>[
    'areas',
    'goals',
    'projects',
    'milestones',
    'task_statuses',
    'contexts',
    'categories',
    'tags',
    'task_tags',
    'tasks',
    'recurrence_rules',
    'time_blocks',
    'schedule_templates',
    'schedule_template_blocks',
    'time_entries',
    'activity_categories',
    'category_time_goals',
    'pomodoro_sessions',
    'habits',
    'habit_completions',
    'routines',
    'routine_completions',
    'calendar_events',
    'reminders',
    'notes',
    'relations',
    'energy_logs',
    'automation_rules',
    'settings_table',
    'journal_entries',
  ];
}

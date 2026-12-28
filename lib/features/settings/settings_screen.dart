import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/services/periodic_export_service.dart';
import '../../core/utils/time_utils.dart';
import '../../core/constants.dart';
import '../../data/local/database.dart';
import '../../shared/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'settings_service.dart';

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => SettingsService(),
);

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>(
      (ref) => AppSettingsNotifier(ref.watch(settingsServiceProvider)),
    );

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier(this._service) : super(const AppSettings()) {
    _load();
  }

  final SettingsService _service;

  Future<void> _load() async {
    state = await _service.getAppSettings();
  }

  Future<void> update(AppSettings Function(AppSettings) change) async {
    state = change(state);
    await _service.setAppSettings(state);
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRouter.stats);
            }
          },
        ),
        title: Text(l10n.settings),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(l10n.appearance),
          const SizedBox(height: 6),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: const Icon(Icons.brightness_auto_outlined),
                      label: Text(l10n.themeSystem),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: const Icon(Icons.light_mode_outlined),
                      label: Text(l10n.themeLight),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: const Icon(Icons.dark_mode_outlined),
                      label: Text(l10n.themeDark),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => ref
                      .read(appSettingsProvider.notifier)
                      .update(
                        (current) => current.copyWith(themeMode: s.first),
                      ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(l10n.languageAndFormat),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: [
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: settings.languageCode,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.language),
                        items: [
                          DropdownMenuItem(
                            value: 'es',
                            child: Text(l10n.spanish),
                          ),
                          DropdownMenuItem(
                            value: 'en',
                            child: Text(l10n.english),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          ref
                              .read(appSettingsProvider.notifier)
                              .update(
                                (current) =>
                                    current.copyWith(languageCode: value),
                              );
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<DateFormatPreference>(
                        initialValue: settings.dateFormat,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.dateFormat),
                        items: [
                          DropdownMenuItem(
                            value: DateFormatPreference.locale,
                            child: Text(l10n.accordingToLanguage),
                          ),
                          DropdownMenuItem(
                            value: DateFormatPreference.dayMonthYear,
                            child: Text('DD/MM/YYYY'),
                          ),
                          DropdownMenuItem(
                            value: DateFormatPreference.monthDayYear,
                            child: Text('MM/DD/YYYY'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          ref
                              .read(appSettingsProvider.notifier)
                              .update(
                                (current) =>
                                    current.copyWith(dateFormat: value),
                              );
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<HourFormatPreference>(
                        initialValue: settings.hourFormat,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.hourFormat),
                        items: [
                          DropdownMenuItem(
                            value: HourFormatPreference.locale,
                            child: Text(l10n.accordingToLanguage),
                          ),
                          DropdownMenuItem(
                            value: HourFormatPreference.h24,
                            child: Text('24 horas'),
                          ),
                          DropdownMenuItem(
                            value: HourFormatPreference.h12,
                            child: Text('12 horas'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          ref
                              .read(appSettingsProvider.notifier)
                              .update(
                                (current) =>
                                    current.copyWith(hourFormat: value),
                              );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  title: Text(l10n.weekStartsMonday),
                  value: settings.weekStartsMonday,
                  onChanged: (value) => ref
                      .read(appSettingsProvider.notifier)
                      .update(
                        (current) => current.copyWith(weekStartsMonday: value),
                      ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Notificaciones'),
                  subtitle: const Text('Pomodoros y recordatorios'),
                  value: settings.notificationsEnabled,
                  onChanged: (value) => ref
                      .read(appSettingsProvider.notifier)
                      .update(
                        (current) =>
                            current.copyWith(notificationsEnabled: value),
                      ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.density_medium_rounded),
                  title: const Text('Modo compacto'),
                  subtitle: const Text(
                    'Reduce espacios para ver más contenido',
                  ),
                  value: settings.compactMode,
                  onChanged: (value) => ref
                      .read(appSettingsProvider.notifier)
                      .update(
                        (current) => current.copyWith(compactMode: value),
                      ),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Color de acento'),
                  subtitle: Text(_accentLabel(settings.accentColor)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final accent in AppAccentColor.values)
                        Semantics(
                          label: 'Color ${_accentLabel(accent)}',
                          selected: settings.accentColor == accent,
                          button: true,
                          child: InkWell(
                            onTap: () => ref
                                .read(appSettingsProvider.notifier)
                                .update(
                                  (current) =>
                                      current.copyWith(accentColor: accent),
                                ),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: accent.color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: settings.accentColor == accent
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: settings.accentColor == accent
                                  ? Icon(
                                      Icons.check,
                                      size: 19,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(l10n.about),
          const SizedBox(height: 6),
          Card(
            child: ListTile(
              leading: const Icon(Icons.apps),
              title: const Text('FlowPilot'),
              subtitle: const Text(
                'Planificación y productividad personal · v1.0',
              ),
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(l10n.data),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file),
                  title: const Text('Exportar tareas (JSON)'),
                  onTap: () => _exportTasks(context, ref),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.table_chart),
                  title: const Text('Exportar CSV'),
                  onTap: () => _exportCsv(context, ref),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.notes),
                  title: const Text('Exportar Markdown'),
                  onTap: () => _exportMarkdown(context, ref),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.event),
                  title: const Text('Exportar calendario (ICS)'),
                  onTap: () => _exportIcs(context, ref),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.archive_outlined),
                  title: const Text('Backup completo (JSON)'),
                  onTap: () => _exportBackup(context, ref),
                ),
                const Divider(indent: 16, endIndent: 16),
                FutureBuilder<String?>(
                  future: ref
                      .read(databaseProvider)
                      .getSetting('periodic_export_days'),
                  builder: (context, snapshot) {
                    final days = int.tryParse(snapshot.data ?? '') ?? 0;
                    return ListTile(
                      leading: const Icon(Icons.autorenew),
                      title: const Text('Exportación automática'),
                      subtitle: const Text(
                        'Guarda un backup JSON y registros CSV mientras FlowPilot está abierto',
                      ),
                      trailing: DropdownButton<int>(
                        value: days,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('No')),
                          DropdownMenuItem(value: 7, child: Text('7 días')),
                          DropdownMenuItem(value: 30, child: Text('30 días')),
                        ],
                        onChanged:
                            snapshot.connectionState != ConnectionState.done
                            ? null
                            : (value) async {
                                if (value == null) return;
                                await ref
                                    .read(databaseProvider)
                                    .setSetting(
                                      'periodic_export_days',
                                      value.toString(),
                                    );
                                if (value == 0) {
                                  PeriodicExportService.instance.stop();
                                  await ref
                                      .read(databaseProvider)
                                      .setSetting(
                                        'periodic_export_last_at',
                                        null,
                                      );
                                } else {
                                  await PeriodicExportService.instance.start(
                                    ref.read(databaseProvider),
                                  );
                                }
                                if (context.mounted) setState(() {});
                              },
                      ),
                    );
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: const Text('Restaurar tareas desde backup'),
                  subtitle: const Text(
                    'Añade las tareas del archivo sin borrar las actuales',
                  ),
                  onTap: () => _importBackup(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 96),
        ],
      ),
    );
  }

  String _accentLabel(AppAccentColor accent) => switch (accent) {
    AppAccentColor.teal => 'Verde azulado',
    AppAccentColor.blue => 'Azul',
    AppAccentColor.violet => 'Violeta',
    AppAccentColor.orange => 'Naranja',
    AppAccentColor.rose => 'Rosa',
  };

  Future<void> _exportTasks(BuildContext context, WidgetRef ref) async {
    final tasks = await ref.read(taskRepositoryProvider).watchAll().first;
    final projects = await ref.read(projectRepositoryProvider).watchAll().first;
    final projectNames = {for (final p in projects) p.id: p.name};
    final json = _tasksToJson(tasks, projectNames);
    final file = XFile.fromData(
      Uint8List.fromList(_utf8(json)),
      mimeType: 'application/json',
      name:
          'flowpilot-export-${DateTime.now().toIso8601String().substring(0, 10)}.json',
    );
    await SharePlus.instance.share(ShareParams(files: [file]));
  }

  Future<void> _shareText(String content, String ext, String mime) async {
    final file = XFile.fromData(
      Uint8List.fromList(_utf8(content)),
      mimeType: mime,
      name:
          'flowpilot-${DateTime.now().toIso8601String().substring(0, 10)}.$ext',
    );
    await SharePlus.instance.share(ShareParams(files: [file]));
  }

  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    final tasks = await ref.read(taskRepositoryProvider).watchAll().first;
    final buffer = StringBuffer(
      'id,title,status,priority,estimated,actual,due\n',
    );
    for (final t in tasks) {
      buffer.write(
        '${t.id},${_escCsv(t.title)},${t.status},${t.priority},'
        '${t.estimatedMinutes ?? 0},${t.actualMinutes},${t.dueDate ?? ''}\n',
      );
    }
    await _shareText(buffer.toString(), 'csv', 'text/csv');
  }

  Future<void> _exportMarkdown(BuildContext context, WidgetRef ref) async {
    final tasks = await ref.read(taskRepositoryProvider).watchAll().first;
    final buffer = StringBuffer('# FlowPilot - Tareas\n\n');
    for (final t in tasks) {
      buffer.write(
        '- [${t.status == kStatusCompleted ? 'x' : ' '}] **${t.title}**',
      );
      if (t.dueDate != null) buffer.write(' (vence ${formatDate(t.dueDate!)})');
      buffer.write('\n');
    }
    await _shareText(buffer.toString(), 'md', 'text/markdown');
  }

  Future<void> _exportIcs(BuildContext context, WidgetRef ref) async {
    final tasks = await ref.read(taskRepositoryProvider).watchAll().first;
    final buffer = StringBuffer('BEGIN:VCALENDAR\nVERSION:2.0\n');
    for (final t in tasks) {
      final due = t.dueDate;
      if (due == null) continue;
      buffer.write('BEGIN:VEVENT\n');
      buffer.write('UID:${t.id}\n');
      buffer.write('SUMMARY:${_escIcs(t.title)}\n');
      final stamp = _icsDate(due);
      buffer.write('DTSTART:$stamp\nDTEND:$stamp\n');
      buffer.write('END:VEVENT\n');
    }
    buffer.write('END:VCALENDAR');
    await _shareText(buffer.toString(), 'ics', 'text/calendar');
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final json = await ref.read(databaseProvider).exportCompleteBackup();
    await _shareText(json, 'json', 'application/json');
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      await ref
          .read(databaseProvider)
          .restoreCompleteBackup(utf8.decode(bytes));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup completo restaurado')),
        );
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El archivo no es un backup válido')),
        );
      }
    }
  }

  String _escCsv(String s) =>
      s.contains(',') || s.contains('"') ? '"${s.replaceAll('"', '""')}"' : s;

  String _escIcs(String s) => s.replaceAll('\n', ' ').replaceAll(',', '\\,');

  String _icsDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}${d.month.toString().padLeft(2, '0')}'
      '${d.day.toString().padLeft(2, '0')}T${d.hour.toString().padLeft(2, '0')}'
      '${d.minute.toString().padLeft(2, '0')}00';

  String _tasksToJson(List<Task> tasks, Map<String, String> projectNames) {
    final buffer = StringBuffer('[\n');
    for (var i = 0; i < tasks.length; i++) {
      final t = tasks[i];
      buffer.write('  {');
      buffer.write('"id":"${t.id}","title":"${_esc(t.title)}"');
      buffer.write(',"status":"${t.status}"');
      buffer.write(',"priority":${t.priority}');
      buffer.write(',"project":"${_esc(projectNames[t.projectId] ?? '')}"');
      buffer.write(',"estimatedMinutes":${t.estimatedMinutes ?? 0}');
      buffer.write(',"actualMinutes":${t.actualMinutes}');
      buffer.write(',"dueDate":"${t.dueDate?.toIso8601String() ?? ''}"');
      buffer.write('}');
      if (i < tasks.length - 1) buffer.write(',');
      buffer.write('\n');
    }
    buffer.write(']');
    return buffer.toString();
  }

  String _esc(String s) => s.replaceAll('"', '\\"');

  List<int> _utf8(String s) => utf8.encode(s);
}

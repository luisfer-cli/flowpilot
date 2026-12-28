// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FlowPilot';

  @override
  String get tasks => 'Tasks';

  @override
  String get agenda => 'Calendar';

  @override
  String get pomodoro => 'Pomodoro';

  @override
  String get routines => 'Routines';

  @override
  String get reports => 'Reports';

  @override
  String get settings => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get languageAndFormat => 'Language and format';

  @override
  String get language => 'Language';

  @override
  String get spanish => 'Spanish';

  @override
  String get english => 'English';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get dateFormat => 'Date format';

  @override
  String get hourFormat => 'Time format';

  @override
  String get accordingToLanguage => 'Based on language';

  @override
  String get weekStartsMonday => 'Week starts on Monday';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get about => 'About';

  @override
  String get data => 'Data';

  @override
  String get aiOpenRouter => 'AI · OpenRouter';

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get agendaCalendarTab => 'Calendar';

  @override
  String get agendaSchedulesTab => 'Schedules';

  @override
  String get dashboardNextEvent => 'Next on your calendar';

  @override
  String get dashboardEventInProgress => 'Event in progress';

  @override
  String get dashboardNextTask => 'Next task';

  @override
  String get dashboardTaskInProgress => 'Task in progress';

  @override
  String get dashboardNoTasks => 'You have no tasks planned for today.';

  @override
  String get dashboardAddTask => 'Add a task';

  @override
  String get dashboardLoadingTasks => 'Loading today’s tasks…';

  @override
  String get dashboardTasksLoadFailed => 'Couldn’t load today’s tasks.';

  @override
  String get dashboardProgress => 'Today’s progress';

  @override
  String dashboardTasksCompleted(int completed, int total) {
    return '$completed of $total tasks completed';
  }

  @override
  String get retry => 'Retry';
}

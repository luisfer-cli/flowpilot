// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'FlowPilot';

  @override
  String get tasks => 'Tareas';

  @override
  String get agenda => 'Agenda';

  @override
  String get pomodoro => 'Pomodoro';

  @override
  String get routines => 'Rutinas';

  @override
  String get reports => 'Reportes';

  @override
  String get settings => 'Configuración';

  @override
  String get appearance => 'Apariencia';

  @override
  String get languageAndFormat => 'Idioma y formato';

  @override
  String get language => 'Idioma';

  @override
  String get spanish => 'Español';

  @override
  String get english => 'English';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get dateFormat => 'Formato de fecha';

  @override
  String get hourFormat => 'Formato de hora';

  @override
  String get accordingToLanguage => 'Según idioma';

  @override
  String get weekStartsMonday => 'La semana comienza en lunes';

  @override
  String get save => 'Guardar';

  @override
  String get close => 'Cerrar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get about => 'Acerca de';

  @override
  String get data => 'Datos';

  @override
  String get aiOpenRouter => 'IA · OpenRouter';

  @override
  String get settingsSaved => 'Ajustes guardados';

  @override
  String get agendaCalendarTab => 'Calendario';

  @override
  String get agendaSchedulesTab => 'Horarios';

  @override
  String get dashboardNextEvent => 'Próximo en tu agenda';

  @override
  String get dashboardEventInProgress => 'Evento en curso';

  @override
  String get dashboardNextTask => 'Siguiente tarea';

  @override
  String get dashboardTaskInProgress => 'Tarea en curso';

  @override
  String get dashboardNoTasks => 'No tienes tareas previstas para hoy.';

  @override
  String get dashboardAddTask => 'Añadir una tarea';

  @override
  String get dashboardLoadingTasks => 'Cargando las tareas de hoy…';

  @override
  String get dashboardTasksLoadFailed =>
      'No se pudieron cargar las tareas de hoy.';

  @override
  String get dashboardProgress => 'Progreso de hoy';

  @override
  String dashboardTasksCompleted(int completed, int total) {
    return '$completed de $total tareas completadas';
  }

  @override
  String get retry => 'Reintentar';
}

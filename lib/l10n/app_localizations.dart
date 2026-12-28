import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'FlowPilot'**
  String get appTitle;

  /// No description provided for @tasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas'**
  String get tasks;

  /// No description provided for @agenda.
  ///
  /// In es, this message translates to:
  /// **'Agenda'**
  String get agenda;

  /// No description provided for @pomodoro.
  ///
  /// In es, this message translates to:
  /// **'Pomodoro'**
  String get pomodoro;

  /// No description provided for @routines.
  ///
  /// In es, this message translates to:
  /// **'Rutinas'**
  String get routines;

  /// No description provided for @reports.
  ///
  /// In es, this message translates to:
  /// **'Reportes'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get appearance;

  /// No description provided for @languageAndFormat.
  ///
  /// In es, this message translates to:
  /// **'Idioma y formato'**
  String get languageAndFormat;

  /// No description provided for @language.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @spanish.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get spanish;

  /// No description provided for @english.
  ///
  /// In es, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @dateFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de fecha'**
  String get dateFormat;

  /// No description provided for @hourFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de hora'**
  String get hourFormat;

  /// No description provided for @accordingToLanguage.
  ///
  /// In es, this message translates to:
  /// **'Según idioma'**
  String get accordingToLanguage;

  /// No description provided for @weekStartsMonday.
  ///
  /// In es, this message translates to:
  /// **'La semana comienza en lunes'**
  String get weekStartsMonday;

  /// No description provided for @save.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// No description provided for @close.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @about.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get about;

  /// No description provided for @data.
  ///
  /// In es, this message translates to:
  /// **'Datos'**
  String get data;

  /// No description provided for @aiOpenRouter.
  ///
  /// In es, this message translates to:
  /// **'IA · OpenRouter'**
  String get aiOpenRouter;

  /// No description provided for @settingsSaved.
  ///
  /// In es, this message translates to:
  /// **'Ajustes guardados'**
  String get settingsSaved;

  /// No description provided for @agendaCalendarTab.
  ///
  /// In es, this message translates to:
  /// **'Calendario'**
  String get agendaCalendarTab;

  /// No description provided for @agendaSchedulesTab.
  ///
  /// In es, this message translates to:
  /// **'Horarios'**
  String get agendaSchedulesTab;

  /// No description provided for @dashboardNextEvent.
  ///
  /// In es, this message translates to:
  /// **'Próximo en tu agenda'**
  String get dashboardNextEvent;

  /// No description provided for @dashboardEventInProgress.
  ///
  /// In es, this message translates to:
  /// **'Evento en curso'**
  String get dashboardEventInProgress;

  /// No description provided for @dashboardNextTask.
  ///
  /// In es, this message translates to:
  /// **'Siguiente tarea'**
  String get dashboardNextTask;

  /// No description provided for @dashboardTaskInProgress.
  ///
  /// In es, this message translates to:
  /// **'Tarea en curso'**
  String get dashboardTaskInProgress;

  /// No description provided for @dashboardNoTasks.
  ///
  /// In es, this message translates to:
  /// **'No tienes tareas previstas para hoy.'**
  String get dashboardNoTasks;

  /// No description provided for @dashboardAddTask.
  ///
  /// In es, this message translates to:
  /// **'Añadir una tarea'**
  String get dashboardAddTask;

  /// No description provided for @dashboardLoadingTasks.
  ///
  /// In es, this message translates to:
  /// **'Cargando las tareas de hoy…'**
  String get dashboardLoadingTasks;

  /// No description provided for @dashboardTasksLoadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las tareas de hoy.'**
  String get dashboardTasksLoadFailed;

  /// No description provided for @dashboardProgress.
  ///
  /// In es, this message translates to:
  /// **'Progreso de hoy'**
  String get dashboardProgress;

  /// No description provided for @dashboardTasksCompleted.
  ///
  /// In es, this message translates to:
  /// **'{completed} de {total} tareas completadas'**
  String dashboardTasksCompleted(int completed, int total);

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

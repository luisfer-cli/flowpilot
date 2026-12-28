import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../features/settings/settings_screen.dart' show appSettingsProvider;
import '../features/focus/pomodoro/pomodoro_timer.dart';
import '../features/focus/timer_notifications.dart';
import '../core/services/notifications_service.dart';
import '../l10n/app_localizations.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';
import '../core/utils/time_utils.dart';
import '../core/services/periodic_export_service.dart';

class FlowPilotApp extends ConsumerStatefulWidget {
  const FlowPilotApp({super.key});

  @override
  ConsumerState<FlowPilotApp> createState() => _FlowPilotAppState();
}

class _FlowPilotAppState extends ConsumerState<FlowPilotApp> {
  late final router = AppRouter.router();
  static const _widgetChannel = MethodChannel('flowpilot/widgets');
  bool _appReady = false;
  String? _queuedWidgetAction;

  @override
  void initState() {
    super.initState();
    _widgetChannel.setMethodCallHandler((call) async {
      if (call.method != 'widgetAction' || call.arguments is! String) return;
      final action = call.arguments as String;
      if (_appReady) {
        await _runWidgetAction(action);
      } else {
        _queuedWidgetAction = action;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    configureTimeFormatting(
      languageCode: settings.languageCode,
      dateFormat: settings.dateFormat.name,
      hourFormat: settings.hourFormat.name,
      weekStartsMonday: settings.weekStartsMonday,
    );
    final seed = ref.watch(seedProvider);
    if (NotificationsService.instance.timerControlsAvailable && seed.hasValue) {
      ref.watch(timerNotificationsProvider);
    }

    return MaterialApp.router(
      title: 'FlowPilot',
      debugShowCheckedModeBanner: false,
      locale: Locale(settings.languageCode),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light(
        compact: settings.compactMode,
        seedColor: settings.accentColor.color,
      ),
      darkTheme: AppTheme.dark(
        compact: settings.compactMode,
        seedColor: settings.accentColor.color,
      ),
      themeMode: settings.themeMode,
      routerConfig: router,
      builder: (context, child) {
        return seed.when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (e, _) =>
              Scaffold(body: Center(child: Text('Error inicializando: $e'))),
          data: (_) {
            PeriodicExportService.instance.start(ref.read(databaseProvider));
            if (!_appReady) {
              _appReady = true;
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (!mounted) return;
                String? action = _queuedWidgetAction;
                if (action == null) {
                  try {
                    action = await _widgetChannel.invokeMethod<String>(
                      'consumeWidgetAction',
                    );
                  } on MissingPluginException {
                    // Native widget actions only exist on Android.
                  } on PlatformException {
                    // The application remains usable without the widget bridge.
                  }
                }
                _queuedWidgetAction = null;
                if (action != null) await _runWidgetAction(action);
              });
            }
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }

  Future<void> _runWidgetAction(String action) async {
    if (!mounted) return;
    final controller = ref.read(pomodoroControllerProvider.notifier);
    final repository = ref.read(timeEntryRepositoryProvider);
    final running = await repository.watchRunning().first;
    if (!mounted) return;
    if (action == 'start') {
      if (running != null || controller.isRunning) return;
      controller.setMode(FocusMode.free);
      controller.setTask(null);
      controller.setCategory(null);
      controller.start();
    } else if (action == 'stop' && running != null) {
      if (controller.isRunning) {
        await controller.stop();
      } else {
        await repository.stopTimer(running.id);
      }
    }
  }
}

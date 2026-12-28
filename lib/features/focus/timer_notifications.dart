import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/services/notifications_service.dart';
import '../settings/settings_screen.dart' show appSettingsProvider;
import 'pomodoro/pomodoro_timer.dart';

/// Lives with the application, including when neither timer tab is visible.
final timerNotificationsProvider = Provider<void>((ref) {
  final notifications = NotificationsService.instance;
  final controller = ref.read(pomodoroControllerProvider.notifier);

  String label(String es, String en) =>
      ref.read(appSettingsProvider).languageCode == 'en' ? en : es;

  TimerAlert completion(FocusMode mode, PomodoroPhase phase) {
    if (phase != PomodoroPhase.focus) {
      return (
        title: label('Descanso terminado', 'Break complete'),
        body: label(
          'Puedes iniciar otra sesión de foco.',
          'You can start another focus session.',
        ),
      );
    }
    return (
      title: mode == FocusMode.pomodoro
          ? label('Pomodoro completado', 'Pomodoro complete')
          : label('Sesión de foco completada', 'Focus session complete'),
      body: label('Es hora de descansar.', 'Time for a break.'),
    );
  }

  void sync() {
    if (!ref.read(appSettingsProvider).notificationsEnabled) {
      unawaited(notifications.clearTimerAlerts());
      return;
    }
    final state = ref.read(pomodoroControllerProvider);
    final run = state.run;
    if (run != null) {
      final inFocus = state.phase == PomodoroPhase.focus;
      final title = inFocus
          ? switch (state.mode) {
              FocusMode.pomodoro => 'Pomodoro',
              FocusMode.free => label('Registro de tiempo', 'Time tracking'),
              FocusMode.deepWork => label('Trabajo profundo', 'Deep work'),
              FocusMode.flowmodoro => 'Flowmodoro',
            }
          : label('Descanso', 'Break');
      final deadline = state.isRunning ? run.deadline : null;
      unawaited(
        notifications.updateTimer((
          payload: 'focus:${run.id}',
          title: title,
          body: state.isRunning
              ? label('En curso', 'In progress')
              : label('En pausa', 'Paused'),
          toggleLabel: state.isRunning
              ? label('Pausar', 'Pause')
              : label('Reanudar', 'Resume'),
          toggleAction: state.isRunning ? 'pause' : 'resume',
          stopLabel: state.mode == FocusMode.flowmodoro && inFocus
              ? label('Terminar foco', 'End focus')
              : label('Detener', 'Stop'),
          clock: state.isRunning ? deadline ?? run.startedAt : null,
          deadline: deadline,
          completion: deadline == null
              ? null
              : completion(state.mode, state.phase),
        )),
      );
      return;
    }

    // A tracking entry may outlive the in-memory focus controller.
    final entry = ref.read(runningTimeEntryProvider).valueOrNull;
    unawaited(
      notifications.updateTimer(
        entry == null
            ? null
            : (
                payload: 'entry:${entry.id}',
                title: label('Registro de tiempo', 'Time tracking'),
                body: label('En curso', 'In progress'),
                toggleLabel: null,
                toggleAction: null,
                stopLabel: label('Detener', 'Stop'),
                clock: entry.start,
                deadline: null,
                completion: null,
              ),
      ),
    );
  }

  Future<void> handleAction(NotificationResponse response) async {
    if (!ref.read(appSettingsProvider).notificationsEnabled) return;
    final state = ref.read(pomodoroControllerProvider);
    final run = state.run;
    if (run != null && response.payload == 'focus:${run.id}') {
      switch (response.actionId) {
        case 'pause':
          if (state.isRunning) controller.pause();
        case 'resume':
          if (!state.isRunning) controller.resume();
        case 'stop':
          await controller.stop();
      }
    } else if (run == null && response.actionId == 'stop') {
      final repository = ref.read(timeEntryRepositoryProvider);
      final entry = await repository.watchRunning().first;
      if (entry != null &&
          response.payload == 'entry:${entry.id}' &&
          ref.read(pomodoroControllerProvider).run == null) {
        await repository.stopTimer(entry.id);
      }
    }
  }

  controller.onPhaseComplete = (phase) {
    if (ref.read(appSettingsProvider).notificationsEnabled) {
      final mode = ref.read(pomodoroControllerProvider).mode;
      unawaited(notifications.completeTimer(completion(mode, phase)));
    }
  };
  ref.listen(
    pomodoroControllerProvider.select(
      (state) => (state.run, state.isRunning, state.phase, state.mode),
    ),
    (_, _) => sync(),
  );
  ref.listen(runningTimeEntryProvider, (_, _) => sync());
  ref.listen(
    appSettingsProvider.select(
      (settings) => (settings.notificationsEnabled, settings.languageCode),
    ),
    (_, _) => sync(),
  );
  final lifecycle = AppLifecycleListener(onResume: controller.refreshClock);
  final actions = notifications.timerActions.listen(handleAction);
  ref.onDispose(() {
    lifecycle.dispose();
    unawaited(actions.cancel());
  });
  final pending = notifications.takePendingTimerAction();
  if (pending != null) unawaited(handleAction(pending));
  sync();
});

import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/providers.dart';
import '../../../core/services/notifications_service.dart';
import '../../../core/utils/id.dart';
import '../../../data/local/database.dart';
import '../../../data/repositories/pomodoro_repository.dart';
import '../../../data/repositories/time_entry_repository.dart';

enum FocusMode { free, pomodoro, deepWork, flowmodoro }

extension FocusModeX on FocusMode {
  bool get isTimed => this == FocusMode.pomodoro || this == FocusMode.deepWork;
}

int flowmodoroBreakMinutes(Duration work) =>
    (work.inSeconds * 0.2 / 60).ceil().clamp(1, 60);

enum PomodoroPhase { focus, shortBreak, longBreak }

typedef FocusTimerRun = ({String id, DateTime startedAt, DateTime? deadline});

class PomodoroConfig {
  const PomodoroConfig({
    this.focusMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 20,
    this.cyclesBeforeLongBreak = 4,
  });

  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int cyclesBeforeLongBreak;

  static const _focusKey = 'pomo_focus';
  static const _shortKey = 'pomo_short';
  static const _longKey = 'pomo_long';
  static const _cyclesKey = 'pomo_cycles';

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_focusKey, focusMinutes);
    await prefs.setInt(_shortKey, shortBreakMinutes);
    await prefs.setInt(_longKey, longBreakMinutes);
    await prefs.setInt(_cyclesKey, cyclesBeforeLongBreak);
  }

  static Future<PomodoroConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    return PomodoroConfig(
      focusMinutes: prefs.getInt(_focusKey) ?? 25,
      shortBreakMinutes: prefs.getInt(_shortKey) ?? 5,
      longBreakMinutes: prefs.getInt(_longKey) ?? 20,
      cyclesBeforeLongBreak: prefs.getInt(_cyclesKey) ?? 4,
    );
  }

  String get label => '$focusMinutes/$shortBreakMinutes';
}

class PomodoroState {
  const PomodoroState({
    this.phase = PomodoroPhase.focus,
    this.timeLeftSeconds = 25 * 60,
    this.isRunning = false,
    this.cycleCount = 0,
    this.taskId,
    this.categoryId,
    this.mode = FocusMode.pomodoro,
    this.elapsedSeconds = 0,
    this.phaseTotalSeconds = 25 * 60,
    this.run,
  });

  final PomodoroPhase phase;
  final int timeLeftSeconds;
  final bool isRunning;
  final int cycleCount;
  final String? taskId;
  final String? categoryId;
  final FocusMode mode;
  final int elapsedSeconds;
  final int phaseTotalSeconds;
  final FocusTimerRun? run;

  int get totalSeconds => phaseTotalSeconds;

  PomodoroState copyWith({
    PomodoroPhase? phase,
    int? timeLeftSeconds,
    bool? isRunning,
    int? cycleCount,
    String? taskId,
    bool clearTask = false,
    String? categoryId,
    bool clearCategory = false,
    FocusMode? mode,
    int? elapsedSeconds,
    int? phaseTotalSeconds,
    FocusTimerRun? run,
    bool clearRun = false,
  }) {
    return PomodoroState(
      phase: phase ?? this.phase,
      timeLeftSeconds: timeLeftSeconds ?? this.timeLeftSeconds,
      isRunning: isRunning ?? this.isRunning,
      cycleCount: cycleCount ?? this.cycleCount,
      taskId: clearTask ? null : (taskId ?? this.taskId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      mode: mode ?? this.mode,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      phaseTotalSeconds: phaseTotalSeconds ?? this.phaseTotalSeconds,
      run: clearRun ? null : run ?? this.run,
    );
  }
}

class PomodoroController extends StateNotifier<PomodoroState> {
  PomodoroController({
    required this.repo,
    this.timeRepo,
    this.now = DateTime.now,
  }) : super(const PomodoroState()) {
    _loadConfig();
  }

  final PomodoroRepository repo;
  final TimeEntryRepository? timeRepo;
  final DateTime Function() now;
  Timer? _ticker;
  PomodoroConfig _config = const PomodoroConfig();
  String? _sessionId;
  DateTime? _sessionStart;
  Future<String>? _trackerEntry;
  Future<void> _trackerClosed = Future<void>.value();
  String? _entryNote;

  /// Optional callback fired when a phase completes (focus or break).
  void Function(PomodoroPhase completed)? onPhaseComplete;

  PomodoroConfig get config => _config;
  bool get isRunning => state.isRunning;

  Future<void> _loadConfig() async {
    _config = await PomodoroConfig.load();
    _refreshIdleDuration();
  }

  Future<void> updateConfig(PomodoroConfig config) async {
    _config = config;
    _refreshIdleDuration();
    await config.save();
  }

  void _refreshIdleDuration() {
    if (!mounted || state.run != null) return;
    final seconds = _phaseSeconds(state.phase);
    state = state.copyWith(
      timeLeftSeconds: seconds,
      phaseTotalSeconds: seconds,
    );
  }

  void setTask(String? taskId) {
    state = state.copyWith(taskId: taskId, clearTask: taskId == null);
  }

  void setMode(FocusMode mode) {
    if (state.isRunning || state.mode == mode) return;
    _sessionId = null;
    _sessionStart = null;
    state = state.copyWith(
      mode: mode,
      phase: PomodoroPhase.focus,
      timeLeftSeconds: _config.focusMinutes * 60,
      elapsedSeconds: 0,
      phaseTotalSeconds: mode.isTimed ? _config.focusMinutes * 60 : 0,
      clearRun: true,
    );
  }

  void setCategory(String? categoryId) {
    state = state.copyWith(
      categoryId: categoryId,
      clearCategory: categoryId == null,
    );
  }

  void setEntryNote(String? note) {
    _entryNote = note;
  }

  void start() {
    if (state.isRunning) return;
    if (state.run == null && state.phase == PomodoroPhase.focus) {
      _beginPhase(PomodoroPhase.focus);
    }
    resume();
  }

  void pause() {
    if (!state.isRunning) return;
    refreshClock();
    if (!state.isRunning) return;
    _stopTicker();
    state = state.copyWith(isRunning: false);
    unawaited(_stopTracker());
  }

  void resume() {
    if (state.isRunning) return;
    final startedAt = now();
    final countsDown = state.mode.isTimed || state.phase != PomodoroPhase.focus;
    state = state.copyWith(
      isRunning: true,
      run: (
        id: generateId(),
        startedAt: countsDown
            ? startedAt
            : startedAt.subtract(Duration(seconds: state.elapsedSeconds)),
        deadline: countsDown
            ? startedAt.add(Duration(seconds: state.timeLeftSeconds))
            : null,
      ),
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => refreshClock());
    if (state.phase == PomodoroPhase.focus) _startTracker();
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  /// Stops the current focus session, saving it as interrupted/abandoned.
  Future<void> stop() async {
    final run = state.run;
    if (state.isRunning && run?.deadline?.isAfter(now()) == false) {
      refreshClock();
      return;
    }
    _stopTicker();
    final closed = _stopTracker();
    if (state.isRunning && run != null && run.deadline == null) refreshClock();
    if (state.mode == FocusMode.flowmodoro &&
        state.phase == PomodoroPhase.focus &&
        state.elapsedSeconds > 0) {
      final breakMinutes = flowmodoroBreakMinutes(
        Duration(seconds: state.elapsedSeconds),
      );
      _beginPhase(PomodoroPhase.shortBreak);
      state = state.copyWith(
        timeLeftSeconds: breakMinutes * 60,
        phaseTotalSeconds: breakMinutes * 60,
      );
      resume();
      await closed;
      return;
    }
    final interrupted = state.phase == PomodoroPhase.focus
        ? _saveInterrupted()
        : Future<void>.value();
    _beginPhase(PomodoroPhase.focus, prepareSession: false);
    await Future.wait([closed, interrupted]);
  }

  Future<void> discard() async {
    _stopTicker();
    final closed = _stopTracker(discard: true);
    _beginPhase(PomodoroPhase.focus, prepareSession: false);
    await closed;
  }

  /// Skips the current phase without saving a completed session.
  Future<void> skip() async {
    _stopTicker();
    final closed = _stopTracker();
    final interrupted = state.phase == PomodoroPhase.focus
        ? _saveInterrupted()
        : Future<void>.value();
    _beginPhase(_nextPhaseAfter(state.phase));
    await Future.wait([closed, interrupted]);
  }

  void resetCycle() {
    state = state.copyWith(cycleCount: 0);
  }

  // A backgrounded app can miss Dart ticks. Derive the display from the
  // same deadline that Android uses for the completion notification.
  void refreshClock() {
    final run = state.run;
    if (!state.isRunning || run == null) return;
    final deadline = run.deadline;
    if (deadline == null) {
      final elapsed = now().difference(run.startedAt).inSeconds;
      if (elapsed > state.elapsedSeconds) {
        state = state.copyWith(elapsedSeconds: elapsed);
      }
      return;
    }
    final remaining = deadline.difference(now());
    if (remaining <= Duration.zero) {
      _completePhase(deadline);
    } else {
      final seconds =
          (remaining.inMicroseconds / Duration.microsecondsPerSecond).ceil();
      if (seconds != state.timeLeftSeconds) {
        state = state.copyWith(timeLeftSeconds: seconds);
      }
    }
  }

  void _completePhase(DateTime deadline) {
    _stopTicker();
    unawaited(_stopTracker(endAt: deadline));
    final completed = state.phase;
    final next = _nextPhaseAfter(completed);
    if (completed == PomodoroPhase.focus) {
      unawaited(_saveCompleted(deadline));
      state = state.copyWith(cycleCount: state.cycleCount + 1);
    }
    onPhaseComplete?.call(completed);
    _beginPhase(next);
  }

  int _phaseSeconds(PomodoroPhase phase) => switch (phase) {
    PomodoroPhase.focus => state.mode.isTimed ? _config.focusMinutes * 60 : 0,
    PomodoroPhase.shortBreak => _config.shortBreakMinutes * 60,
    PomodoroPhase.longBreak => _config.longBreakMinutes * 60,
  };

  void _beginPhase(PomodoroPhase phase, {bool prepareSession = true}) {
    final seconds = _phaseSeconds(phase);
    final prepareFocus = phase == PomodoroPhase.focus && prepareSession;
    _sessionStart = prepareFocus ? now() : null;
    _sessionId = prepareFocus ? generateId() : null;
    state = state.copyWith(
      phase: phase,
      timeLeftSeconds: seconds,
      isRunning: false,
      elapsedSeconds: phase == PomodoroPhase.focus ? 0 : state.elapsedSeconds,
      phaseTotalSeconds: seconds,
      clearRun: true,
    );
  }

  PomodoroPhase _nextPhaseAfter(PomodoroPhase phase) {
    if (phase == PomodoroPhase.focus) {
      final isLastCycle =
          (state.cycleCount + 1) % _config.cyclesBeforeLongBreak == 0;
      return isLastCycle ? PomodoroPhase.longBreak : PomodoroPhase.shortBreak;
    }
    return PomodoroPhase.focus;
  }

  Future<void> _saveCompleted(DateTime deadline) async {
    final id = _sessionId;
    if (id == null) return;
    await repo.insertSession(
      PomodoroSessionsCompanion.insert(
        id: id,
        taskId: Value(state.taskId),
        start: _sessionStart ?? deadline,
        end: Value(deadline),
        plannedMinutes: _config.focusMinutes,
        completed: const Value(true),
      ),
    );
  }

  Future<void> _saveInterrupted() async {
    if (_sessionId == null) return;
    final end = now();
    final elapsed = end.difference(_sessionStart!);
    await repo.updateSession(
      _sessionId!,
      PomodoroSessionsCompanion(
        end: Value(end),
        completed: const Value(false),
        interruptions: Value(1),
        abandoned: Value(elapsed.inMinutes < (_config.focusMinutes / 2)),
      ),
    );
  }

  void _startTracker() {
    if (_trackerEntry != null || timeRepo == null) return;
    final taskId = state.taskId;
    final categoryId = state.categoryId;
    final note = _entryNote;
    final source = switch (state.mode) {
      FocusMode.free => 'manual',
      FocusMode.pomodoro => 'pomodoro',
      FocusMode.deepWork => 'deep_work',
      FocusMode.flowmodoro => 'flowmodoro',
    };
    _entryNote = null;
    _trackerEntry = _trackerClosed.then(
      (_) => timeRepo!.startTimer(
        taskId: taskId,
        categoryId: categoryId,
        note: note,
        source: source,
      ),
    );
  }

  Future<void> _stopTracker({DateTime? endAt, bool discard = false}) {
    final entry = _trackerEntry;
    _trackerEntry = null;
    if (entry == null) return _trackerClosed;
    final end = endAt ?? now();
    return _trackerClosed = entry.then(
      (id) =>
          discard ? timeRepo!.delete(id) : timeRepo!.stopTimer(id, endAt: end),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

final pomodoroControllerProvider =
    StateNotifierProvider<PomodoroController, PomodoroState>((ref) {
      final controller = PomodoroController(
        repo: ref.watch(pomodoroRepositoryProvider),
        timeRepo: ref.watch(timeEntryRepositoryProvider),
      );
      controller.onPhaseComplete = (phase) {
        if (NotificationsService.isAndroid) return;
        SystemSound.play(SystemSoundType.alert);
        final isFocus = phase == PomodoroPhase.focus;
        NotificationsService.instance.show(
          id: isFocus ? 1001 : 1002,
          title: isFocus ? '¡Descanso!' : '¡A trabajar!',
          body: isFocus
              ? 'Pomodoro completado. Tómate un descanso.'
              : 'Descanso terminado. Nueva sesión de foco.',
        );
      };
      return controller;
    });

final preferredFocusModeProvider =
    StateNotifierProvider<PreferredFocusModeNotifier, FocusMode>((ref) {
      return PreferredFocusModeNotifier();
    });

class PreferredFocusModeNotifier extends StateNotifier<FocusMode> {
  PreferredFocusModeNotifier() : super(FocusMode.pomodoro) {
    _load();
  }

  static const _key = 'preferred_focus_mode';

  Future<void> _load() async {
    state = await resolve();
  }

  Future<FocusMode> resolve() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    return FocusMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => FocusMode.pomodoro,
    );
  }

  Future<void> set(FocusMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}

/// Completed pomodoros between two dates.
final pomodorosDoneBetweenProvider =
    FutureProvider.family<int, ({DateTime start, DateTime end})>((
      ref,
      range,
    ) async {
      return ref
          .watch(pomodoroRepositoryProvider)
          .completedCountBetween(range.start, range.end);
    });

final pomodoroFocusMinutesProvider =
    FutureProvider.family<int, ({DateTime start, DateTime end})>((
      ref,
      range,
    ) async {
      return ref
          .watch(pomodoroRepositoryProvider)
          .focusMinutesBetween(range.start, range.end);
    });

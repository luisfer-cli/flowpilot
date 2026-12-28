import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/data/repositories/pomodoro_repository.dart';
import 'package:flowpilot/data/repositories/time_entry_repository.dart';
import 'package:flowpilot/features/focus/pomodoro/pomodoro_timer.dart';

void main() {
  late FlowPilotDatabase db;
  late PomodoroRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = FlowPilotDatabase(NativeDatabase.memory());
    repo = PomodoroRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('start runs focus phase and pause stops it', () async {
    final controller = PomodoroController(repo: repo);
    await Future<void>.delayed(Duration.zero);

    controller.start();
    expect(controller.state.isRunning, isTrue);
    expect(controller.state.phase, PomodoroPhase.focus);

    controller.pause();
    expect(controller.state.isRunning, isFalse);
    expect(controller.state.phase, PomodoroPhase.focus);

    controller.dispose();
  });

  test('a paused phase resumes with a new deadline and action token', () async {
    var now = DateTime(2026, 1, 1, 9);
    final controller = PomodoroController(repo: repo, now: () => now);
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);

    controller.start();
    final firstRun = controller.state.run!;
    now = now.add(const Duration(minutes: 5));
    controller.pause();
    expect(controller.state.timeLeftSeconds, 20 * 60);
    expect(controller.state.run, firstRun);

    now = now.add(const Duration(hours: 1));
    controller.refreshClock();
    expect(controller.state.timeLeftSeconds, 20 * 60);
    controller.resume();
    expect(controller.state.run!.id, isNot(firstRun.id));
    expect(
      controller.state.run!.deadline,
      now.add(const Duration(minutes: 20)),
    );
  });

  test('catching up after backgrounding completes each phase once', () async {
    var now = DateTime.now();
    final controller = PomodoroController(repo: repo, now: () => now);
    addTearDown(controller.dispose);
    final completed = <PomodoroPhase>[];
    controller.onPhaseComplete = completed.add;
    await Future<void>.delayed(Duration.zero);

    controller.start();
    final focusDeadline = controller.state.run!.deadline!;
    now = focusDeadline.add(const Duration(minutes: 2));
    controller.refreshClock();
    controller.refreshClock();
    expect(controller.state.phase, PomodoroPhase.shortBreak);
    expect(controller.state.isRunning, isFalse);
    expect(controller.state.run, isNull);
    expect(completed, [PomodoroPhase.focus]);
    final sessions = await repo.watchRecent().firstWhere(
      (rows) => rows.isNotEmpty,
    );
    expect(
      sessions.single.end!.millisecondsSinceEpoch ~/ 1000,
      focusDeadline.millisecondsSinceEpoch ~/ 1000,
    );

    controller.start();
    expect(controller.state.phase, PomodoroPhase.shortBreak);
    now = now.add(const Duration(minutes: 5));
    controller.refreshClock();
    expect(controller.state.phase, PomodoroPhase.focus);
    expect(completed, [PomodoroPhase.focus, PomodoroPhase.shortBreak]);
  });

  test(
    'stopping immediately does not leave a tracking entry running',
    () async {
      final timeRepo = TimeEntryRepository(db);
      final controller = PomodoroController(repo: repo, timeRepo: timeRepo);
      addTearDown(controller.dispose);
      await Future<void>.delayed(Duration.zero);

      controller.start();
      await controller.stop();
      expect(await timeRepo.watchRunning().first, isNull);
      expect((await timeRepo.watchAll().first).single.end, isNotNull);
    },
  );

  test('stop resets to focus and does not create completed session', () async {
    final controller = PomodoroController(repo: repo);
    await Future<void>.delayed(Duration.zero);

    controller.start();
    await controller.stop();

    expect(controller.state.isRunning, isFalse);
    expect(controller.state.phase, PomodoroPhase.focus);

    final sessions = await repo.watchRecent().first;
    expect(sessions.where((s) => s.completed), isEmpty);

    controller.dispose();
  });

  test('setting a task propagates to state', () async {
    final controller = PomodoroController(repo: repo);
    await Future<void>.delayed(Duration.zero);

    controller.setTask('task-1');
    expect(controller.state.taskId, 'task-1');

    controller.setTask(null);
    expect(controller.state.taskId, isNull);
    controller.setCategory('category-1');
    controller.setCategory(null);
    expect(controller.state.categoryId, isNull);

    controller.dispose();
  });

  test('free mode tracks time without creating a pomodoro session', () async {
    final timeRepo = TimeEntryRepository(db);
    final controller = PomodoroController(repo: repo, timeRepo: timeRepo);
    await Future<void>.delayed(Duration.zero);

    controller.setMode(FocusMode.free);
    controller.setTask('task-1');
    controller.start();
    await Future<void>.delayed(Duration.zero);

    final running = await timeRepo.watchRunning().first;
    expect(running?.taskId, 'task-1');
    expect(running?.source, 'manual');

    await controller.stop();
    expect(await repo.watchRecent().first, isEmpty);
    controller.dispose();
  });

  test('tracker start comment is saved with the time entry', () async {
    final timeRepo = TimeEntryRepository(db);
    final controller = PomodoroController(repo: repo, timeRepo: timeRepo);
    await Future<void>.delayed(Duration.zero);

    controller.setMode(FocusMode.free);
    controller.setEntryNote('Repasar capítulo 3');
    controller.start();
    await Future<void>.delayed(Duration.zero);

    final running = await timeRepo.watchRunning().first;
    expect(running?.note, 'Repasar capítulo 3');
    await controller.stop();
    controller.dispose();
  });

  test('deep work mode is a timed focus session', () async {
    final controller = PomodoroController(repo: repo);
    await Future<void>.delayed(Duration.zero);

    controller.setMode(FocusMode.deepWork);
    expect(controller.state.phaseTotalSeconds, greaterThan(0));
    controller.start();
    expect(controller.state.isRunning, isTrue);
    await controller.stop();
    expect(controller.state.isRunning, isFalse);
    controller.dispose();
  });

  test('flowmodoro tracks work and proposes a proportional break', () async {
    final controller = PomodoroController(
      repo: repo,
      timeRepo: TimeEntryRepository(db),
    );
    await Future<void>.delayed(Duration.zero);

    controller.setMode(FocusMode.flowmodoro);
    controller.start();
    await Future<void>.delayed(Duration.zero);
    expect(flowmodoroBreakMinutes(const Duration(minutes: 25)), 5);
    controller.state = controller.state.copyWith(
      elapsedSeconds: const Duration(minutes: 25).inSeconds,
    );
    await controller.stop();

    expect(controller.state.phase, PomodoroPhase.shortBreak);
    expect(controller.state.timeLeftSeconds, 5 * 60);
    expect(controller.state.isRunning, isTrue);
    controller.dispose();
  });

  test('starting a new timer closes the previous running entry', () async {
    final timeRepo = TimeEntryRepository(db);
    final firstId = await timeRepo.startTimer(taskId: 'first');
    final secondId = await timeRepo.startTimer(taskId: 'second');

    final entries = await timeRepo.watchAll().first;
    final first = entries.firstWhere((entry) => entry.id == firstId);
    final running = await timeRepo.watchRunning().first;
    expect(first.end, isNotNull);
    expect(running?.id, secondId);
    expect(running?.taskId, 'second');
  });
}

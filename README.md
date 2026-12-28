# FlowPilot

FlowPilot is a local-first productivity planner built with Flutter. It brings
task management, calendar planning, routines, focus timers, time tracking, and
progress reports together in one app.

## Features

- **Tasks:** organize an inbox, today's work, upcoming tasks, and the full task
  list. Add priorities, categories, deadlines, estimates, checklists, recurring
  tasks, and subtasks.
- **Calendar and schedules:** plan events and time blocks in day, week, and
  month views; manage recurring schedules and reminders.
- **Focus and time tracking:** use Pomodoro, Flowmodoro, Deep Work, or free
  focus sessions, then review manually or automatically tracked time.
- **Goals and routines:** set daily, weekly, monthly, quarterly, or annual
  category-based time goals. Build repeatable routines and track completion.
- **Reports:** review time by category, daily activity, consistency heatmaps,
  routine completion, and planned versus recorded time.
- **Planning tools:** use the inbox, weekly review, energy and wellbeing tools,
  and built-in automations to support day-to-day planning.
- **Optional AI assistance:** configure an OpenRouter API key in settings for
  AI-powered task capture, estimation, and recommendations.
- **Personalization:** Spanish and English, light/dark/system themes, accent
  colors, compact mode, date and time formats, and configurable week start.

## Data and privacy

FlowPilot stores app data locally in a SQLite database managed with Drift. It
does not require an account or cloud sync. AI features are optional and send
requests through OpenRouter when configured.

## Android downloads

Download the latest Android APK from the
[GitHub Releases page](https://github.com/luisfer-cli/flowpilot/releases).
Pushes to `main` or `master` that include application changes build and publish
a release automatically. Documentation-only changes do not trigger an APK
release.

### Android timer notifications

Allow FlowPilot notifications in Android and keep notifications enabled in
FlowPilot settings. An active Pomodoro, focus session, break, or time tracker
shows a silent timer notification. Its actions bring FlowPilot to the foreground
and pause, resume, or stop the timer. Ending Flowmodoro focus starts its earned
break. Pomodoro and break completions use a separate alert channel.

For timely alerts while Android is idle, grant FlowPilot **Alarms & reminders**
access in Android settings if available. Without it, Android may delay scheduled
alerts while the app is suspended. Force-stopping FlowPilot can prevent delivery.

## Development

### Requirements

- Flutter stable and its bundled Dart SDK
- Android SDK for Android builds
- JDK 17 for Android builds

### Run locally

```bash
flutter pub get
flutter run
```

### Verify changes

```bash
flutter analyze
flutter test
```

### Build an Android APK

```bash
flutter build apk --release
```

The APK is written to:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Configure production signing before distributing through an app store.

## Project structure

```text
lib/
  app/          App shell, routing, theme, and providers
  core/         Shared utilities and services
  data/         Drift database and repositories
  features/
    home/       Daily dashboard
    planning/   Tasks, calendar, schedules, recurrence, review
    focus/      Focus timer and time tracking
    goals/      Goals and routines
    insights/   Reports and charts
    settings/   Settings, categories, and AI integration
    onboarding/ First-run experience
  l10n/         Spanish and English localization
  shared/       Reusable UI components
test/           Unit and widget tests
```

## License

FlowPilot is released under the [MIT License](LICENSE).

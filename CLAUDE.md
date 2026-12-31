# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Flutter app (package name `calendaroffactory`, title "Смены Полимира") showing shift schedules for workers of the Polymir plant (OJSC "NAFTAN"). Fully offline: all schedules, holidays and salary days are hardcoded in Dart. UI strings are in Russian. Android is the main release target; the app is locked to portrait.

## Commands

```bash
flutter pub get
flutter run
flutter test                                        # all tests
flutter test test/calendar_engine_test.dart         # one file
flutter test --plain-name 'Shift A' test/calendar_engine_test.dart   # one test
flutter analyze
flutter build apk          # release -> build/app/outputs/apk/release/app-release.apk
flutter build appbundle    # release -> build/app/outputs/bundle/release/app-release.aab
```

Notes:
- If the build fails with `Cannot open file, path = './pubspec.lock' (OS Error: Permission denied)`, the fix is `sudo chown -R $USER <flutter-sdk-dir>`.
- Version is bumped manually in `pubspec.yaml` (`version: x.y.z+build`) for each release.

## Architecture

State is managed with `provider`; three `ChangeNotifier`s are registered in `lib/main.dart`:
- `Timetables` (`lib/providers/timetables.dart`): the source of all schedule data. It hardcodes the `Timetable`s (one per `TimetableType`), each timetable's cyclic list of `Position`s (a day's state: day shift, night shift, day off etc. with color, work hours, normal hours) and every `Shift` (brigade А/Б/В/Г…) with the `firstDate` its cycle is anchored to. User edits to a shift (custom name, description, "show on main screen") are persisted in SQLite via `DatabaseService` (`lib/persistent/`, single table `CUSTOM_SHIFT_DATA`, keyed by shift id) and merged into the in-memory shifts on startup. Shift ids are therefore a persisted contract and must not be renumbered.
- `UserSettings`: theme (three named color themes) and the selected timetable carousel, stored in `shared_preferences`; initial values are loaded in `main()` before `runApp`.
- `SelectedDate`: the date currently being viewed.

Core calculation:
- `CalendarEngine` (`lib/calendar_engine.dart`) computes a shift's position for a date as `daysSince(firstDate) % positions.length`, and builds a month grid padded with `null`s to Monday-start weeks.
- `WorkHoursEngine` (`lib/calendar_screen/work_hours_engine.dart`) computes monthly hours (total, normal, overtime, holiday hours, number of shifts started) from that grid. `years_holidays` holds fixed annual public holidays and `special_holidays` holds year-specific transferred days off (`'month_year'` keys). A working day before a holiday is shortened by 1 normal hour, which is why entries like `4: [31]` and `12: [32]` exist: they are deliberately non-existent dates that make Apr 30 and Dec 31 count as pre-holiday days.
- `SalaryDaysProvider` (`lib/providers/salary_days_provider.dart`) maps `'month_year'` to the salary days shown in the calendar.

Yearly maintenance (most commits are this): add the next year's salary days to `SalaryDaysProvider.salary_days` and its transferred holidays to `WorkHoursEngine.special_holidays`, then bump the app version.

Screens are under `lib/<name>_screen/` and are registered as named routes in `main.dart` (each screen class exposes a static `routeName`). The main screen has a single-shift view and a multi-shift view (`lib/main_screen/single_view`, `multi_view`).

Tests use `Timetables.forTests()` / `DatabaseService.forTests()`, which skip loading from SQLite so the hardcoded schedules can be tested without a device. Persistence tests run against a real SQLite in a temporary directory (`test/helpers/test_database.dart`) and need the system `libsqlite3`; `test/helpers/fake_database_service.dart` is for tests that only check what gets saved.

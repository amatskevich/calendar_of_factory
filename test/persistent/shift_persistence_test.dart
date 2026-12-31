import 'dart:async';
import 'dart:io';

import 'package:calendaroffactory/models/shift.dart';
import 'package:calendaroffactory/persistent/custom_shift_data.dart';
import 'package:calendaroffactory/persistent/database_service.dart';
import 'package:calendaroffactory/providers/timetables.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';

/// Timetables save in the background, so wait until the database has the expected data.
Future<void> _waitForSaved(bool Function(CustomShiftData data) matches, int id) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (DateTime.now().isBefore(deadline)) {
    final data = await DatabaseService().getShiftData(id);
    if (data != null && matches(data)) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Shift $id was not saved');
}

/// Creates [Timetables] as on application start and waits for the saved data.
Future<Timetables> _startApplication() async {
  final loaded = Completer<void>();
  final timetables = Timetables()..addListener(loaded.complete);
  await loaded.future.timeout(const Duration(seconds: 5));
  return timetables;
}

void main() {
  late Directory directory;

  setUpAll(() async => directory = await useTemporaryDatabase());

  tearDownAll(() async {
    await (await DatabaseService().database).close();
    await directory.delete(recursive: true);
  });

  setUp(() async {
    final service = DatabaseService();
    await (await service.database).delete(service.tableCustomShiftData);
  });

  test('Unknown shift has no saved data', () async {
    expect(await DatabaseService().getShiftData(1), isNull);
    expect(await DatabaseService().getAllShiftDatas(), isEmpty);
  });

  test('Edited shift is restored after a restart, others are untouched', () async {
    final original = Timetables.forTests().shifts.firstWhere((shift) => shift.id == 7);
    Timetables().updateShift(Shift(
      id: original.id,
      timetable: original.timetable,
      defaultName: original.defaultName,
      positions: original.positions,
      firstDate: original.firstDate,
      name: 'Моя смена',
      description: 'Цех 5',
      showOnMainScreen: true,
    ));
    await _waitForSaved((data) => data.name == 'Моя смена', 7);

    final restarted = await _startApplication();

    final shift = restarted.shifts.firstWhere((shift) => shift.id == 7);
    expect(shift.name, 'Моя смена');
    expect(shift.description, 'Цех 5');
    expect(shift.showOnMainScreen, isTrue);
    expect(shift.defaultName, 'В');
    for (final other in restarted.shifts.where((shift) => shift.id != 7)) {
      expect(other.name, other.defaultName);
      expect(other.showOnMainScreen, isFalse);
    }
  });

  test('Second save replaces the first one', () async {
    final timetables = Timetables();
    timetables.showShiftOnMainScreen(1);
    await _waitForSaved((data) => data.show, 1);
    timetables.hideShiftOnMainScreen(1);
    await _waitForSaved((data) => !data.show, 1);

    expect(await DatabaseService().getAllShiftDatas(), hasLength(1));
    final restarted = await _startApplication();
    expect(restarted.getGroupedShifts(mainScreen: true), isEmpty);
  });
}

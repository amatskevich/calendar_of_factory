import 'package:calendaroffactory/models/timetable_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_database_service.dart';

void main() {
  late TimetablesWithFakeDatabase timetables;
  late int notifications;

  setUp(() {
    notifications = 0;
    timetables = TimetablesWithFakeDatabase()..addListener(() => notifications++);
  });

  test('Shift ids are not renumbered, because user data is saved by id', () {
    expect({for (final shift in timetables.shifts) shift.id: '${shift.timetable.id} ${shift.defaultName}'}, {
      1: '1 А',
      2: '1 В',
      3: '1 Г',
      4: '1 Б',
      5: '2 А',
      6: '2 Б',
      7: '2 В',
      8: '2 Г',
      9: '2 Д',
      10: '3 1 бригада',
      11: '3 2 бригада',
      12: '4 Бригада 1',
      13: '4 Бригада 2',
      14: '4 Бригада 3',
      15: '4 Бригада 4',
    });
  });

  test('Main screen is empty until shifts are added', () {
    expect(timetables.getGroupedShifts(mainScreen: true), isEmpty);
    expect(timetables.getGroupedShifts().values.map((shifts) => shifts.length), [4, 5, 2, 4]);
  });

  test('Added shifts are grouped by timetable and saved', () {
    timetables.showShiftsOnMainScreen({1, 3, 10});

    final grouped = timetables.getGroupedShifts(mainScreen: true);
    expect(grouped.keys.map((timetable) => timetable.type), [TimetableType.TWELFTH_30, TimetableType.DAY_15]);
    expect(grouped.values.map((shifts) => shifts.map((shift) => shift.id)), [
      [1, 3],
      [10],
    ]);
    expect(timetables.databaseService.saved.map((data) => [data['id'], data['show']]), [
      [1, 1],
      [3, 1],
      [10, 1],
    ]);
    expect(notifications, 1);
  });

  test('A single shift can be shown and hidden', () {
    timetables.showShiftOnMainScreen(7);
    expect(timetables.getGroupedShifts(mainScreen: true).values.single.single.id, 7);

    timetables.hideShiftOnMainScreen(7);
    expect(timetables.getGroupedShifts(mainScreen: true), isEmpty);
    expect(timetables.databaseService.saved.map((data) => data['show']), [1, 0]);
    expect(notifications, 2);
  });
}

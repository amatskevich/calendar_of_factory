import 'package:calendaroffactory/calendar_engine.dart';
import 'package:calendaroffactory/calendar_screen/work_hours_engine.dart';
import 'package:calendaroffactory/models/position.dart';
import 'package:calendaroffactory/providers/timetables.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Position _position({double workHours = 0, double normalHours = 0, bool isStartWork = false}) {
  return Position(
    id: 1,
    timetableId: 1,
    name: '',
    sign: '',
    color: Colors.white,
    workHours: workHours,
    normalHours: normalHours,
    description: '',
    order: 1,
    isStartWork: isStartWork,
  );
}

void main() {
  final timetables = Timetables.forTests();

  WorkHoursData calculate(int shiftId, int year, int month) {
    final shift = timetables.shifts.firstWhere((shift) => shift.id == shiftId);
    return WorkHoursEngine.calculateWorkHoursData(
      positions: CalendarEngine.calculatePositionsForMonth(day: DateTime(year, month), shift: shift),
      month: month,
      year: year,
    );
  }

  test('12h shift A in December 2026', () {
    final data = calculate(1, 2026, 12);

    // Starts with "В НОЧЬ": three full cycles of 48 hours, then 7 more days with 48 hours.
    expect(data.fullHours, '192ч');
    // 22 working days * 8 hours, minus an hour on the 24th and on the 31st.
    expect(data.normalHours, '174ч');
    expect(data.overHours, '18ч');
    // The 25th is "В НОЧЬ": 4 hours before midnight.
    expect(data.holidayHours, '4ч');
    expect(data.amountOfWorkDays, '16');
  });

  group('Normal hours', () {
    test('month without holidays', () {
      // 20 working days.
      expect(calculate(1, 2027, 2).normalHours, '160ч');
      expect(calculate(5, 2027, 2).normalHours, '140ч');
    });

    test('January: a transferred day off next to holidays', () {
      // 22 weekdays without 1, 2 and 7; the 6th is shortened.
      expect(calculate(1, 2026, 1).normalHours, '151ч');
    });

    test('April: the 30th is shortened because of May 1', () {
      // 22 weekdays without the 21st; the 20th and the 30th are shortened.
      expect(calculate(1, 2026, 4).normalHours, '166ч');
    });

    test('May: holidays on a weekend do not reduce the hours', () {
      // 21 weekdays without the 11th; the 10th is shortened. 1, 9 and 30 are on a weekend.
      expect(calculate(1, 2027, 5).normalHours, '159ч');
    });

    test('are the same for all brigades of a timetable', () {
      for (final timetable in timetables.timetables) {
        final hours = timetables
            .getShiftsByTimetableType(timetable.type)
            .map((shift) => calculate(shift.id, 2026, 12).normalHours)
            .toSet();
        expect(hours, hasLength(1), reason: timetable.name);
      }
    });
  });

  group('Formatting', () {
    WorkHoursData calculateDays(List<Position?> positions) =>
        WorkHoursEngine.calculateWorkHoursData(positions: positions, month: 2, year: 2027);

    test('hours with minutes', () {
      final data = calculateDays([null, _position(workHours: 11.25, normalHours: 8, isStartWork: true)]);

      expect(data.fullHours, '11ч 15мин');
      expect(data.overHours, '3ч 15мин');
      expect(data.amountOfWorkDays, '1');
    });

    test('a dash instead of zero or negative hours', () {
      final data = calculateDays([_position(normalHours: 8)]);

      expect(data.fullHours, '-');
      expect(data.overHours, '-');
      expect(data.holidayHours, '-');
      expect(data.normalHours, '8ч');
      expect(data.amountOfWorkDays, '0');
    });
  });
}

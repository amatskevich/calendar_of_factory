import 'package:calendaroffactory/calendar_engine.dart';
import 'package:calendaroffactory/models/shift.dart';
import 'package:calendaroffactory/models/timetable_type.dart';
import 'package:calendaroffactory/providers/timetables.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final timetables = Timetables.forTests();
  Shift shiftById(int id) => timetables.shifts.firstWhere((shift) => shift.id == id);

  group('Brigades cover every day of 2026 and 2027', () {
    // How many brigades must start work at each hour, every single day.
    const expectedStarts = {
      TimetableType.TWELFTH_30: {'8': 1, '20': 1},
      TimetableType.EIGHT_4: {'8': 1, '16': 1, '24': 1},
      TimetableType.DAY_15: {'8': 1},
      TimetableType.TWELFTH_NAFTAN: {'8': 1, '20': 1},
    };

    expectedStarts.forEach((type, expected) {
      test('$type', () {
        final shifts = timetables.getShiftsByTimetableType(type);
        for (var i = 0; i < 730; i++) {
          final day = DateTime(2026, 1, 1 + i);
          final starts = <String, int>{};
          for (final shift in shifts) {
            final position = CalendarEngine.calculatePositionForDay(day: day, shift: shift);
            if (position.isStartWork) {
              starts[position.sign] = (starts[position.sign] ?? 0) + 1;
            }
          }
          expect(starts, expected, reason: '$day');
        }
      });
    });
  });

  group('Position for a day', () {
    test('the cycle starts at the first date and repeats', () {
      for (final shift in timetables.shifts) {
        final first = shift.firstDate;
        final length = shift.positions.length;
        for (var i = 0; i < length * 2; i++) {
          final day = DateTime(first.year, first.month, first.day + i);
          expect(
            CalendarEngine.calculatePositionForDay(day: day, shift: shift),
            same(shift.positions[i % length]),
            reason: 'shift ${shift.id}, day $i',
          );
        }
      }
    });

    test('works for dates before the first date', () {
      // Shift 1 is anchored to 26.02.2016.
      final position = CalendarEngine.calculatePositionForDay(day: DateTime(2016, 2, 25), shift: shiftById(1));

      expect(position.name, 'ЗАВТРА С УТРА');
    });

    test('does not depend on the time of day', () {
      final midnight = CalendarEngine.calculatePositionForDay(day: DateTime(2026, 12, 31), shift: shiftById(1));
      final evening =
          CalendarEngine.calculatePositionForDay(day: DateTime(2026, 12, 31, 23, 59), shift: shiftById(1));

      expect(evening, same(midnight));
    });

    test('Naftan brigades', () {
      final names = [12, 13, 14, 15].map((id) {
        return CalendarEngine.calculatePositionForDay(day: DateTime(2020, 1, 8), shift: shiftById(id)).name;
      });

      expect(names, ['ОТСЫПНОЙ', '1-я С УТРА', 'ВЫХОДНОЙ', 'В НОЧЬ']);
    });
  });

  group('Month grid', () {
    test('contains whole weeks with the same positions as single days', () {
      for (final shift in timetables.shifts) {
        for (var month = 1; month <= 24; month++) {
          final first = DateTime(2026, month, 1);
          final daysInMonth = DateTime(2026, month + 1, 0).day;
          final grid = CalendarEngine.calculatePositionsForMonth(day: first, shift: shift);
          final reason = 'shift ${shift.id}, $first';

          expect(grid.length % 7, 0, reason: reason);
          expect(grid.indexWhere((position) => position != null), first.weekday - 1, reason: reason);
          expect(
            grid.where((position) => position != null),
            [
              for (var day = 1; day <= daysInMonth; day++)
                CalendarEngine.calculatePositionForDay(day: DateTime(first.year, first.month, day), shift: shift),
            ],
            reason: reason,
          );
        }
      }
    });

    test('has no padding when the month is exactly four weeks', () {
      final grid = CalendarEngine.calculatePositionsForMonth(day: DateTime(2027, 2, 15), shift: shiftById(1));

      expect(grid, hasLength(28));
      expect(grid, isNot(contains(null)));
    });

    test('February of a leap year has 29 days', () {
      final grid = CalendarEngine.calculatePositionsForMonth(day: DateTime(2028, 2, 1), shift: shiftById(1));

      expect(grid.where((position) => position != null), hasLength(29));
    });
  });
}

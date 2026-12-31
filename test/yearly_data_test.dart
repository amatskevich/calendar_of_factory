import 'package:calendaroffactory/calendar_screen/work_hours_engine.dart';
import 'package:calendaroffactory/providers/salary_days_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// Saturdays that the government made working days, so salary can be paid on them.
final _workingSaturdays = {
  DateTime(2026, 4, 25), // instead of 20.04.2026
  DateTime(2027, 5, 8), // instead of 10.05.2027
};

/// Guards the data that is added by hand every year.
void main() {
  int yearOf(String key) => int.parse(key.split('_')[1]);
  int monthOf(String key) => int.parse(key.split('_')[0]);

  final years = SalaryDaysProvider.salary_days.keys.map(yearOf).toSet();

  test('Every year has salary days for all 12 months', () {
    for (final year in years) {
      for (var month = 1; month <= 12; month++) {
        expect(SalaryDaysProvider.getSalaryDays(DateTime(year, month)), hasLength(2), reason: '$month.$year');
      }
    }
  });

  test('Salary is paid only on working days', () {
    SalaryDaysProvider.salary_days.forEach((key, days) {
      final holidays = [
        ...?WorkHoursEngine.years_holidays[monthOf(key)],
        ...?WorkHoursEngine.special_holidays[key],
      ];
      for (final day in days) {
        final date = DateTime(yearOf(key), monthOf(key), day);
        if (!_workingSaturdays.contains(date)) {
          expect(date.weekday, lessThan(DateTime.saturday), reason: '$date is on a weekend');
        }
        expect(holidays, isNot(contains(day)), reason: '$date');
      }
    });
  });

  test('Every year with salary days has transferred holidays', () {
    expect(WorkHoursEngine.special_holidays.keys.map(yearOf).toSet(), containsAll(years));
  });

  test('Transferred holidays are existing dates', () {
    WorkHoursEngine.special_holidays.forEach((key, days) {
      for (final day in days) {
        expect(DateTime(yearOf(key), monthOf(key), day).month, monthOf(key), reason: '$day in $key');
      }
    });
  });

  test('Salary days are looked up by month and year', () {
    expect(SalaryDaysProvider.getSalaryDays(DateTime(2026, 12, 31)), [10, 24]);
    expect(SalaryDaysProvider.getSalaryDays(DateTime(2027, 1, 1)), [8, 25]);
    expect(SalaryDaysProvider.getSalaryDays(DateTime(2019, 12)), isEmpty);
  });
}

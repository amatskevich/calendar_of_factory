import 'package:calendaroffactory/providers/selected_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Moves across the end of the year and notifies listeners', () {
    var notifications = 0;
    final date = SelectedDate()..addListener(() => notifications++);

    date.selectedDate = DateTime(2026, 12, 31);
    date.nextDay();
    expect(date.selectedDate, DateTime(2027, 1, 1));

    date.beforeDay();
    expect(date.selectedDate, DateTime(2026, 12, 31));
    expect(notifications, 3);
  });
}

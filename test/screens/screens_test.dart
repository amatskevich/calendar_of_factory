import 'package:calendaroffactory/add_shifts_screen/add_shifts_screen.dart';
import 'package:calendaroffactory/calendar_screen/calendar_body_widget.dart';
import 'package:calendaroffactory/calendar_screen/month_grid_widget.dart';
import 'package:calendaroffactory/edit_shift_screen/edit_shift_screen.dart';
import 'package:calendaroffactory/main_screen/single_view/single_view_widget.dart';
import 'package:calendaroffactory/models/shift.dart';
import 'package:calendaroffactory/providers/selected_date.dart';
import 'package:calendaroffactory/providers/timetables.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_database_service.dart';

void main() {
  late TimetablesWithFakeDatabase timetables;
  late SelectedDate selectedDate;

  setUpAll(() => initializeDateFormatting('ru_RU'));

  setUp(() {
    timetables = TimetablesWithFakeDatabase();
    selectedDate = SelectedDate()..selectedDate = DateTime(2026, 12, 1);
  });

  Shift shiftById(int id) => timetables.shifts.firstWhere((shift) => shift.id == id);

  Future<void> pumpApp(WidgetTester tester, Widget home) async {
    // Wider than a phone, because the test font is much wider than the real one.
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<Timetables>.value(value: timetables),
          ChangeNotifierProvider.value(value: selectedDate),
        ],
        child: MaterialApp(home: home),
      ),
    );
  }

  /// Opens [screen] above another route, so that it can be closed.
  Future<void> openScreen(WidgetTester tester, Widget screen, {Object? arguments}) async {
    await pumpApp(tester, const Scaffold(body: Text('Главная')));
    tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(builder: (_) => screen, settings: RouteSettings(arguments: arguments)),
        );
    await tester.pumpAndSettle();
  }

  group('Main screen with one shift', () {
    List<String> descriptions(WidgetTester tester) => tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data!)
        .where((text) => const ['В день', 'В ночь', 'Отсыпной', 'Выходной'].contains(text))
        .toList();

    testWidgets('shows five days and follows the selected date', (tester) async {
      await pumpApp(tester, Scaffold(body: SingleViewWidget(shiftById(1))));

      expect(find.text('Смена А'), findsOneWidget);
      expect(descriptions(tester), ['В ночь', 'В ночь', 'Отсыпной', 'Выходной', 'Выходной']);

      selectedDate.nextDay();
      await tester.pump();

      expect(descriptions(tester), ['В ночь', 'Отсыпной', 'Выходной', 'Выходной', 'В день']);
    });
  });

  group('Calendar', () {
    testWidgets('shows work hours and marks salary days', (tester) async {
      await pumpApp(tester, Scaffold(body: CalendarBody(shiftById(1), DateTime(2026, 12))));

      expect(find.text('192ч'), findsOneWidget);
      expect(find.text('174ч'), findsOneWidget);
      expect(find.text('\$'), findsNWidgets(2));

      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();
      expect(find.text('День 10'), findsOneWidget);
      expect(find.text('зарплата/аванс'), findsOneWidget);
    });

    testWidgets('an ordinary day is not a salary day', (tester) async {
      await pumpApp(tester, Scaffold(body: CalendarBody(shiftById(1), DateTime(2026, 12))));

      await tester.tap(find.text('11'));
      await tester.pumpAndSettle();
      expect(find.text('День 11'), findsOneWidget);
      expect(find.text('зарплата/аванс'), findsNothing);
    });

    testWidgets('swipes to the next and the previous month', (tester) async {
      await pumpApp(tester, Scaffold(body: CalendarBody(shiftById(1), DateTime(2026, 12))));
      expect(find.textContaining('2026'), findsOneWidget);
      expect(find.text('174ч'), findsOneWidget);

      await tester.fling(find.byType(MonthGrid), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.textContaining('2027'), findsOneWidget);
      expect(find.text('174ч'), findsNothing);

      await tester.fling(find.byType(MonthGrid), const Offset(200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.textContaining('2026'), findsOneWidget);
      expect(find.text('174ч'), findsOneWidget);
    });
  });

  group('Edit shift screen', () {
    testWidgets('saves the entered data and closes', (tester) async {
      await openScreen(tester, const EditShiftScreen(), arguments: shiftById(1));

      await tester.enterText(find.byType(TextFormField).first, 'Моя смена');
      await tester.enterText(find.byType(TextFormField).last, 'Цех 5');
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(timetables.databaseService.saved, [
        {'id': 1, 'name': 'Моя смена', 'description': 'Цех 5', 'show': 1},
      ]);
      expect(find.text('Главная'), findsOneWidget);
    });

    testWidgets('empty name is replaced with the default one', (tester) async {
      shiftById(1).name = 'Моя смена';
      await openScreen(tester, const EditShiftScreen(), arguments: shiftById(1));

      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(shiftById(1).name, 'А');
    });

    testWidgets('going back discards the changes', (tester) async {
      await openScreen(tester, const EditShiftScreen(), arguments: shiftById(1));

      await tester.enterText(find.byType(TextFormField).first, 'Моя смена');
      await tester.tap(find.text('Назад'));
      await tester.pumpAndSettle();

      expect(shiftById(1).name, 'А');
      expect(timetables.databaseService.saved, isEmpty);
      expect(find.text('Главная'), findsOneWidget);
    });
  });

  testWidgets('Add shifts screen offers only hidden shifts and adds the selected ones', (tester) async {
    shiftById(1).showOnMainScreen = true;
    await openScreen(tester, AddShiftsScreen());

    await tester.tap(find.byWidgetPredicate((widget) => widget is DropdownButton));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('12ч смены').last);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(CheckboxListTile, 'А'), findsNothing);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Б'));
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    final shown = timetables.shifts.where((shift) => shift.showOnMainScreen).map((shift) => shift.id);
    expect(shown, [1, 4]);
    expect(find.text('Главная'), findsOneWidget);
  });
}

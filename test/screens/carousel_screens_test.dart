import 'package:calendaroffactory/configuration_screen/configuration_screen.dart';
import 'package:calendaroffactory/main_screen/main_screen.dart';
import 'package:calendaroffactory/main_screen/multi_view/multi_row_widget.dart';
import 'package:calendaroffactory/main_screen/multi_view/multi_view_widget.dart';
import 'package:calendaroffactory/main_screen/single_view/single_view_widget.dart';
import 'package:calendaroffactory/main_screen/welcome_dialog.dart';
import 'package:calendaroffactory/models/timetable_type.dart';
import 'package:calendaroffactory/providers/selected_date.dart';
import 'package:calendaroffactory/providers/timetables.dart';
import 'package:calendaroffactory/providers/user_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_database_service.dart';

const _welcomeKey = 'by.matskevich.calendaroffactory.welcome';

void main() {
  late TimetablesWithFakeDatabase timetables;
  late UserSettings settings;

  setUpAll(() => initializeDateFormatting('ru_RU'));

  setUp(() {
    SharedPreferences.setMockInitialValues({_welcomeKey: false});
    timetables = TimetablesWithFakeDatabase();
    settings = UserSettings(UserSettings.smellChabor, '');
  });

  Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
    // Wider than a phone, because the test font is much wider than the real one.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<Timetables>.value(value: timetables),
          ChangeNotifierProvider.value(value: SelectedDate()..selectedDate = DateTime(2026, 12, 1)),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Main screen changes its view with the number of added shifts', (tester) async {
    await pumpScreen(tester, MainScreen());
    expect(find.text('Пожалуйста, добавьте хотя бы одну смену'), findsOneWidget);

    timetables.showShiftOnMainScreen(1);
    await tester.pumpAndSettle();
    expect(find.byType(SingleViewWidget), findsOneWidget);

    timetables.showShiftOnMainScreen(2);
    await tester.pumpAndSettle();
    expect(find.byType(MultiViewWidget), findsOneWidget);
    // The endless carousel also builds copies of the page off the screen.
    expect(find.byType(MultiRowWidget).hitTestable(), findsNWidgets(2));
  });

  testWidgets('Tapping a timetable name switches the carousel and remembers it', (tester) async {
    timetables.showShiftsOnMainScreen({1, 2, 5});
    await pumpScreen(tester, MainScreen());

    await tester.tap(find.text('8ч смены'));
    await tester.pumpAndSettle();

    expect(settings.currentTimetableCarousel, TimetableType.EIGHT_4.toString());
    expect(find.byType(MultiRowWidget).hitTestable(), findsOneWidget);
  });

  testWidgets('Welcome dialog is shown only on the first start', (tester) async {
    await pumpScreen(tester, MainScreen());
    expect(find.byType(WelcomeDialog), findsNothing);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SizedBox());
    await pumpScreen(tester, MainScreen());
    expect(find.byType(WelcomeDialog), findsOneWidget);
  });

  testWidgets('Settings screen opens', (tester) async {
    await pumpScreen(tester, ConfigurationScreen());

    expect(find.text('12ч смены'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

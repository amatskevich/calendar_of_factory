import 'package:calendaroffactory/configuration_screen/theme_dropdown_widget.dart';
import 'package:calendaroffactory/providers/user_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeKey = 'by.matskevich.calendaroffactory.theme';

Future<UserSettings> _pumpDropdown(WidgetTester tester, String theme) async {
  final settings = UserSettings(theme, '');
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: settings,
      child: const MaterialApp(home: Scaffold(body: ThemeDropdown())),
    ),
  );
  return settings;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Saved red theme is kept', () async {
    SharedPreferences.setMockInitialValues({_themeKey: UserSettings.longLife});

    final theme = await UserSettings.retrieveThemeFromPreferences();

    expect(theme, UserSettings.longLife);
    expect(UserSettings(theme, '').getUserTheme(), UserSettings.themes[UserSettings.longLife]);
  });

  testWidgets('Dropdown does not offer the red theme', (tester) async {
    await _pumpDropdown(tester, UserSettings.smellChabor);
    await tester.tap(find.text(UserSettings.smellChabor));
    await tester.pumpAndSettle();

    expect(find.text(UserSettings.vasilky).hitTestable(), findsOneWidget);
    expect(find.text(UserSettings.longLife), findsNothing);
  });

  testWidgets('User with the red theme sees its name and can switch away', (tester) async {
    final settings = await _pumpDropdown(tester, UserSettings.longLife);
    expect(find.text(UserSettings.longLife), findsOneWidget);
    expect(settings.currentThemeName, UserSettings.longLife);

    await tester.tap(find.byType(DropdownButtonHideUnderline));
    await tester.pumpAndSettle();
    // Only the closed field shows the name, the opened menu does not.
    expect(find.text(UserSettings.longLife), findsOneWidget);

    await tester.tap(find.text(UserSettings.vasilky).hitTestable());
    await tester.pumpAndSettle();
    expect(settings.currentThemeName, UserSettings.vasilky);
    expect(find.text(UserSettings.longLife), findsNothing);
  });
}

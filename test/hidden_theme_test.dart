import 'package:calendaroffactory/configuration_screen/theme_dropdown_widget.dart';
import 'package:calendaroffactory/providers/user_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeKey = 'by.matskevich.calendaroffactory.theme';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Saved red theme falls back to default and stays stored', () async {
    SharedPreferences.setMockInitialValues({_themeKey: UserSettings.longLife});

    expect(await UserSettings.retrieveThemeFromPreferences(), UserSettings.smellChabor);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_themeKey), UserSettings.longLife);
  });

  test('Saved visible theme is kept', () async {
    SharedPreferences.setMockInitialValues({_themeKey: UserSettings.vasilky});

    expect(await UserSettings.retrieveThemeFromPreferences(), UserSettings.vasilky);
  });

  testWidgets('Theme dropdown does not offer the red theme', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: UserSettings(UserSettings.smellChabor, ''),
        child: const MaterialApp(home: Scaffold(body: ThemeDropdown())),
      ),
    );
    await tester.tap(find.text(UserSettings.smellChabor));
    await tester.pumpAndSettle();

    expect(find.text(UserSettings.vasilky), findsWidgets);
    expect(find.text(UserSettings.longLife), findsNothing);
  });
}

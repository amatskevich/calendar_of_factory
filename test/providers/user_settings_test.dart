import 'package:calendaroffactory/providers/user_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Defaults on the first start', () async {
    expect(await UserSettings.retrieveThemeFromPreferences(), UserSettings.smellChabor);
    expect(await UserSettings.retrieveCarouselFromPreferences(), '');
  });

  test('Changes are applied, saved and notified', () async {
    var notifications = 0;
    final settings = UserSettings(UserSettings.smellChabor, '')..addListener(() => notifications++);

    settings.changeTheme(UserSettings.vasilky);
    settings.changeTimetableCarousel('8ч смены');
    await pumpEventQueue();

    expect(settings.getUserTheme(), same(UserSettings.themes[UserSettings.vasilky]));
    expect(settings.currentTimetableCarousel, '8ч смены');
    expect(notifications, 2);
    expect(await UserSettings.retrieveThemeFromPreferences(), UserSettings.vasilky);
    expect(await UserSettings.retrieveCarouselFromPreferences(), '8ч смены');
  });

  test('Unknown saved theme falls back to the default one', () {
    expect(UserSettings('Зелёная', '').getUserTheme(), same(UserSettings.themes[UserSettings.smellChabor]));
  });
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserSettings with ChangeNotifier {
  static const smellChabor = 'Фиолетовая';
  static const vasilky = 'Синяя';
  static const longLife = 'Красная';
  static final Map<String, ThemeData> themes = {
    smellChabor: ThemeData(
      primarySwatch: Colors.purple,
      primaryColor: Colors.purple.shade400,
      colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.purple).copyWith(
        primary: Colors.purple.shade400,
        secondary: Colors.purple.shade400,
      ),
      appBarTheme: AppBarTheme(
        color: Colors.purple.shade400,
      ),
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFf3e4f5),
    ),
    vasilky: ThemeData(
      primarySwatch: Colors.blue,
      primaryColor: Colors.blue.shade400,
      colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.blue).copyWith(
        primary: Colors.blue.shade400,
        secondary: Colors.blue.shade400,
      ),
      appBarTheme: AppBarTheme(
        color: Colors.blue.shade400,
      ),
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFe3f2fd),
    ),
    longLife: ThemeData(
      primarySwatch: Colors.red,
      primaryColor: Colors.red.shade400,
      colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.red).copyWith(
        primary: Colors.red.shade400,
        secondary: Colors.red.shade400,
      ),
      appBarTheme: AppBarTheme(
        color: Colors.red.shade400,
      ),
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFfee8e6),
    ),
  };

  /// Themes that are still implemented but not offered to the user.
  /// Remove a name from here to make the theme available again.
  static const Set<String> _hiddenThemes = {longLife};

  static List<String> get availableThemeNames =>
      themes.keys.where((name) => !_hiddenThemes.contains(name)).toList();

  static const _themeKey = 'by.matskevich.calendaroffactory.theme';
  static const _carouselKey = 'by.matskevich.calendaroffactory.carousel';

  String _currentThemeName;
  String _currentTimetableCarousel;

  String get currentThemeName => _currentThemeName;

  String get currentTimetableCarousel => _currentTimetableCarousel;

  UserSettings(this._currentThemeName, this._currentTimetableCarousel);

  void changeTheme(String theme) {
    _currentThemeName = theme;
    SharedPreferences.getInstance().then((prefs) => prefs.setString(_themeKey, theme));
    notifyListeners();
  }

  void changeTimetableCarousel(String timetable) {
    _currentTimetableCarousel = timetable;
    SharedPreferences.getInstance().then((prefs) => prefs.setString(_carouselKey, timetable));
    notifyListeners();
  }

  static Future<String> retrieveThemeFromPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_themeKey);
    // The saved value is left untouched, so it applies again once the theme is no longer hidden.
    if (savedTheme == null || _hiddenThemes.contains(savedTheme)) {
      return availableThemeNames.first;
    }
    return savedTheme;
  }

  static Future<String> retrieveCarouselFromPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_carouselKey) ?? "";
  }

  ThemeData getUserTheme() {
    return themes[_currentThemeName] ?? themes[smellChabor]!;
  }
}

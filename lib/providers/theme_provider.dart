import 'package:flutter/material.dart';

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  void setThemeMode(ThemeMode themeMode) {
    _themeMode = themeMode;
    notifyListeners();
  }

  void setThemeFromString(String theme) {
    switch (theme) {
      case 'Светлая':
        _themeMode = ThemeMode.light;
        break;
      case 'Тёмная':
        _themeMode = ThemeMode.dark;
        break;
      case 'Системная':
      default:
        _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  String get currentThemeString {
    switch (_themeMode) {
      case ThemeMode.light:
        return 'Светлая';
      case ThemeMode.dark:
        return 'Тёмная';
      case ThemeMode.system:
      default:
        return 'Системная';
    }
  }
}
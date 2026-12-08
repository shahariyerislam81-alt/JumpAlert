import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The 4 accent colors shown as dots in the Theme screen.
const kThemeColors = <Color>[
  Color(0xFF00B894), // green
  Color(0xFF6C5CE7), // purple
  Color(0xFFE17055), // orange
  Color(0xFF0984E3), // blue
];

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  int colorIndex = 0;
  bool dark = false;

  Color get seed => kThemeColors[colorIndex];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    colorIndex = p.getInt('tc_color') ?? 0;
    if (colorIndex < 0 || colorIndex >= kThemeColors.length) colorIndex = 0;
    dark = p.getBool('tc_dark') ?? false;
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('tc_color', colorIndex);
    await p.setBool('tc_dark', dark);
  }

  void setColor(int i) {
    colorIndex = i;
    notifyListeners();
    _save();
  }

  void setDark(bool v) {
    dark = v;
    notifyListeners();
    _save();
  }

  void reset() {
    colorIndex = 0;
    dark = false;
    notifyListeners();
    _save();
  }

  /// Fresh white background, black text.
  ThemeData lightTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    ).copyWith(
      surface: Colors.white,
      onSurface: const Color(0xFF111111),
      primary: seed,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
      canvasColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF111111),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: const Color(0xFF111111),
            displayColor: const Color(0xFF111111),
          ),
    );
  }

  /// Black background, white text.
  ThemeData darkTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).copyWith(
      surface: const Color(0xFF0A0A0A),
      onSurface: Colors.white,
      primary: seed,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      canvasColor: const Color(0xFF0A0A0A),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0A0A0A),
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: Colors.white,
            displayColor: Colors.white,
          ),
    );
  }
}

/// Card background that works in both light and dark mode.
Color cardColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1F2430)
        : Colors.white;

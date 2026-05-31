import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeManager with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  ThemeManager() {
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt('themeMode') ?? ThemeMode.system.index;
    _themeMode = ThemeMode.values[themeIndex];
    notifyListeners();
  }

  Future<void> toggleTheme(bool isDarkMode) async {
    _themeMode = isDarkMode ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', _themeMode.index);
    notifyListeners();
  }

  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: Colors.blue[700],
    colorScheme: ColorScheme.light(
      primary: Colors.blue[600]!,
      onPrimary: Colors.white,
      secondary: Colors.blueAccent,
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: Colors.blue[800]!,
      background: const Color.fromRGBO(227, 242, 253, 1),
      onBackground: Colors.blue[800]!,
      error: Colors.red,
      onError: Colors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.blue[700],
      foregroundColor: Colors.white,
    ),
    cardColor: Colors.white,
    textTheme: TextTheme(
      titleLarge: TextStyle(color: Colors.blue[800]),
      bodyLarge: TextStyle(color: Colors.blue[800]),
      bodyMedium: TextStyle(color: Colors.grey[700]),
      titleMedium: TextStyle(color: Colors.blue[800]),
    ),
    iconTheme: IconThemeData(
      color: Colors.blue[700],
    ),
    // Add more light theme properties as needed
  );

  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: Colors.blue[900],
    colorScheme: ColorScheme.dark(
      primary: Colors.blue[700]!,
      onPrimary: Colors.white,
      secondary: Colors.blueAccent[400]!,
      onSecondary: Colors.white,
      surface: Colors.blueGrey[900]!,
      onSurface: Colors.white,
      background: Color(0xFF101A30), // deep blue background
      onBackground: Colors.white,
      error: Colors.redAccent,
      onError: Colors.white,
      primaryContainer: Colors.blue[800],
      onPrimaryContainer: Colors.white,
      secondaryContainer: Colors.blue[900],
      onSecondaryContainer: Colors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.blue[900],
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    ),
    cardColor: Colors.blueGrey[900],
    scaffoldBackgroundColor: Color(0xFF101A30),
    textTheme: TextTheme(
      titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      bodyLarge: TextStyle(color: Colors.white70),
      bodyMedium: TextStyle(color: Colors.blue[100]),
      titleMedium: TextStyle(color: Colors.white),
      labelLarge: TextStyle(color: Colors.blue[200]),
    ),
    iconTheme: IconThemeData(
      color: Colors.blue[200],
    ),
    bottomAppBarTheme: BottomAppBarThemeData(
      color: Colors.blueGrey[900],
    ),
    dialogBackgroundColor: Colors.blueGrey[900],
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.blueGrey[800],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.blue[700]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.blue[700]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.blueAccent[400]!, width: 2),
      ),
      labelStyle: TextStyle(color: Colors.blue[100]),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        textStyle: TextStyle(fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Colors.blueAccent[200],
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.blue[200],
        side: BorderSide(color: Colors.blue[700]!),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.blueGrey[800]!,
      selectedColor: Colors.blue[700]!,
      labelStyle: TextStyle(color: Colors.white),
      secondaryLabelStyle: TextStyle(color: Colors.blue[100]),
      disabledColor: Colors.blueGrey[700]!,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      brightness: Brightness.dark,
    ),
    dividerColor: Colors.blueGrey[700],
    // Add more dark theme properties as needed for blue accent
  );
} 
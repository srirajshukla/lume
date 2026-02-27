import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String keyFontSize = 'font_size';
  static const String keyLineHeight = 'line_height';
  static const String keyLetterSpacing = 'letter_spacing';
  static const String keyDarkMode = 'dark_mode';
  static const String keyFontFamily = 'font_family';
  static const String keyHaptics = 'haptic_feedback';

  // Default values - Optimized for mobile reading
  static const double defaultFontSize = 19.0;
  static const double defaultLineHeight = 1.6;
  static const double defaultLetterSpacing = 0.2;
  static const String defaultFontFamily = 'Merriweather';
  static const bool defaultDarkMode = false;
  static const bool defaultHaptics = true;

  double _fontSize = defaultFontSize;
  double _lineHeight = defaultLineHeight;
  double _letterSpacing = defaultLetterSpacing;
  String _fontFamily = defaultFontFamily;
  bool _isDarkMode = defaultDarkMode;
  bool _isHapticEnabled = defaultHaptics;

  double get fontSize => _fontSize;
  double get lineHeight => _lineHeight;
  double get letterSpacing => _letterSpacing;
  String get fontFamily => _fontFamily;
  bool get isDarkMode => _isDarkMode;
  bool get isHapticEnabled => _isHapticEnabled;

  // Curated list of high-quality reading fonts from Google Fonts
  final List<String> availableFonts = [
    'Merriweather',
    'Lora',
    'Open Sans',
    'Crimson Pro',
    'Lato',
    'Bitter',
    'Ubuntu',
    'Roboto',
    'Source Serif 4',
    'Inconsolata',
  ];

  ThemeProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _fontSize = prefs.getDouble(keyFontSize) ?? defaultFontSize;
    _lineHeight = prefs.getDouble(keyLineHeight) ?? defaultLineHeight;
    _letterSpacing = prefs.getDouble(keyLetterSpacing) ?? defaultLetterSpacing;
    _fontFamily = prefs.getString(keyFontFamily) ?? defaultFontFamily;
    _isDarkMode = prefs.getBool(keyDarkMode) ?? defaultDarkMode;
    _isHapticEnabled = prefs.getBool(keyHaptics) ?? defaultHaptics;
    notifyListeners();
  }

  Future<void> setFontSize(double size) async {
    _fontSize = size;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(keyFontSize, size);
  }

  Future<void> setLineHeight(double height) async {
    _lineHeight = height;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(keyLineHeight, height);
  }

  Future<void> setLetterSpacing(double spacing) async {
    _letterSpacing = spacing;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(keyLetterSpacing, spacing);
  }

  Future<void> setFontFamily(String family) async {
    _fontFamily = family;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFontFamily, family);
  }

  Future<void> toggleDarkMode(bool value) async {
    _isDarkMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyDarkMode, value);
  }

  Future<void> toggleHaptics(bool value) async {
    _isHapticEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyHaptics, value);
  }

  Future<void> resetToDefault() async {
    _fontSize = defaultFontSize;
    _lineHeight = defaultLineHeight;
    _letterSpacing = defaultLetterSpacing;
    _fontFamily = defaultFontFamily;
    _isDarkMode = defaultDarkMode;
    _isHapticEnabled = defaultHaptics;
    
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyFontSize);
    await prefs.remove(keyLineHeight);
    await prefs.remove(keyLetterSpacing);
    await prefs.remove(keyFontFamily);
    await prefs.remove(keyDarkMode);
    await prefs.remove(keyHaptics);
  }
}

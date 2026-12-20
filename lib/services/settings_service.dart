import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _keyScriptUrl = 'apps_script_url';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyWarningThreshold = 'budget_warning_threshold';

  Future<({String scriptUrl, ThemeMode themeMode, int warningThreshold})>
  loadStartupSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      scriptUrl: prefs.getString(_keyScriptUrl) ?? '',
      themeMode: _parseThemeMode(prefs.getString(_keyThemeMode) ?? 'system'),
      warningThreshold: prefs.getInt(_keyWarningThreshold) ?? 80,
    );
  }

  Future<String> loadScriptUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyScriptUrl) ?? '';
  }

  Future<void> saveScriptUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyScriptUrl, url.trim());
  }

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyThemeMode) ?? 'system';
    return _parseThemeMode(raw);
  }

  ThemeMode _parseThemeMode(String raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode.name);
  }

  Future<int> loadWarningThreshold() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyWarningThreshold) ?? 80;
  }

  Future<void> saveWarningThreshold(int percent) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyWarningThreshold, percent.clamp(50, 95));
  }
}

import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/redaction.dart';
import '../strings.dart';

/// Output file type.
enum OutputFormat { jpg, png }

class SettingsService {
  static const _kLanguage = 'language';
  static const _kOnboardingDone = 'onboarding_done';
  static const _kFormat = 'output_format';
  static const _kMaxSide = 'output_max_side';
  static const _kStyle = 'default_style';
  static const _kTheme = 'theme_mode';

  /// Longest side of the saved photo. Larger originals are scaled down.
  static const List<int> sizes = [4096, 2048, 1280];

  SharedPreferences? _prefs;
  bool _onboardingDone = false;
  OutputFormat _format = OutputFormat.jpg;
  int _maxSide = 4096;
  RedactStyle _style = RedactStyle.blur;
  ThemeMode _theme = ThemeMode.system;

  bool get onboardingDone => _onboardingDone;
  OutputFormat get format => _format;
  int get maxSide => _maxSide;
  RedactStyle get defaultStyle => _style;

  /// Follow the phone, or always light / always dark.
  ThemeMode get themeMode => _theme;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    S.lang = prefs.getString(_kLanguage) == AppLang.tr.name ? AppLang.tr : AppLang.en;
    _onboardingDone = prefs.getBool(_kOnboardingDone) ?? false;
    _format = prefs.getString(_kFormat) == OutputFormat.png.name ? OutputFormat.png : OutputFormat.jpg;
    final side = prefs.getInt(_kMaxSide) ?? 4096;
    _maxSide = sizes.contains(side) ? side : 4096;
    _style = RedactStyle.fromName(prefs.getString(_kStyle));
    final theme = prefs.getString(_kTheme);
    _theme = ThemeMode.values.firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system);
  }

  /// Also switches [S.lang] so new builds use the chosen language.
  Future<void> setLanguage(AppLang value) async {
    S.lang = value;
    await _prefs?.setString(_kLanguage, value.name);
  }

  Future<void> setOnboardingDone(bool value) async {
    _onboardingDone = value;
    await _prefs?.setBool(_kOnboardingDone, value);
  }

  Future<void> setFormat(OutputFormat value) async {
    _format = value;
    await _prefs?.setString(_kFormat, value.name);
  }

  Future<void> setMaxSide(int value) async {
    _maxSide = value;
    await _prefs?.setInt(_kMaxSide, value);
  }

  Future<void> setThemeMode(ThemeMode value) async {
    _theme = value;
    await _prefs?.setString(_kTheme, value.name);
  }

  Future<void> setDefaultStyle(RedactStyle value) async {
    _style = value;
    await _prefs?.setString(_kStyle, value.name);
  }
}

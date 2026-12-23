import 'package:flutter/material.dart';

import '../data/repositories/settings_repository.dart';

/// Light, dark, or the same as the phone. Remembered on the phone.
class ThemeViewModel extends ChangeNotifier {
  ThemeViewModel(this._settings);

  final SettingsRepository _settings;

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    _mode = switch (await _settings.themeMode()) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _settings.setThemeMode(mode == ThemeMode.system ? null : mode.name);
  }
}

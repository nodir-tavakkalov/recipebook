import 'package:flutter/material.dart';

import '../data/settings_repository.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider([this._repository]);

  static const _darkModeKey = 'dark_mode';
  static const _ratingKey = 'app_rating';

  final SettingsRepository? _repository;
  bool _darkMode = false;
  int _rating = 0;
  bool _disposed = false;

  bool get darkMode => _darkMode;
  ThemeMode get themeMode => _darkMode ? ThemeMode.dark : ThemeMode.light;

  /// 0 means the user has not rated the app yet, otherwise 1..5.
  int get rating => _rating;

  Future<void> load() async {
    final repository = _repository;
    if (repository == null) return;
    try {
      final values = await repository.getAll();
      _darkMode = values[_darkModeKey] == '1';
      _rating = (int.tryParse(values[_ratingKey] ?? '') ?? 0).clamp(0, 5);
    } catch (_) {
      return; // Defaults are fine if settings cannot be read.
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    await _repository?.set(_darkModeKey, value ? '1' : '0');
  }

  Future<void> setRating(int value) async {
    _rating = value.clamp(1, 5);
    notifyListeners();
    await _repository?.set(_ratingKey, '$_rating');
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

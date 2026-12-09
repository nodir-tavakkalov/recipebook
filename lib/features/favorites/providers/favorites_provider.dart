import 'package:flutter/foundation.dart';

import '../../recipes/models/recipe.dart';

class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider({this._saveFavorite});

  final Future<void> Function(int, bool)? _saveFavorite;
  final _overrides = <int, bool>{};
  final _saving = <int>{};
  bool _disposed = false;

  bool get canEdit => _saveFavorite != null;

  bool isFavorite(Recipe recipe) => _overrides[recipe.id] ?? recipe.isFavorite;

  bool isSaving(int id) => _saving.contains(id);

  Future<void> toggle(Recipe recipe) async {
    final saveFavorite = _saveFavorite;
    if (_disposed || saveFavorite == null || !_saving.add(recipe.id)) return;

    final next = !isFavorite(recipe);
    notifyListeners();
    try {
      await saveFavorite(recipe.id, next);
      if (!_disposed) _overrides[recipe.id] = next;
    } finally {
      _saving.remove(recipe.id);
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

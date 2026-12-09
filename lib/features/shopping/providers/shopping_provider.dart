import 'package:flutter/foundation.dart';

import '../../recipes/models/ingredient.dart';
import '../data/shopping_repository.dart';
import '../models/shopping_item.dart';

class ShoppingProvider extends ChangeNotifier {
  ShoppingProvider(this._repository);

  final ShoppingRepository _repository;
  List<ShoppingItem> _items = const [];
  bool _busy = false;
  bool _loadFailed = false;
  bool _disposed = false;

  List<ShoppingItem> get items => _items;
  bool get busy => _busy;
  bool get loadFailed => _loadFailed;

  Future<void> load() => _run(_repository.getItems, loading: true);

  Future<void> addItem(String name) => _run(() => _repository.addItem(name));

  Future<void> addIngredients(List<Ingredient> ingredients) =>
      _run(() => _repository.addIngredients(ingredients));

  Future<void> setPurchased(int id, bool isPurchased) =>
      _run(() => _repository.setPurchased(id, isPurchased));

  Future<void> deleteItem(int id) => _run(() => _repository.deleteItem(id));

  Future<void> clearPurchased() => _run(_repository.clearPurchased);

  bool get hasPurchased => _items.any((item) => item.isPurchased);

  Future<void> _run(
    Future<List<ShoppingItem>> Function() operation, {
    bool loading = false,
  }) async {
    if (_busy || _disposed) {
      if (loading) return;
      throw StateError('Shopping list is unavailable for another change.');
    }

    _busy = true;
    if (loading) _loadFailed = false;
    notifyListeners();
    try {
      final updated = await operation();
      if (!_disposed) {
        _items = List.unmodifiable(updated);
        _loadFailed = false;
      }
    } catch (_) {
      if (!loading) rethrow;
      _loadFailed = true;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

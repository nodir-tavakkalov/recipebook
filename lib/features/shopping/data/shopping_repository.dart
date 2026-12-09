import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/recipe_database.dart';
import '../../recipes/models/ingredient.dart';
import '../models/shopping_item.dart';

class ShoppingRepository {
  const ShoppingRepository(this._database);

  static const _table = 'shopping_items';
  final RecipeDatabase _database;

  Future<List<ShoppingItem>> getItems() async =>
      _readItems(await _database.database);

  Future<List<ShoppingItem>> addItem(String name) =>
      addIngredients([Ingredient(name: name, quantity: 0, unit: '')]);

  /// Adds ingredients, merging each one into an unpurchased row with the
  /// same name and unit instead of creating a duplicate.
  Future<List<ShoppingItem>> addIngredients(List<Ingredient> ingredients) =>
      _mutate((transaction) async {
        final open = {
          for (final item in await _readItems(transaction))
            if (!item.isPurchased) _key(item.name, item.unit): item,
        };
        for (final ingredient in ingredients) {
          final name = ingredient.name.trim();
          final key = _key(name, ingredient.unit);
          final existing = open[key];
          if (existing == null) {
            final id = await transaction.insert(_table, {
              'name': name,
              'quantity': ingredient.quantity,
              'unit': ingredient.unit,
            });
            open[key] = ShoppingItem(
              id: id,
              name: name,
              quantity: ingredient.quantity,
              unit: ingredient.unit,
            );
          } else {
            final quantity = existing.quantity + ingredient.quantity;
            await transaction.update(
              _table,
              {'quantity': quantity},
              where: 'id = ?',
              whereArgs: [existing.id],
            );
            open[key] = ShoppingItem(
              id: existing.id,
              name: existing.name,
              quantity: quantity,
              unit: existing.unit,
            );
          }
        }
      });

  Future<List<ShoppingItem>> clearPurchased() => _mutate((transaction) async {
    await transaction.delete(_table, where: 'is_purchased = 1');
  });

  static String _key(String name, String unit) =>
      '${name.trim().toLowerCase().replaceAll('ё', 'е')}|${unit.trim().toLowerCase()}';

  Future<List<ShoppingItem>> setPurchased(int id, bool isPurchased) =>
      _mutate((transaction) async {
        await transaction.update(
          _table,
          {'is_purchased': isPurchased ? 1 : 0},
          where: 'id = ?',
          whereArgs: [id],
        );
      });

  Future<List<ShoppingItem>> deleteItem(int id) => _mutate((transaction) async {
    await transaction.delete(_table, where: 'id = ?', whereArgs: [id]);
  });

  Future<List<ShoppingItem>> _mutate(
    Future<void> Function(Transaction) operation,
  ) async {
    final database = await _database.database;
    return database.transaction((transaction) async {
      await operation(transaction);
      return _readItems(transaction);
    });
  }

  Future<List<ShoppingItem>> _readItems(DatabaseExecutor executor) async {
    final rows = await executor.query(_table, orderBy: 'id');
    return [
      for (final row in rows)
        ShoppingItem(
          id: row['id'] as int,
          name: row['name'] as String,
          quantity: (row['quantity'] as num).toDouble(),
          unit: row['unit'] as String,
          isPurchased: row['is_purchased'] == 1,
        ),
    ];
  }
}

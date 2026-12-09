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
      _mutate((transaction) async {
        await transaction.insert(_table, {
          'name': name.trim(),
          'quantity': 0,
          'unit': '',
        });
      });

  Future<List<ShoppingItem>> addIngredients(List<Ingredient> ingredients) =>
      _mutate((transaction) async {
        final batch = transaction.batch();
        for (final ingredient in ingredients) {
          batch.insert(_table, {
            'name': ingredient.name,
            'quantity': ingredient.quantity,
            'unit': ingredient.unit,
          });
        }
        await batch.commit(noResult: true);
      });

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

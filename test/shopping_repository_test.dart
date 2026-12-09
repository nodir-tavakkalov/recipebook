import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:recipebook/core/database/recipe_database.dart';
import 'package:recipebook/features/recipes/models/ingredient.dart';
import 'package:recipebook/features/shopping/data/shopping_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('persists separate ingredients, purchase state and deletion', () async {
    final directory = await Directory.systemTemp.createTemp(
      'recipebook_shopping_',
    );
    final databasePath = path.join(directory.path, 'shopping.db');
    final database = RecipeDatabase(
      factory: databaseFactoryFfi,
      path: databasePath,
      loadSeedRecipes: () async => [],
    );
    addTearDown(() async {
      await database.close();
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete();
    });
    final repository = ShoppingRepository(database);

    expect(await repository.getItems(), isEmpty);
    const tomato = Ingredient(name: 'Помидоры', quantity: 1.5, unit: 'кг');
    final items = await repository.addIngredients(const [
      tomato,
      tomato,
      Ingredient(name: 'Соль', quantity: 0, unit: 'по вкусу'),
    ]);
    final first = items[0];
    final second = items[1];
    expect(items.map((item) => item.name), ['Помидоры', 'Помидоры', 'Соль']);
    expect(first.id, isNot(second.id));
    expect(first.quantity, 1.5);
    expect(first.unit, 'кг');
    expect(items.last.quantity, 0);
    expect(items.last.unit, 'по вкусу');
    expect(items.map((item) => item.isPurchased), [false, false, false]);

    final purchased = await repository.setPurchased(second.id, true);
    expect(purchased.map((item) => item.isPurchased), [false, true, false]);
    await database.close();
    final reopened = await repository.getItems();
    expect(reopened.map((item) => item.isPurchased), [false, true, false]);
    final remaining = await repository.deleteItem(first.id);
    expect(remaining.map((item) => item.id), [second.id, items.last.id]);
    await database.close();
    expect((await repository.getItems()).map((item) => item.id), [
      second.id,
      items.last.id,
    ]);

    final manual = (await repository.addItem('  Молоко 2 л  ')).last;
    expect(manual.name, 'Молоко 2 л');
    expect(manual.quantity, 0);
    expect(manual.unit, isEmpty);
    expect(manual.isPurchased, isFalse);
    await repository.setPurchased(manual.id, true);
    await database.close();
    final saved = (await repository.getItems()).last;
    expect(saved.name, 'Молоко 2 л');
    expect(saved.isPurchased, isTrue);
  });
}

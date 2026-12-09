import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:recipebook/core/database/recipe_database.dart';
import 'package:recipebook/features/recipes/models/ingredient.dart';
import 'package:recipebook/features/shopping/data/shopping_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'merges duplicates, persists purchase state and clears purchased',
    () async {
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
        Ingredient(name: 'Соль', quantity: 0, unit: 'по вкусу'),
      ]);
      expect(items.map((item) => item.name), ['Помидоры', 'Соль']);
      expect(items.first.quantity, 1.5);
      expect(items.first.unit, 'кг');
      expect(items.last.quantity, 0);
      expect(items.last.unit, 'по вкусу');

      // Adding the same recipe again merges rows instead of duplicating them.
      final merged = await repository.addIngredients(const [
        Ingredient(name: ' помидоры ', quantity: 1.5, unit: 'кг'),
        Ingredient(name: 'Соль', quantity: 0, unit: 'по вкусу'),
      ]);
      expect(merged.map((item) => item.id), items.map((item) => item.id));
      expect(merged.first.quantity, 3);

      final tomatoId = items.first.id;
      final purchased = await repository.setPurchased(tomatoId, true);
      expect(purchased.map((item) => item.isPurchased), [true, false]);
      await database.close();
      final reopened = await repository.getItems();
      expect(reopened.map((item) => item.isPurchased), [true, false]);

      // A purchased row is not reused: new tomatoes go to a fresh row.
      final again = await repository.addIngredients(const [tomato]);
      expect(again, hasLength(3));
      expect(again.last.isPurchased, isFalse);

      final cleared = await repository.clearPurchased();
      expect(cleared.map((item) => item.id), isNot(contains(tomatoId)));
      expect(cleared, hasLength(2));
      final remaining = await repository.deleteItem(cleared.first.id);
      expect(remaining, hasLength(1));

      final duplicate = await repository.addItem('Молоко 2 л');
      expect(duplicate, hasLength(2));
      expect((await repository.addItem('молоко 2 л')), hasLength(2));
      await repository.deleteItem(duplicate.last.id);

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
    },
  );
}

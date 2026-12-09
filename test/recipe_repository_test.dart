import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:recipebook/features/recipes/data/built_in_recipes.dart';
import 'package:recipebook/features/recipes/data/recipe_repository.dart';
import 'package:recipebook/features/recipes/models/cooking_step.dart';
import 'package:recipebook/features/recipes/models/ingredient.dart';
import 'package:recipebook/features/recipes/models/recipe.dart';
import 'package:recipebook/core/database/recipe_database.dart';
import 'package:recipebook/features/shopping/data/shopping_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _customRecipe = Recipe(
  title: "Салат от О'Коннора",
  description: 'Пользовательская запись.',
  category: 'Салаты',
  cookingTime: 10,
  difficulty: 'легко',
  servings: 2,
  ingredients: [Ingredient(name: 'Морковь', quantity: 1.5, unit: 'шт.')],
  steps: [CookingStep(stepNumber: 1, description: 'Натереть морковь.')],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test(
    'seeds the bundled catalog once and keeps user data after reopening',
    () async {
      var seedCalls = 0;
      final store = await _createStore(() {
        seedCalls++;
        return loadBuiltInRecipes();
      });
      final recipes = RecipeRepository(store);

      final lists = await Future.wait([
        recipes.getRecipes(),
        recipes.getRecipes(),
      ]);
      final catalog = lists.first;
      expect(catalog, hasLength(24));
      expect(
        lists.last.map((recipe) => recipe.id),
        catalog.map((recipe) => recipe.id),
      );
      expect(catalog.map((recipe) => recipe.category).toSet(), hasLength(8));
      expect(catalog.map((recipe) => recipe.title).toSet(), hasLength(24));
      expect(catalog.first.title, 'Паста карбонара');
      expect(catalog.first.ingredients, isNotEmpty);
      expect(catalog.first.steps.map((step) => step.stepNumber), [1, 2, 3, 4]);
      expect(catalog.every((recipe) => !recipe.isCustom), isTrue);

      final id = await recipes.createRecipe(_customRecipe);
      await store.close();

      final reopened = await recipes.getRecipes();
      expect(seedCalls, 1);
      expect(reopened, hasLength(25));
      final saved = await recipes.getRecipe(id);
      expect(saved?.title, _customRecipe.title);
      expect(saved?.isCustom, isTrue);
      expect(saved?.ingredients.single.quantity, 1.5);
      expect(saved?.ingredients.single.recipeId, id);
      expect(saved?.steps.single.recipeId, id);
    },
  );

  test('saves built-in and custom favorite changes after reopening', () async {
    final store = await _createStore(loadBuiltInRecipes);
    final recipes = RecipeRepository(store);
    final original = (await recipes.getRecipes()).first;
    final customId = await recipes.createRecipe(_customRecipe);

    await recipes.setFavorite(original.id, true);
    await recipes.setFavorite(customId, true);
    await store.close();

    final saved = await recipes.getRecipe(original.id);
    expect(saved?.isFavorite, isTrue);
    expect(saved?.title, original.title);
    expect(
      saved?.ingredients.map((ingredient) => (ingredient.id, ingredient.name)),
      original.ingredients.map(
        (ingredient) => (ingredient.id, ingredient.name),
      ),
    );
    expect(
      saved?.steps.map((step) => (step.id, step.description)),
      original.steps.map((step) => (step.id, step.description)),
    );
    expect((await recipes.getRecipe(customId))?.isFavorite, isTrue);

    await recipes.setFavorite(original.id, false);
    await recipes.setFavorite(customId, false);
    await store.close();

    expect((await recipes.getRecipe(original.id))?.isFavorite, isFalse);
    expect((await recipes.getRecipe(customId))?.isFavorite, isFalse);
  });

  test('adds catalog photos when reopening a version 1 database', () async {
    Recipe catalogRecipe(String imagePath) => Recipe(
      title: 'Паста карбонара',
      description: 'Рецепт из каталога.',
      category: 'Ужины',
      cookingTime: 25,
      difficulty: 'средне',
      servings: 2,
      imagePath: imagePath,
    );
    const oldPhoto = 'assets/images/carbonara.jpg';
    const newPhoto = 'assets/images/carbonara-new.jpg';
    const userPhoto = 'custom-photo.jpg';
    var seedPhoto = oldPhoto;
    final store = await _createStore(() async => [catalogRecipe(seedPhoto)]);
    final recipes = RecipeRepository(store);
    final shopping = ShoppingRepository(store);

    final original = (await recipes.getRecipes()).single;
    final customId = await recipes.createRecipe(catalogRecipe(userPhoto));
    await recipes.setFavorite(original.id, true);
    final item = (await shopping.addItem('Молоко')).single;
    await shopping.setPurchased(item.id, true);
    await (await store.database).setVersion(1);
    await store.close();
    seedPhoto = newPhoto;

    final reopened = await recipes.getRecipes();
    expect(reopened.map((recipe) => recipe.id), [original.id, customId]);
    expect(reopened.first.imagePath, newPhoto);
    expect(reopened.first.isFavorite, isTrue);
    expect(reopened.last.imagePath, userPhoto);
    expect(reopened.last.isCustom, isTrue);
    final purchase = (await shopping.getItems()).single;
    expect(
      (purchase.id, purchase.name, purchase.isPurchased),
      (item.id, 'Молоко', true),
    );
  });

  test('setFavorite fails when the recipe does not exist', () async {
    final store = await _createStore(loadBuiltInRecipes);
    final recipes = RecipeRepository(store);

    await expectLater(recipes.setFavorite(-1, true), throwsStateError);
  });

  test(
    'updates custom recipes atomically and removes dependent rows',
    () async {
      final store = await _createStore(loadBuiltInRecipes);
      final recipes = RecipeRepository(store);
      final builtIn = (await recipes.getRecipes()).first;
      expect(await recipes.updateRecipe(builtIn), isFalse);
      expect(await recipes.deleteRecipe(builtIn.id), isFalse);

      final id = await recipes.createRecipe(_customRecipe);
      Recipe editedRecipe(List<CookingStep> steps) => Recipe(
        id: id,
        title: 'Обновлённый салат',
        description: 'Пользовательская запись после правки.',
        category: 'Салаты',
        cookingTime: 15,
        difficulty: 'легко',
        servings: 3,
        ingredients: const [
          Ingredient(name: 'Яблоко', quantity: 2, unit: 'шт.'),
        ],
        steps: steps,
      );

      const step = CookingStep(stepNumber: 1, description: 'Нарезать яблоки.');
      await expectLater(
        recipes.updateRecipe(editedRecipe([step, step])),
        throwsA(isA<DatabaseException>()),
      );
      final unchanged = await recipes.getRecipe(id);
      expect(unchanged?.title, _customRecipe.title);
      expect(unchanged?.ingredients.single.name, 'Морковь');
      expect(unchanged?.steps.single.description, 'Натереть морковь.');

      expect(await recipes.updateRecipe(editedRecipe([step])), isTrue);
      final saved = await recipes.getRecipe(id);
      expect(saved?.title, 'Обновлённый салат');
      expect(saved?.ingredients.single.name, 'Яблоко');
      expect(saved?.steps.single.description, step.description);
      expect(await recipes.deleteRecipe(id), isTrue);
      expect(await recipes.getRecipe(id), isNull);

      final db = await store.database;
      for (final table in ['ingredients', 'cooking_steps']) {
        final orphans = await db.query(
          table,
          where: 'recipe_id = ?',
          whereArgs: [id],
        );
        expect(orphans, isEmpty);
      }
    },
  );

  test('retries database initialization after a seed loading error', () async {
    var attempts = 0;
    final store = await _createStore(() async {
      if (++attempts == 1) {
        throw StateError('Test seed is temporarily unavailable.');
      }
      return loadBuiltInRecipes();
    });
    final recipes = RecipeRepository(store);

    await expectLater(recipes.getRecipes(), throwsA(isA<StateError>()));
    expect(await recipes.getRecipes(), hasLength(24));
    expect(attempts, 2);
  });
}

Future<RecipeDatabase> _createStore(
  Future<List<Recipe>> Function() seed,
) async {
  final directory = await Directory.systemTemp.createTemp(
    'recipebook_db_test_',
  );
  final databasePath = path.join(directory.path, 'recipebook_test.db');
  final database = RecipeDatabase(
    factory: databaseFactoryFfi,
    path: databasePath,
    loadSeedRecipes: seed,
  );
  addTearDown(() async {
    await database.close();
    if (await databaseFactoryFfi.databaseExists(databasePath)) {
      await databaseFactoryFfi.deleteDatabase(databasePath);
    }
    await directory.delete();
  });
  return database;
}

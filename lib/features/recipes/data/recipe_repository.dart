import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/recipe_database.dart';
import '../models/cooking_step.dart';
import '../models/ingredient.dart';
import '../models/recipe.dart';

class RecipeRepository {
  const RecipeRepository(this._database);

  final RecipeDatabase _database;

  Future<List<Recipe>> getRecipes() async {
    final database = await _database.database;
    return database.transaction((transaction) => _readRecipes(transaction));
  }

  Future<Recipe?> getRecipe(int id) async {
    final database = await _database.database;
    return database.transaction((transaction) async {
      final recipes = await _readRecipes(transaction, id: id);
      return recipes.firstOrNull;
    });
  }

  Future<void> setFavorite(int id, bool isFavorite) async {
    final database = await _database.database;
    final updated = await database.update(
      'recipes',
      {'is_favorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (updated == 0) {
      throw StateError('Recipe $id does not exist.');
    }
  }

  Future<int> createRecipe(Recipe recipe) async {
    final database = await _database.database;
    return database.transaction(
      (transaction) => insertRecipe(transaction, recipe, isCustom: true),
    );
  }

  Future<bool> updateRecipe(Recipe recipe) async {
    final database = await _database.database;
    return database.transaction((transaction) async {
      final count = await transaction.update(
        'recipes',
        recipeFields(recipe),
        where: 'id = ? AND is_custom = 1',
        whereArgs: [recipe.id],
      );
      if (count == 0) return false;

      await transaction.delete(
        'ingredients',
        where: 'recipe_id = ?',
        whereArgs: [recipe.id],
      );
      await transaction.delete(
        'cooking_steps',
        where: 'recipe_id = ?',
        whereArgs: [recipe.id],
      );
      await insertRecipeChildren(transaction, recipe.id, recipe);
      return true;
    });
  }

  Future<bool> deleteRecipe(int id) async {
    final database = await _database.database;
    final count = await database.delete(
      'recipes',
      where: 'id = ? AND is_custom = 1',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<List<Recipe>> _readRecipes(
    DatabaseExecutor executor, {
    int? id,
  }) async {
    final args = id == null ? null : [id];
    final rows = await executor.query(
      'recipes',
      where: id == null ? null : 'id = ?',
      whereArgs: args,
      orderBy: 'id',
    );
    if (rows.isEmpty) return [];

    final childWhere = id == null ? null : 'recipe_id = ?';
    final ingredientRows = await executor.query(
      'ingredients',
      where: childWhere,
      whereArgs: args,
      orderBy: 'recipe_id, id',
    );
    final stepRows = await executor.query(
      'cooking_steps',
      where: childWhere,
      whereArgs: args,
      orderBy: 'recipe_id, step_number',
    );

    final ingredients = <int, List<Ingredient>>{};
    for (final row in ingredientRows) {
      final recipeId = row['recipe_id'] as int;
      (ingredients[recipeId] ??= []).add(
        Ingredient(
          id: row['id'] as int,
          recipeId: recipeId,
          name: row['name'] as String,
          quantity: (row['quantity'] as num).toDouble(),
          unit: row['unit'] as String,
        ),
      );
    }

    final steps = <int, List<CookingStep>>{};
    for (final row in stepRows) {
      final recipeId = row['recipe_id'] as int;
      (steps[recipeId] ??= []).add(
        CookingStep(
          id: row['id'] as int,
          recipeId: recipeId,
          stepNumber: row['step_number'] as int,
          description: row['description'] as String,
        ),
      );
    }

    return [
      for (final row in rows)
        Recipe(
          id: row['id'] as int,
          title: row['title'] as String,
          description: row['description'] as String,
          category: row['category'] as String,
          cookingTime: row['cooking_time'] as int,
          difficulty: row['difficulty'] as String,
          servings: row['servings'] as int,
          imagePath: row['image_path'] as String,
          isFavorite: row['is_favorite'] == 1,
          isCustom: row['is_custom'] == 1,
          ingredients: ingredients[row['id']] ?? const [],
          steps: steps[row['id']] ?? const [],
        ),
    ];
  }
}

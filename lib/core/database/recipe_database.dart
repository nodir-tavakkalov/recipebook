import 'package:sqflite_common/sqlite_api.dart';

import '../../features/recipes/models/recipe.dart';

class RecipeDatabase {
  RecipeDatabase({
    required this._factory,
    required this._path,
    required this._loadSeedRecipes,
  });

  final DatabaseFactory _factory;
  final String _path;
  final Future<List<Recipe>> Function() _loadSeedRecipes;
  Future<Database>? _opening;
  Future<void>? _closing;

  Future<Database> get database async {
    final closing = _closing;
    if (closing != null) await closing;

    return _opening ??= Future<Database>.sync(_open)
        .onError<Object>((error, stack) {
          _opening = null;
          Error.throwWithStackTrace(error, stack);
        });
  }

  Future<Database> _open() => _factory.openDatabase(
    _path,
    options: OpenDatabaseOptions(
      version: 3,
      onConfigure: (database) => database.execute('PRAGMA foreign_keys = ON'),
      onCreate: _create,
      onUpgrade: _upgrade,
    ),
  );

  Future<void> close() =>
      _closing ??= _close().whenComplete(() => _closing = null);

  Future<void> _close() async {
    final opening = _opening;
    _opening = null;
    if (opening == null) return;

    final database = await opening;
    await database.close();
  }

  Future<void> _upgrade(Database database, int oldVersion, int _) async {
    if (oldVersion < 2) await _refreshSeedImages(database);
    if (oldVersion < 3) await _createSettings(database);
  }

  Future<void> _createSettings(DatabaseExecutor database) =>
      database.execute('''
    CREATE TABLE IF NOT EXISTS app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');

  Future<void> _refreshSeedImages(Database database) async {
    final batch = database.batch();
    for (final recipe in await _loadSeedRecipes()) {
      if (recipe.imagePath.isEmpty) continue;
      batch.update(
        'recipes',
        {'image_path': recipe.imagePath},
        where:
            "is_custom = 0 AND title = ? AND category = ? "
            "AND (image_path = '' OR image_path LIKE 'assets/images/%')",
        whereArgs: [recipe.title, recipe.category],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> _create(Database database, int version) async {
    await database.execute('''
      CREATE TABLE recipes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL CHECK (length(trim(title)) > 0),
        description TEXT NOT NULL,
        category TEXT NOT NULL CHECK (length(trim(category)) > 0),
        cooking_time INTEGER NOT NULL CHECK (cooking_time > 0),
        difficulty TEXT NOT NULL CHECK (length(trim(difficulty)) > 0),
        servings INTEGER NOT NULL CHECK (servings > 0),
        image_path TEXT NOT NULL DEFAULT '',
        is_favorite INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0, 1)),
        is_custom INTEGER NOT NULL DEFAULT 0 CHECK (is_custom IN (0, 1))
      )
    ''');
    await database.execute('''
      CREATE TABLE ingredients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
        name TEXT NOT NULL CHECK (length(trim(name)) > 0),
        quantity REAL NOT NULL CHECK (quantity >= 0),
        unit TEXT NOT NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX ingredients_by_recipe ON ingredients(recipe_id)',
    );
    await database.execute('''
      CREATE TABLE cooking_steps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
        step_number INTEGER NOT NULL CHECK (step_number > 0),
        description TEXT NOT NULL CHECK (length(trim(description)) > 0),
        UNIQUE (recipe_id, step_number)
      )
    ''');
    await database.execute('''
      CREATE TABLE shopping_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL CHECK (length(trim(name)) > 0),
        quantity REAL NOT NULL CHECK (quantity >= 0),
        unit TEXT NOT NULL,
        is_purchased INTEGER NOT NULL DEFAULT 0 CHECK (is_purchased IN (0, 1))
      )
    ''');
    await _createSettings(database);

    for (final recipe in await _loadSeedRecipes()) {
      await insertRecipe(database, recipe, isCustom: false);
    }
  }
}

Map<String, Object?> recipeFields(Recipe recipe) => {
  'title': recipe.title,
  'description': recipe.description,
  'category': recipe.category,
  'cooking_time': recipe.cookingTime,
  'difficulty': recipe.difficulty,
  'servings': recipe.servings,
  'image_path': recipe.imagePath,
};

Future<int> insertRecipe(
  DatabaseExecutor executor,
  Recipe recipe, {
  required bool isCustom,
}) async {
  final id = await executor.insert('recipes', {
    ...recipeFields(recipe),
    'is_favorite': recipe.isFavorite ? 1 : 0,
    'is_custom': isCustom ? 1 : 0,
  });
  await insertRecipeChildren(executor, id, recipe);
  return id;
}

Future<void> insertRecipeChildren(
  DatabaseExecutor executor,
  int recipeId,
  Recipe recipe,
) async {
  if (recipe.ingredients.isEmpty && recipe.steps.isEmpty) return;

  final batch = executor.batch();
  for (final ingredient in recipe.ingredients) {
    batch.insert('ingredients', {
      'recipe_id': recipeId,
      'name': ingredient.name,
      'quantity': ingredient.quantity,
      'unit': ingredient.unit,
    });
  }
  for (final step in recipe.steps) {
    batch.insert('cooking_steps', {
      'recipe_id': recipeId,
      'step_number': step.stepNumber,
      'description': step.description,
    });
  }
  await batch.commit(noResult: true);
}

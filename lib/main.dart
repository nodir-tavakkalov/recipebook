import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart' as native;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app/app.dart';
import 'core/database/recipe_database.dart';
import 'features/recipes/data/built_in_recipes.dart';
import 'features/recipes/data/recipe_repository.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/shopping/data/shopping_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final database = RecipeDatabase(
    factory: kIsWeb ? databaseFactoryFfiWeb : native.databaseFactory,
    path: 'recipebook.db',
    loadSeedRecipes: loadBuiltInRecipes,
  );
  final repository = RecipeRepository(database);

  runApp(
    RecipeBookApp(
      loadRecipes: repository.getRecipes,
      saveFavorite: repository.setFavorite,
      recipeRepository: repository,
      shoppingRepository: ShoppingRepository(database),
      settingsRepository: SettingsRepository(database),
    ),
  );
}

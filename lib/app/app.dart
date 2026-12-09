import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../features/favorites/providers/favorites_provider.dart';
import '../features/recipes/data/recipe_repository.dart';
import '../features/recipes/models/recipe.dart';
import '../features/recipes/providers/recipe_editor.dart';
import '../features/shopping/data/shopping_repository.dart';
import '../features/shopping/providers/shopping_provider.dart';
import 'navigation/recipe_book_shell.dart';
import 'theme/app_theme.dart';

class RecipeBookApp extends StatelessWidget {
  const RecipeBookApp({
    required this.loadRecipes,
    this.saveFavorite,
    this.recipeRepository,
    this.shoppingRepository,
    super.key,
  });

  final Future<List<Recipe>> Function() loadRecipes;
  final Future<void> Function(int id, bool isFavorite)? saveFavorite;
  final RecipeRepository? recipeRepository;
  final ShoppingRepository? shoppingRepository;

  @override
  Widget build(BuildContext context) {
    final repository = recipeRepository;
    final shopping = shoppingRepository;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => FavoritesProvider(saveFavorite: saveFavorite),
        ),
        ChangeNotifierProvider<RecipeEditor?>(
          create: (_) => repository == null ? null : RecipeEditor(repository),
        ),
        ChangeNotifierProvider<ShoppingProvider?>(
          create: (_) =>
              shopping == null ? null : (ShoppingProvider(shopping)..load()),
        ),
      ],
      child: MaterialApp(
        title: 'RecipeBook',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ru')],
        home: RecipeBookShell(loadRecipes: loadRecipes),
      ),
    );
  }
}

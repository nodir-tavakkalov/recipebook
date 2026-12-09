import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/categories/screens/categories_screen.dart';
import '../../features/favorites/screens/favorites_screen.dart';
import '../../features/recipes/models/recipe.dart';
import '../../features/recipes/providers/recipe_editor.dart';
import '../../features/recipes/screens/add_recipe_screen.dart';
import '../../features/recipes/screens/home_screen.dart';
import '../../features/shopping/screens/shopping_screen.dart';

class RecipeBookShell extends StatefulWidget {
  const RecipeBookShell({required this.loadRecipes, super.key});

  final Future<List<Recipe>> Function() loadRecipes;

  @override
  State<RecipeBookShell> createState() => _RecipeBookShellState();
}

class _RecipeBookShellState extends State<RecipeBookShell> {
  static const _addDestination = 2;
  int _selectedDestination = 0;
  late Future<List<Recipe>> _recipes;
  late final RecipeEditor? _editor;

  @override
  void initState() {
    super.initState();
    _recipes = Future.sync(widget.loadRecipes);
    _editor = context.read<RecipeEditor?>();
    _editor?.addListener(_retryLoad);
  }

  @override
  void dispose() {
    _editor?.removeListener(_retryLoad);
    super.dispose();
  }

  void _retryLoad() {
    final recipes = Future.sync(widget.loadRecipes);
    setState(() {
      _recipes = recipes;
    });
  }

  void _selectDestination(int destination) {
    FocusManager.instance.primaryFocus?.unfocus();

    if (destination == _addDestination) {
      Navigator.of(context).push<Recipe>(
        MaterialPageRoute(builder: (context) => const AddRecipeScreen()),
      );
      return;
    }

    setState(() => _selectedDestination = destination);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tab = _selectedDestination < _addDestination
        ? _selectedDestination
        : _selectedDestination - 1;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<Recipe>>(
          future: _recipes,
          builder: (context, snapshot) {
            if (!snapshot.hasData &&
                snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Загрузка рецептов',
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      const Text(
                        'Не удалось загрузить рецепты',
                        textAlign: TextAlign.center,
                      ),
                      FilledButton(
                        onPressed: _retryLoad,
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final recipes = snapshot.requireData;
            return IndexedStack(
              index: tab,
              children: [
                HomeScreen(recipes: recipes),
                CategoriesScreen(recipes: recipes),
                FavoritesScreen(recipes: recipes),
                ShoppingScreen(onBrowseRecipes: () => _selectDestination(0)),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 12,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _selectedDestination,
          onDestinationSelected: _selectDestination,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Главная',
            ),
            const NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'Категории',
            ),
            NavigationDestination(
              icon: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Icon(Icons.add_rounded, color: colors.onPrimary),
                ),
              ),
              label: 'Добавить',
            ),
            const NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Избранное',
            ),
            const NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined),
              selectedIcon: Icon(Icons.shopping_bag_rounded),
              label: 'Покупки',
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../categories/models/recipe_category.dart';
import '../../categories/screens/category_recipes_screen.dart';
import '../../favorites/widgets/favorite_button.dart';
import '../models/recipe.dart';
import '../widgets/recipe_card.dart';
import '../widgets/recipe_filter_dialog.dart';
import '../widgets/recipe_image.dart';
import 'recipe_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.recipes, super.key});

  final List<Recipe> recipes;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  RecipeFilters _filters = const RecipeFilters();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalize(String text) =>
      text.trim().toLowerCase().replaceAll('ё', 'е');

  void _onSearchChanged(String text) {
    setState(() {
      _query = _normalize(text);
    });
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final filters = await showDialog<RecipeFilters>(
      context: context,
      builder: (context) => RecipeFilterDialog(filters: _filters),
    );
    if (!mounted || filters == null) return;
    setState(() {
      _filters = filters;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final recipes = widget.recipes;
    final hasActiveSearch = _query.isNotEmpty || _filters.isActive;
    final featuredRecipe = hasActiveSearch ? null : recipes.firstOrNull;
    final visibleRecipes = hasActiveSearch
        ? recipes.where((recipe) {
            return _normalize(recipe.title).contains(_query) &&
                _filters.matches(recipe);
          }).toList()
        : recipes;

    void openRecipe(Recipe recipe) {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => RecipeDetailsScreen(recipe: recipe),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      spacing: 10,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Icon(
                              Icons.restaurant_menu_rounded,
                              color: colors.onPrimary,
                              size: 20,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'RecipeBook',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        'Что приготовим сегодня?',
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontFamily: 'serif',
                          fontWeight: FontWeight.w600,
                          height: 1.12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('recipe-search'),
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'Поиск по рецептам',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Очистить поиск',
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () {
                                        _searchController.clear();
                                        _onSearchChanged('');
                                      },
                                    ),
                              filled: true,
                              fillColor: colors.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: colors.outlineVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: _openFilters,
                          tooltip: 'Фильтры',
                          icon: const Icon(Icons.tune_rounded),
                        ),
                      ],
                    ),
                    if (_filters.isActive) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          if (_filters.category case final category?)
                            Chip(label: Text(category.label)),
                          if (_filters.difficulty case final difficulty?)
                            Chip(label: Text(difficulty.label)),
                          if (_filters.maxMinutes case final limit?)
                            Chip(label: Text('До $limit мин')),
                          TextButton(
                            onPressed: () => setState(() {
                              _filters = const RecipeFilters();
                            }),
                            child: const Text('Сбросить фильтры'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final category in RecipeCategory.values)
                            ActionChip(
                              avatar: Icon(
                                category.icon,
                                color: colors.primary,
                              ),
                              label: Text(category.label),
                              side: BorderSide.none,
                              backgroundColor: colors.primaryContainer,
                              onPressed: () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (context) => CategoryRecipesScreen(
                                    category: category,
                                    recipes: recipes,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (featuredRecipe != null) ...[
                      const SizedBox(height: 20),
                      const _SectionHeading('Популярные рецепты'),
                      const SizedBox(height: 12),
                      _FeaturedRecipeCard(
                        recipe: featuredRecipe,
                        onTap: () => openRecipe(featuredRecipe),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _SectionHeading(
                      hasActiveSearch ? 'Результаты поиска' : 'Все рецепты',
                    ),
                    if (visibleRecipes.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          hasActiveSearch
                              ? 'Рецепты не найдены'
                              : 'Рецептов пока нет',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              sliver: SliverList.separated(
                itemCount: visibleRecipes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final recipe = visibleRecipes[index];
                  return RecipeCard(
                    recipe: recipe,
                    onTap: () => openRecipe(recipe),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _FeaturedRecipeCard extends StatelessWidget {
  const _FeaturedRecipeCard({required this.recipe, required this.onTap});

  final Recipe recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(child: RecipeImage(recipe: recipe)),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xDB15130E)],
                  stops: [0.18, 0.78],
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 118, 16, 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            recipe.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${recipe.cookingTime} мин · ${recipe.difficulty}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 12,
            end: 12,
            child: FavoriteButton(recipe: recipe, onImage: true),
          ),
        ],
      ),
    );
  }
}

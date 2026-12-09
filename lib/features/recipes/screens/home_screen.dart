import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../settings/screens/settings_screen.dart';

import '../../categories/models/recipe_category.dart';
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

  bool _matchesQuery(Recipe recipe) =>
      _query.isEmpty ||
      _normalize(recipe.title).contains(_query) ||
      recipe.ingredients.any(
        (ingredient) => _normalize(ingredient.name).contains(_query),
      );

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

  void _selectCategory(RecipeCategory? category) {
    setState(() {
      _filters = RecipeFilters(
        category: category,
        difficulty: _filters.difficulty,
        maxMinutes: _filters.maxMinutes,
      );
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
            return _matchesQuery(recipe) && _filters.matches(recipe);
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
                        IconButton(
                          tooltip: 'Настройки',
                          color: colors.onSurfaceVariant,
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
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
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          height: 1.12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: AppPalette.softShadow,
                            ),
                            child: TextField(
                              key: const ValueKey('recipe-search'),
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: 'Блюдо или ингредиент',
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
                              ),
                            ),
                          ),
                        ),
                        IconButton.filled(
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
                          ChoiceChip(
                            label: const Text('Все'),
                            selected: _filters.category == null,
                            onSelected: (_) => _selectCategory(null),
                          ),
                          for (final category in RecipeCategory.values)
                            ChoiceChip(
                              avatar: Icon(
                                category.icon,
                                color: _filters.category == category
                                    ? colors.onPrimary
                                    : colors.onSurface,
                              ),
                              label: Text(category.label),
                              selected: _filters.category == category,
                              onSelected: (selected) =>
                                  _selectCategory(selected ? category : null),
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
                  colors: [Colors.transparent, Color(0xD91A1D1F)],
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
                              fontWeight: FontWeight.w700,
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

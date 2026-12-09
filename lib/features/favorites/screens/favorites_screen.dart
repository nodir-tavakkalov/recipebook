import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/empty_list_view.dart';
import '../../recipes/models/recipe.dart';
import '../../recipes/screens/recipe_details_screen.dart';
import '../../recipes/widgets/recipe_card.dart';
import '../providers/favorites_provider.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({required this.recipes, super.key});

  final List<Recipe> recipes;

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider?>();
    final savedRecipes = recipes
        .where((recipe) => favorites?.isFavorite(recipe) ?? recipe.isFavorite)
        .toList(growable: false);

    if (savedRecipes.isEmpty) {
      return const EmptyListView(
        title: 'Избранное',
        icon: Icons.favorite_border_rounded,
        message: 'Нет избранных рецептов',
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Semantics(
                  header: true,
                  child: Text(
                    'Избранное',
                    style: Theme.of(context).textTheme.headlineLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              sliver: SliverList.separated(
                itemCount: savedRecipes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final recipe = savedRecipes[index];
                  return RecipeCard(
                    key: ValueKey(recipe.id),
                    recipe: recipe,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (context) =>
                            RecipeDetailsScreen(recipe: recipe),
                      ),
                    ),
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

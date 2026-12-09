import 'package:flutter/material.dart';

import '../../../core/widgets/empty_list_view.dart';
import '../../recipes/models/recipe.dart';
import '../../recipes/screens/recipe_details_screen.dart';
import '../../recipes/widgets/recipe_card.dart';
import '../models/recipe_category.dart';

class CategoryRecipesScreen extends StatelessWidget {
  const CategoryRecipesScreen({
    super.key,
    required this.category,
    required this.recipes,
  });

  final RecipeCategory category;
  final List<Recipe> recipes;

  @override
  Widget build(BuildContext context) {
    final categoryRecipes = recipes
        .where((recipe) => recipe.category == category.label)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(category.label)),
      body: SafeArea(
        top: false,
        child: categoryRecipes.isEmpty
            ? EmptyListView(
                icon: category.icon,
                message: 'В этой категории пока нет рецептов',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                itemCount: categoryRecipes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final recipe = categoryRecipes[index];
                  return RecipeCard(
                    recipe: recipe,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) =>
                            RecipeDetailsScreen(recipe: recipe),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

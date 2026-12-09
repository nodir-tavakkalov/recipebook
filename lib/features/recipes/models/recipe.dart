import 'cooking_step.dart';
import 'ingredient.dart';

class Recipe {
  const Recipe({
    this.id = 0,
    required this.title,
    required this.description,
    required this.category,
    required this.cookingTime,
    required this.difficulty,
    required this.servings,
    this.imagePath = '',
    this.isFavorite = false,
    this.isCustom = false,
    this.ingredients = const [],
    this.steps = const [],
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final int cookingTime;
  final String difficulty;
  final int servings;
  final String imagePath;
  final bool isFavorite;
  final bool isCustom;
  final List<Ingredient> ingredients;
  final List<CookingStep> steps;
}

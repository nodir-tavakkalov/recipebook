import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/cooking_step.dart';
import '../models/ingredient.dart';
import '../models/recipe.dart';

Future<List<Recipe>> loadBuiltInRecipes() async {
  final source = await rootBundle.loadString('assets/data/recipes.json');
  return parseBuiltInRecipes(source);
}

List<Recipe> parseBuiltInRecipes(String source) {
  final rows = (jsonDecode(source) as List<Object?>)
      .cast<Map<String, Object?>>();
  return List.unmodifiable(rows.map(_parseRecipe));
}

Recipe _parseRecipe(Map<String, Object?> row) {
  final ingredients = (row['ingredients']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final steps = (row['steps']! as List<Object?>).cast<String>();
  return Recipe(
    title: row['title']! as String,
    description: row['description']! as String,
    category: row['category']! as String,
    cookingTime: row['cookingTime']! as int,
    difficulty: row['difficulty']! as String,
    servings: row['servings']! as int,
    imagePath: row['imagePath'] as String? ?? '',
    ingredients: List.unmodifiable(
      ingredients.map(
        (ingredient) => Ingredient(
          name: ingredient['name']! as String,
          quantity: (ingredient['quantity']! as num).toDouble(),
          unit: ingredient['unit']! as String,
        ),
      ),
    ),
    steps: List.unmodifiable([
      for (final (index, description) in steps.indexed)
        CookingStep(stepNumber: index + 1, description: description),
    ]),
  );
}

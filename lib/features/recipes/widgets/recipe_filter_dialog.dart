import 'package:flutter/material.dart';

import '../../categories/models/recipe_category.dart';
import '../models/recipe.dart';

enum RecipeDifficulty {
  easy('Легко'),
  medium('Средне'),
  hard('Сложно');

  const RecipeDifficulty(this.label);

  final String label;
}

class RecipeFilters {
  const RecipeFilters({this.category, this.difficulty, this.maxMinutes});

  final RecipeCategory? category;
  final RecipeDifficulty? difficulty;
  final int? maxMinutes;

  bool get isActive =>
      category != null || difficulty != null || maxMinutes != null;

  bool matches(Recipe recipe) {
    final limit = maxMinutes;
    return (category == null || recipe.category == category?.label) &&
        (difficulty == null ||
            recipe.difficulty.toLowerCase() ==
                difficulty?.label.toLowerCase()) &&
        (limit == null || recipe.cookingTime <= limit);
  }
}

class RecipeFilterDialog extends StatefulWidget {
  const RecipeFilterDialog({required this.filters, super.key});

  final RecipeFilters filters;

  @override
  State<RecipeFilterDialog> createState() => _RecipeFilterDialogState();
}

class _RecipeFilterDialogState extends State<RecipeFilterDialog> {
  static const _timeOptions = [15, 30, 45, 60, 90];

  late RecipeCategory? _category;
  late RecipeDifficulty? _difficulty;
  late int? _maxMinutes;

  @override
  void initState() {
    super.initState();
    _category = widget.filters.category;
    _difficulty = widget.filters.difficulty;
    _maxMinutes = widget.filters.maxMinutes;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Фильтры рецептов'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          DropdownButtonFormField<RecipeCategory>(
            key: const ValueKey('recipe-filter-category'),
            initialValue: _category,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Категория'),
            hint: const Text('Все категории'),
            items: [
              const DropdownMenuItem(child: Text('Все категории')),
              for (final category in RecipeCategory.values)
                DropdownMenuItem(value: category, child: Text(category.label)),
            ],
            onChanged: (category) => _category = category,
          ),
          DropdownButtonFormField<RecipeDifficulty>(
            key: const ValueKey('recipe-filter-difficulty'),
            initialValue: _difficulty,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Сложность'),
            hint: const Text('Любая'),
            items: [
              const DropdownMenuItem(child: Text('Любая')),
              for (final difficulty in RecipeDifficulty.values)
                DropdownMenuItem(
                  value: difficulty,
                  child: Text(difficulty.label),
                ),
            ],
            onChanged: (difficulty) => _difficulty = difficulty,
          ),
          DropdownButtonFormField<int>(
            key: const ValueKey('recipe-filter-time'),
            initialValue: _maxMinutes,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Время приготовления'),
            hint: const Text('Любое время'),
            items: [
              const DropdownMenuItem(child: Text('Любое время')),
              for (final time in _timeOptions)
                DropdownMenuItem(value: time, child: Text('До $time мин')),
            ],
            onChanged: (time) => _maxMinutes = time,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, const RecipeFilters()),
          child: const Text('Сбросить'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            RecipeFilters(
              category: _category,
              difficulty: _difficulty,
              maxMinutes: _maxMinutes,
            ),
          ),
          child: const Text('Применить'),
        ),
      ],
    );
  }
}

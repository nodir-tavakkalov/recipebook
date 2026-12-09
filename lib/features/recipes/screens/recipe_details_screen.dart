import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../favorites/widgets/favorite_button.dart';
import '../../shopping/providers/shopping_provider.dart';
import '../models/recipe.dart';
import '../providers/recipe_editor.dart';
import '../widgets/recipe_image.dart';
import 'add_recipe_screen.dart';

class RecipeDetailsScreen extends StatefulWidget {
  const RecipeDetailsScreen({required this.recipe, super.key});

  final Recipe recipe;

  @override
  State<RecipeDetailsScreen> createState() => _RecipeDetailsScreenState();
}

class _RecipeDetailsScreenState extends State<RecipeDetailsScreen> {
  late Recipe _recipe = widget.recipe;
  bool _deleting = false;

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<Recipe>(
      MaterialPageRoute(builder: (_) => AddRecipeScreen(recipe: _recipe)),
    );
    if (mounted && saved != null) {
      setState(() => _recipe = saved);
    }
  }

  Future<void> _confirmDelete(RecipeEditor editor) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить рецепт?'),
        content: Text('«${_recipe.title}» будет удалён.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _deleting) return;

    setState(() => _deleting = true);
    try {
      await editor.delete(_recipe);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось удалить рецепт')),
      );
    }
  }

  Future<void> _addToShopping() async {
    final shopping = context.read<ShoppingProvider?>();
    if (shopping == null || shopping.busy) return;

    var message = 'Ингредиенты добавлены в список покупок';
    try {
      await shopping.addIngredients(_recipe.ingredients);
    } catch (_) {
      message = 'Не удалось добавить ингредиенты';
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    final editor = context.read<RecipeEditor?>();
    final shoppingBusy = context.select<ShoppingProvider?, bool?>(
      (shopping) => shopping?.busy,
    );
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          FavoriteButton(recipe: recipe),
          if (recipe.isCustom && editor != null) ...[
            IconButton(
              tooltip: 'Редактировать рецепт',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _deleting ? null : _edit,
            ),
            IconButton(
              tooltip: 'Удалить рецепт',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _deleting ? null : () => _confirmDelete(editor),
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AspectRatio(
                      aspectRatio: 1.6,
                      child: RecipeImage(recipe: recipe),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    recipe.category,
                    style: text.labelLarge?.copyWith(color: colors.primary),
                  ),
                  const SizedBox(height: 4),
                  Semantics(
                    header: true,
                    child: Text(recipe.title, style: text.headlineMedium),
                  ),
                  const SizedBox(height: 12),
                  Text(recipe.description, style: text.bodyLarge),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _RecipeFact(
                        Icons.schedule_rounded,
                        '${recipe.cookingTime} мин',
                      ),
                      _RecipeFact(Icons.bar_chart_rounded, recipe.difficulty),
                      _RecipeFact(
                        Icons.people_outline_rounded,
                        '${recipe.servings} порц.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Semantics(
                    header: true,
                    child: Text('Ингредиенты', style: text.titleLarge),
                  ),
                  if (shoppingBusy != null && recipe.ingredients.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FilledButton.tonalIcon(
                        onPressed: shoppingBusy ? null : _addToShopping,
                        icon: const Icon(Icons.add_shopping_cart_outlined),
                        label: const Text('Добавить в список покупок'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Card(
                    margin: EdgeInsets.zero,
                    color: colors.surface,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: colors.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          for (final (index, ingredient)
                              in recipe.ingredients.indexed) ...[
                            if (index > 0) const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      ingredient.name,
                                      style: text.bodyLarge,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      ingredient.amount,
                                      textAlign: TextAlign.end,
                                      style: text.bodyMedium?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Semantics(
                    header: true,
                    child: Text('Приготовление', style: text.titleLarge),
                  ),
                  const SizedBox(height: 16),
                  for (final step in recipe.steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            padding: const EdgeInsets.all(6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: colors.primaryContainer,
                            ),
                            child: Text(
                              '${step.stepNumber}',
                              semanticsLabel: 'Шаг ${step.stepNumber}',
                              style: text.labelLarge?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              step.description,
                              style: text.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecipeFact extends StatelessWidget {
  const _RecipeFact(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: colors.primary),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: theme.textTheme.labelLarge)),
          ],
        ),
      ),
    );
  }
}

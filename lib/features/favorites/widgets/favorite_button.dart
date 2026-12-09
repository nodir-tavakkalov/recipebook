import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../recipes/models/recipe.dart';
import '../providers/favorites_provider.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({required this.recipe, this.onImage = false, super.key});

  final Recipe recipe;
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final state = context.select<FavoritesProvider?, (bool, bool)?>((
      favorites,
    ) {
      if (favorites == null || !favorites.canEdit) return null;
      return (favorites.isFavorite(recipe), favorites.isSaving(recipe.id));
    });
    if (state == null) return const SizedBox.shrink();

    final (selected, saving) = state;
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: selected ? 'Убрать из избранного' : 'Добавить в избранное',
      isSelected: selected,
      icon: const Icon(Icons.favorite_border_rounded),
      selectedIcon: const Icon(Icons.favorite_rounded),
      style: IconButton.styleFrom(
        backgroundColor: onImage ? colors.surface : null,
        disabledBackgroundColor: onImage ? colors.surface : null,
        foregroundColor: selected ? colors.primary : colors.onSurface,
      ),
      onPressed: saving ? null : () => _toggle(context),
    );
  }

  Future<void> _toggle(BuildContext context) async {
    try {
      await context.read<FavoritesProvider>().toggle(recipe);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обновить избранное')),
      );
    }
  }
}

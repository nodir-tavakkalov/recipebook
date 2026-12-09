import 'package:flutter/foundation.dart';

import '../data/recipe_photos.dart';
import '../data/recipe_repository.dart';
import '../models/cooking_step.dart';
import '../models/ingredient.dart';
import '../models/recipe.dart';

class RecipeEditor extends ChangeNotifier {
  RecipeEditor(
    this._repository, {
    this._storePhoto = saveRecipePhoto,
    this._removePhoto = deleteRecipePhoto,
  });

  final RecipeRepository _repository;
  final Future<String> Function(Uint8List) _storePhoto;
  final Future<void> Function(String) _removePhoto;
  final _busyRecipes = <int>{};
  bool _disposed = false;

  Future<Recipe> save(
    Recipe draft, {
    Recipe? original,
    Uint8List? photoBytes,
  }) async {
    _ensureActive();
    if (original == null) {
      if (draft.id != 0) throw StateError('Only a new draft can be inserted.');
      return _save(draft, imagePath: draft.imagePath, photoBytes: photoBytes);
    }
    if (draft.id != original.id) throw StateError('The draft ID changed.');

    return _withCurrent(
      original,
      (current) => _save(
        draft,
        current: current,
        imagePath: draft.imagePath == original.imagePath
            ? current.imagePath
            : draft.imagePath,
        photoBytes: photoBytes,
      ),
    );
  }

  Future<void> delete(Recipe recipe) async {
    _ensureActive();
    await _withCurrent(recipe, (current) async {
      if (!await _repository.deleteRecipe(current.id)) {
        throw StateError('The recipe could not be deleted.');
      }
      await _removeSafely(current.imagePath);
      _publish();
    });
  }

  Future<T> _withCurrent<T>(
    Recipe original,
    Future<T> Function(Recipe) action,
  ) async {
    if (!original.isCustom || !_busyRecipes.add(original.id)) {
      throw StateError('The recipe cannot be edited right now.');
    }
    try {
      final current = await _repository.getRecipe(original.id);
      if (current == null || !current.isCustom) {
        throw StateError('The recipe is no longer editable.');
      }
      return await action(current);
    } finally {
      _busyRecipes.remove(original.id);
    }
  }

  Future<Recipe> _save(
    Recipe draft, {
    required String imagePath,
    required Uint8List? photoBytes,
    Recipe? current,
  }) async {
    final replacement = photoBytes == null
        ? null
        : await _storePhoto(photoBytes);
    final recipe = _withSavedFields(
      draft,
      id: current?.id ?? 0,
      imagePath: replacement ?? imagePath,
      isFavorite: current?.isFavorite ?? false,
    );

    final int id;
    try {
      if (current == null) {
        id = await _repository.createRecipe(recipe);
      } else {
        if (!await _repository.updateRecipe(recipe)) {
          throw StateError('The recipe could not be updated.');
        }
        id = current.id;
      }
    } catch (_) {
      if (replacement != null && replacement != current?.imagePath) {
        await _removeSafely(replacement);
      }
      rethrow;
    }

    if (current != null && current.imagePath != recipe.imagePath) {
      await _removeSafely(current.imagePath);
    }
    _publish();

    try {
      final saved = await _repository.getRecipe(id);
      if (saved != null) return saved;
    } catch (_) {
      // The write succeeded. Use its known fields if the follow-up read fails.
    }
    return _withSavedFields(
      recipe,
      id: id,
      imagePath: recipe.imagePath,
      isFavorite: recipe.isFavorite,
    );
  }

  Recipe _withSavedFields(
    Recipe draft, {
    required int id,
    required String imagePath,
    required bool isFavorite,
  }) => Recipe(
    id: id,
    title: draft.title,
    description: draft.description,
    category: draft.category,
    cookingTime: draft.cookingTime,
    difficulty: draft.difficulty,
    servings: draft.servings,
    imagePath: imagePath,
    isFavorite: isFavorite,
    isCustom: true,
    ingredients: [
      for (final ingredient in draft.ingredients)
        Ingredient(
          recipeId: id,
          name: ingredient.name,
          quantity: ingredient.quantity,
          unit: ingredient.unit,
        ),
    ],
    steps: [
      for (final (index, step) in draft.steps.indexed)
        CookingStep(
          recipeId: id,
          stepNumber: index + 1,
          description: step.description,
        ),
    ],
  );

  Future<void> _removeSafely(String path) async {
    if (path.isEmpty) return;
    try {
      await _removePhoto(path);
    } catch (_) {
      debugPrint('Recipe photo cleanup failed.');
    }
  }

  void _ensureActive() {
    if (_disposed) throw StateError('The recipe editor is closed.');
  }

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:recipebook/features/favorites/providers/favorites_provider.dart';
import 'package:recipebook/features/recipes/models/recipe.dart';

const _recipe = Recipe(
  id: 1,
  title: 'Суп',
  description: '',
  category: 'Обед',
  cookingTime: 15,
  difficulty: 'Легко',
  servings: 2,
);

const _savedRecipe = Recipe(
  id: 1,
  title: 'Суп',
  description: '',
  category: 'Обед',
  cookingTime: 15,
  difficulty: 'Легко',
  servings: 2,
  isFavorite: true,
);

void main() {
  test(
    'publishes a favorite after it is saved and ignores repeat taps',
    () async {
      final save = Completer<void>();
      final writes = <(int, bool)>[];
      final favorites = FavoritesProvider(
        saveFavorite: (id, value) {
          writes.add((id, value));
          return save.future;
        },
      );
      addTearDown(favorites.dispose);

      final toggle = favorites.toggle(_recipe);
      expect(favorites.isSaving(_recipe.id), isTrue);
      expect(favorites.isFavorite(_recipe), isFalse);
      await favorites.toggle(_recipe);
      expect(writes, [(1, true)]);

      save.complete();
      await toggle;
      expect(favorites.isFavorite(_recipe), isTrue);
      expect(favorites.isSaving(_recipe.id), isFalse);

      await favorites.toggle(_recipe);
      expect(writes, [(1, true), (1, false)]);
      expect(favorites.isFavorite(_recipe), isFalse);
    },
  );

  test('keeps the stored favorite when a save fails', () async {
    final failure = StateError('Write failed');
    final favorites = FavoritesProvider(
      saveFavorite: (id, value) async => throw failure,
    );
    addTearDown(favorites.dispose);

    expect(favorites.isFavorite(_savedRecipe), isTrue);
    await expectLater(favorites.toggle(_savedRecipe), throwsA(same(failure)));
    expect(favorites.isFavorite(_savedRecipe), isTrue);
    expect(favorites.isSaving(_savedRecipe.id), isFalse);
  });

  test('finishing a save after disposal does not notify listeners', () async {
    final save = Completer<void>();
    final favorites = FavoritesProvider(
      saveFavorite: (id, value) => save.future,
    );
    var notifications = 0;
    favorites.addListener(() => notifications++);

    final toggle = favorites.toggle(_recipe);
    expect(notifications, 1);
    favorites.dispose();
    save.complete();
    await toggle;
    expect(notifications, 1);
  });
}

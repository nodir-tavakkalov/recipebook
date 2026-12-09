import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:recipebook/core/database/recipe_database.dart';
import 'package:recipebook/features/recipes/data/recipe_repository.dart';
import 'package:recipebook/features/recipes/models/cooking_step.dart';
import 'package:recipebook/features/recipes/models/ingredient.dart';
import 'package:recipebook/features/recipes/models/recipe.dart';
import 'package:recipebook/features/recipes/providers/recipe_editor.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('saves, edits and deletes a recipe with its managed photos', () async {
    final (database, repository) = await _openStore();
    final removed = <String>[];
    var storedPhotos = 0;
    final editor = RecipeEditor(
      repository,
      storePhoto: (_) async => 'photo-${++storedPhotos}',
      removePhoto: (photo) async {
        removed.add(photo);
      },
    );
    addTearDown(editor.dispose);
    var notifications = 0;
    editor.addListener(() => notifications++);

    final created = await editor.save(_draft(), photoBytes: Uint8List(1));

    expect(created.id, greaterThan(0));
    expect(created.isCustom, isTrue);
    expect(created.imagePath, 'photo-1');
    expect(created.ingredients.single.recipeId, created.id);
    expect(created.steps.map((step) => step.stepNumber), [1, 2]);
    expect(notifications, 1);

    await repository.setFavorite(created.id, true);
    final edited = await editor.save(
      _draft(id: created.id, title: 'Тёплый салат'),
      original: created,
      photoBytes: Uint8List(1),
    );
    expect(edited.isFavorite, isTrue);
    expect(edited.imagePath, 'photo-2');
    expect(removed, ['photo-1']);
    expect(notifications, 2);

    await database.close();
    final persisted = await repository.getRecipe(created.id);
    expect(persisted?.title, 'Тёплый салат');
    expect(persisted?.imagePath, 'photo-2');
    expect(persisted?.isFavorite, isTrue);

    await editor.delete(edited);
    await database.close();
    expect(await repository.getRecipe(created.id), isNull);
    expect(removed, ['photo-1', 'photo-2']);
    expect(notifications, 3);
  });

  test('rolls back a failed edit and discards only the new photo', () async {
    final (_, repository) = await _openStore();
    final removed = <String>[];
    var storedPhotos = 0;
    final editor = RecipeEditor(
      repository,
      storePhoto: (_) async => 'photo-${++storedPhotos}',
      removePhoto: (photo) async {
        removed.add(photo);
      },
    );
    addTearDown(editor.dispose);
    final original = await editor.save(_draft(), photoBytes: Uint8List(1));
    var notifications = 0;
    editor.addListener(() => notifications++);

    await expectLater(
      editor.save(
        _draft(id: original.id, cookingTime: 0),
        original: original,
        photoBytes: Uint8List(1),
      ),
      throwsA(isA<DatabaseException>()),
    );

    expect((await repository.getRecipe(original.id))?.imagePath, 'photo-1');
    expect(removed, ['photo-2']);
    expect(notifications, 0);
  });

  test('editing a stale draft keeps the current photo', () async {
    final (_, repository) = await _openStore();
    var storedPhotos = 0;
    final removed = <String>[];
    final editor = RecipeEditor(
      repository,
      storePhoto: (_) async => 'photo-${++storedPhotos}',
      removePhoto: (photo) async {
        removed.add(photo);
      },
    );
    addTearDown(editor.dispose);
    final original = await editor.save(_draft(), photoBytes: Uint8List(1));
    await editor.save(
      _draft(id: original.id),
      original: original,
      photoBytes: Uint8List(1),
    );

    final edited = await editor.save(
      _draft(id: original.id, imagePath: original.imagePath),
      original: original,
    );

    expect(edited.imagePath, 'photo-2');
    expect(removed, ['photo-1']);
  });
}

Recipe _draft({
  int id = 0,
  String title = 'Домашний салат',
  int cookingTime = 10,
  String imagePath = '',
}) => Recipe(
  id: id,
  title: title,
  description: 'Салат с огурцом.',
  category: 'Салаты',
  cookingTime: cookingTime,
  difficulty: 'легко',
  servings: 2,
  imagePath: imagePath,
  ingredients: const [Ingredient(name: 'Огурец', quantity: 1.5, unit: 'шт.')],
  steps: const [
    CookingStep(stepNumber: 6, description: 'Нарезать огурец.'),
    CookingStep(stepNumber: 9, description: 'Перемешать.'),
  ],
);

Future<(RecipeDatabase, RecipeRepository)> _openStore() async {
  final directory = await Directory.systemTemp.createTemp(
    'recipebook_editor_test_',
  );
  final databasePath = path.join(directory.path, 'recipes.db');
  final database = RecipeDatabase(
    factory: databaseFactoryFfi,
    path: databasePath,
    loadSeedRecipes: () async => [],
  );
  addTearDown(() async {
    await database.close();
    await databaseFactoryFfi.deleteDatabase(databasePath);
    await directory.delete();
  });
  return (database, RecipeRepository(database));
}

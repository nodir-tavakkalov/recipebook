import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipebook/app/app.dart';
import 'package:recipebook/features/recipes/data/recipe_repository.dart';
import 'package:recipebook/features/recipes/models/cooking_step.dart';
import 'package:recipebook/features/recipes/models/ingredient.dart';
import 'package:recipebook/features/recipes/models/recipe.dart';
import 'package:recipebook/features/recipes/widgets/recipe_card.dart';
import 'package:recipebook/features/shopping/data/shopping_repository.dart';
import 'package:recipebook/features/shopping/models/shopping_item.dart';

const recipes = <Recipe>[
  Recipe(
    id: 1,
    title: 'Паста карбонара',
    description: 'Спагетти с соусом из яиц и сыра.',
    category: 'Ужины',
    cookingTime: 25,
    difficulty: 'средне',
    servings: 2,
    ingredients: [Ingredient(name: 'Спагетти', quantity: 200, unit: 'г')],
    steps: [CookingStep(stepNumber: 1, description: 'Отвари спагетти.')],
  ),
  Recipe(
    id: 2,
    title: 'Сырники с ягодами',
    description: 'Сырники из творога и свежих ягод.',
    category: 'Завтраки',
    cookingTime: 25,
    difficulty: 'легко',
    servings: 2,
  ),
  Recipe(
    id: 3,
    title: 'Греческий салат',
    description: 'Овощи с фетой и маслинами.',
    category: 'Салаты',
    cookingTime: 15,
    difficulty: 'легко',
    servings: 2,
  ),
];

void main() {
  testWidgets('shopping accepts typed items and grays out completed rows', (
    tester,
  ) async {
    await openRecipeBook(tester, shoppingRepository: _ShoppingTestRepository());
    await tapDestination(tester, 'Покупки');

    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    await tester.enterText(field, '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsNothing);

    await tester.enterText(field, '  Молоко 2 л  ');
    await tester.tap(find.byTooltip('Добавить покупку'));
    await tester.pumpAndSettle();

    final name = find.text('Молоко 2 л');
    final row = find.ancestor(of: name, matching: find.byType(Card));
    final checkbox = find.descendant(of: row, matching: find.byType(Checkbox));
    expect(name, findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(tester.widget<TextField>(field).controller?.text, isEmpty);
    expect(tester.widget<Checkbox>(checkbox).value, isFalse);
    final pendingColor = tester.widget<Card>(row).color;

    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
    expect(tester.widget<Card>(row).color, isNot(pendingColor));
    expect(
      tester.widget<Text>(name).style?.decoration,
      TextDecoration.lineThrough,
    );

    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox).value, isFalse);
    expect(tester.widget<Card>(row).color, pendingColor);

    await tester.enterText(field, 'Хлеб');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Хлеб'), findsOneWidget);
    expect(find.byType(Checkbox), findsNWidgets(2));
  });

  testWidgets('purchased rows can be cleared after confirmation', (
    tester,
  ) async {
    await openRecipeBook(tester, shoppingRepository: _ShoppingTestRepository());
    await tapDestination(tester, 'Покупки');
    final field = find.byType(TextField);
    for (final name in ['Хлеб', 'Сыр']) {
      await tester.enterText(field, name);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }
    expect(find.text('Очистить купленное'), findsNothing);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Очистить купленное'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Очистить'));
    await tester.pumpAndSettle();

    expect(find.text('Хлеб'), findsNothing);
    expect(find.text('Сыр'), findsOneWidget);
    expect(find.text('Очистить купленное'), findsNothing);
  });

  testWidgets('settings switch to the dark theme and save a star rating', (
    tester,
  ) async {
    await openRecipeBook(tester);
    await tester.tap(find.byTooltip('Настройки'));
    await tester.pumpAndSettle();

    expect(find.text('Оцените приложение'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Тёмная тема'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byKey(const ValueKey('rating-star-4')));
    await tester.pumpAndSettle();
    expect(find.text('Хорошо'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
  });

  testWidgets('recipe ingredients can be added, checked and removed', (
    tester,
  ) async {
    await openRecipeBook(tester, shoppingRepository: _ShoppingTestRepository());

    await tapDestination(tester, 'Покупки');
    expect(find.text('Список покупок пуст'), findsOneWidget);
    await tester.tap(find.text('К рецептам'));
    await tester.pumpAndSettle();

    final featured = find.text('Паста карбонара').first;
    await tester.ensureVisible(featured);
    await tester.tap(featured);
    await tester.pumpAndSettle();
    final add = find.text('Добавить в список покупок');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Ингредиенты добавлены в список покупок'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapDestination(tester, 'Покупки');
    expect(find.text('Спагетти'), findsOneWidget);
    expect(find.text('200 г'), findsOneWidget);

    final checkbox = find.byType(Checkbox);
    expect(tester.widget<Checkbox>(checkbox).value, isFalse);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
    await tester.tap(find.byTooltip('Удалить позицию'));
    await tester.pumpAndSettle();
    expect(find.text('Список покупок пуст'), findsOneWidget);
  });

  testWidgets(
    'custom recipe form validates, saves, edits and confirms deletion',
    (tester) async {
      final repository = _FormTestRepository();
      await openRecipeBook(tester, repository: repository);

      await tapDestination(tester, 'Добавить');
      await tester.tap(find.text('Сохранить рецепт'));
      await tester.pumpAndSettle();
      expect(find.text('Новый рецепт'), findsOneWidget);
      expect(await repository.getRecipes(), hasLength(recipes.length));

      await enterFormText(
        tester,
        find.byKey(const ValueKey('recipe-title')),
        'Мой омлет',
      );
      await enterFormText(
        tester,
        find.byKey(const ValueKey('recipe-description')),
        'Омлет к завтраку.',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('recipe-category')));
      await selectFilter(tester, 'recipe-category', 'Завтраки');
      await enterFormText(
        tester,
        find.byKey(const ValueKey('recipe-time')),
        '15',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('recipe-difficulty')),
      );
      await selectFilter(tester, 'recipe-difficulty', 'Легко');
      await enterFormText(
        tester,
        find.byKey(const ValueKey('recipe-servings')),
        '2',
      );

      await enterFormText(
        tester,
        find.widgetWithText(TextFormField, 'Ингредиент').first,
        'Молоко',
      );
      await enterFormText(
        tester,
        find.widgetWithText(TextFormField, 'Количество').first,
        '0,5',
      );
      await enterFormText(
        tester,
        find.widgetWithText(TextFormField, 'Ед. измерения').first,
        'л',
      );
      final addStep = find.text('Добавить шаг');
      await tester.ensureVisible(addStep);
      await tester.tap(addStep);
      await tester.pumpAndSettle();
      await enterFormText(
        tester,
        find.widgetWithText(TextFormField, 'Шаг 1'),
        'Взбить яйца.',
      );
      await enterFormText(
        tester,
        find.widgetWithText(TextFormField, 'Шаг 2'),
        'Приготовить на сковороде.',
      );
      await tester.tap(find.text('Сохранить рецепт'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('recipe-search')),
        'Мой омлет',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(RecipeCard),
          matching: find.text('Мой омлет'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0,5 л'), findsOneWidget);
      expect(find.text('Приготовить на сковороде.'), findsOneWidget);

      await tester.tap(find.byTooltip('Редактировать рецепт'));
      await tester.pumpAndSettle();
      expect(find.text('Редактировать рецепт'), findsOneWidget);
      expect(find.text('Мой омлет'), findsOneWidget);
      await enterFormText(
        tester,
        find.byKey(const ValueKey('recipe-title')),
        'Мой омлет с сыром',
      );
      await tester.tap(find.text('Сохранить рецепт'));
      await tester.pumpAndSettle();
      expect(find.text('Мой омлет с сыром'), findsOneWidget);

      await tester.tap(find.byTooltip('Удалить рецепт'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(find.text('Мой омлет с сыром'), findsOneWidget);
      await tester.tap(find.byTooltip('Удалить рецепт'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();
      expect(find.text('Рецепты не найдены'), findsOneWidget);
      expect(await repository.getRecipes(), hasLength(recipes.length));
    },
  );

  testWidgets('home shows the featured recipe in the Material 3 theme', (
    tester,
  ) async {
    await openRecipeBook(tester);

    final title = find.text('RecipeBook');
    expect(title, findsOneWidget);

    final theme = Theme.of(tester.element(title));
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, const Color(0xFF1B4332));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF7F8FA));
    expect(theme.colorScheme.surface, const Color(0xFFFFFFFF));

    final featured = find.text('Паста карбонара').first;
    await tester.ensureVisible(featured);
    await tester.tap(featured);
    await tester.pumpAndSettle();
    expect(find.text('Ингредиенты'), findsOneWidget);
    expect(find.text('200 г'), findsOneWidget);
    expect(find.text('Приготовление'), findsOneWidget);
    expect(find.text('Отвари спагетти.'), findsOneWidget);
  });

  testWidgets('category opens its recipes and Add returns to the same tab', (
    tester,
  ) async {
    await openRecipeBook(tester);
    await tapDestination(tester, 'Категории');
    await tester.tap(find.text('Завтраки'));
    await tester.pumpAndSettle();
    expect(find.text('Сырники с ягодами'), findsOneWidget);
    expect(find.text('Греческий салат'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Обеды'));
    await tester.pumpAndSettle();
    expect(find.text('В этой категории пока нет рецептов'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tapDestination(tester, 'Добавить');
    expect(find.text('Новый рецепт'), findsOneWidget);
    final title = find.widgetWithText(TextFormField, 'Название рецепта');
    await tester.enterText(title, 'Домашний суп');
    expect(find.text('Домашний суп'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Завтраки'), findsOneWidget);
  });

  testWidgets('favorites and shopping show their empty states', (tester) async {
    await openRecipeBook(tester, size: const Size(320, 640));
    await tapDestination(tester, 'Избранное');
    expect(find.text('Нет избранных рецептов'), findsOneWidget);
    await tapDestination(tester, 'Покупки');
    expect(find.text('Список покупок пуст'), findsOneWidget);
    await tapDestination(tester, 'Главная');
    expect(find.text('RecipeBook'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorite changes sync between the card, list and recipe', (
    tester,
  ) async {
    final saved = <(int, bool)>[];
    await openRecipeBook(
      tester,
      saveFavorite: (id, value) async {
        saved.add((id, value));
      },
    );

    final add = find.byTooltip('Добавить в избранное').first;
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Ингредиенты'), findsNothing);
    expect(saved, [(1, true)]);

    await tapDestination(tester, 'Избранное');
    expect(find.text('Паста карбонара'), findsOneWidget);
    expect(find.text('Сырники с ягодами'), findsNothing);
    await tester.tap(find.text('Паста карбонара'));
    await tester.pumpAndSettle();
    expect(find.text('Ингредиенты'), findsOneWidget);

    await tester.tap(find.byTooltip('Убрать из избранного'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Добавить в избранное'), findsOneWidget);
    expect(saved, [(1, true), (1, false)]);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Нет избранных рецептов'), findsOneWidget);
  });

  testWidgets('a failed catalog load can be retried', (tester) async {
    final initialLoad = Completer<List<Recipe>>();
    var attempts = 0;

    await tester.pumpWidget(
      RecipeBookApp(
        loadRecipes: () async {
          attempts++;
          if (attempts == 1) return initialLoad.future;
          return recipes;
        },
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    initialLoad.completeError(StateError('Database unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Не удалось загрузить рецепты'), findsOneWidget);

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Не удалось загрузить рецепты'), findsNothing);
    expect(find.text('RecipeBook'), findsOneWidget);
  });

  testWidgets('title search updates as you type and can be cleared', (
    tester,
  ) async {
    await openRecipeBook(tester);
    final search = find.byKey(const ValueKey('recipe-search'));

    await tester.enterText(search, '  ГРЕЧЕСКИЙ  ');
    await tester.pumpAndSettle();
    expect(find.text('Греческий салат'), findsOneWidget);
    expect(find.text('Паста карбонара'), findsNothing);
    expect(find.text('Популярные рецепты'), findsNothing);

    await tapDestination(tester, 'Категории');
    await tapDestination(tester, 'Главная');
    expect(find.text('  ГРЕЧЕСКИЙ  '), findsOneWidget);
    expect(find.text('Греческий салат'), findsOneWidget);

    await tester.enterText(search, 'маслинами');
    await tester.pumpAndSettle();
    expect(find.text('Рецепты не найдены'), findsOneWidget);
    expect(find.text('Греческий салат'), findsNothing);

    await tester.enterText(search, 'спагетти');
    await tester.pumpAndSettle();
    expect(find.text('Паста карбонара'), findsOneWidget);
    expect(find.text('Греческий салат'), findsNothing);

    await tester.tap(find.byTooltip('Очистить поиск'));
    await tester.pumpAndSettle();
    expect(find.text('Популярные рецепты'), findsOneWidget);
    expect(find.text('Паста карбонара'), findsWidgets);
  });

  testWidgets('category, difficulty and maximum time filters combine', (
    tester,
  ) async {
    await openRecipeBook(
      tester,
      catalog: const [
        ...recipes,
        Recipe(
          title: 'Салат с киноа',
          description: 'Киноа и овощи.',
          category: 'Салаты',
          cookingTime: 35,
          difficulty: 'легко',
          servings: 2,
        ),
        Recipe(
          title: 'Салат с авокадо',
          description: 'Авокадо и зелень.',
          category: 'Салаты',
          cookingTime: 10,
          difficulty: 'средне',
          servings: 2,
        ),
      ],
    );

    await tester.tap(find.byTooltip('Фильтры'));
    await tester.pumpAndSettle();
    await selectFilter(tester, 'recipe-filter-category', 'Салаты');
    await selectFilter(tester, 'recipe-filter-difficulty', 'Легко');
    await selectFilter(tester, 'recipe-filter-time', 'До 30 мин');
    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();

    expect(find.text('Греческий салат'), findsOneWidget);
    expect(find.text('Салат с киноа'), findsNothing);
    expect(find.text('Салат с авокадо'), findsNothing);
    expect(find.text('Сырники с ягодами'), findsNothing);
    expect(find.text('Популярные рецепты'), findsNothing);

    await tester.tap(find.text('Сбросить фильтры'));
    await tester.pumpAndSettle();
    expect(find.text('Популярные рецепты'), findsOneWidget);
    expect(find.text('Паста карбонара'), findsWidgets);
  });
}

Future<void> openRecipeBook(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  List<Recipe> catalog = recipes,
  Future<void> Function(int, bool)? saveFavorite,
  RecipeRepository? repository,
  ShoppingRepository? shoppingRepository,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    RecipeBookApp(
      loadRecipes: repository?.getRecipes ?? () async => catalog,
      saveFavorite: saveFavorite,
      recipeRepository: repository,
      shoppingRepository: shoppingRepository,
    ),
  );
  await tester.pumpAndSettle();
}

class _ShoppingTestRepository extends Fake implements ShoppingRepository {
  var _items = <ShoppingItem>[];

  @override
  Future<List<ShoppingItem>> getItems() async => _items;

  @override
  Future<List<ShoppingItem>> addItem(String name) =>
      addIngredients([Ingredient(name: name, quantity: 0, unit: '')]);

  @override
  Future<List<ShoppingItem>> addIngredients(
    List<Ingredient> ingredients,
  ) async {
    _items = [
      ..._items,
      for (final (index, ingredient) in ingredients.indexed)
        ShoppingItem(
          id: _items.length + index + 1,
          name: ingredient.name,
          quantity: ingredient.quantity,
          unit: ingredient.unit,
        ),
    ];
    return _items;
  }

  @override
  Future<List<ShoppingItem>> setPurchased(int id, bool isPurchased) async {
    _items = [
      for (final item in _items)
        if (item.id == id)
          ShoppingItem(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            unit: item.unit,
            isPurchased: isPurchased,
          )
        else
          item,
    ];
    return _items;
  }

  @override
  Future<List<ShoppingItem>> clearPurchased() async {
    _items = _items.where((item) => !item.isPurchased).toList();
    return _items;
  }

  @override
  Future<List<ShoppingItem>> deleteItem(int id) async {
    _items = _items.where((item) => item.id != id).toList();
    return _items;
  }
}

Future<void> enterFormText(
  WidgetTester tester,
  Finder field,
  String value,
) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<void> selectFilter(
  WidgetTester tester,
  String key,
  String option,
) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> tapDestination(WidgetTester tester, String label) async {
  await tester.tap(
    find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == label,
    ),
  );
  await tester.pumpAndSettle();
}

class _FormTestRepository extends Fake implements RecipeRepository {
  final _records = {for (final recipe in recipes) recipe.id: recipe};
  int _nextId = recipes.length + 1;

  @override
  Future<List<Recipe>> getRecipes() async => _records.values.toList();

  @override
  Future<Recipe?> getRecipe(int id) async => _records[id];

  @override
  Future<int> createRecipe(Recipe recipe) async {
    final id = _nextId++;
    _records[id] = Recipe(
      id: id,
      title: recipe.title,
      description: recipe.description,
      category: recipe.category,
      cookingTime: recipe.cookingTime,
      difficulty: recipe.difficulty,
      servings: recipe.servings,
      imagePath: recipe.imagePath,
      isCustom: true,
      ingredients: recipe.ingredients,
      steps: recipe.steps,
    );
    return id;
  }

  @override
  Future<bool> updateRecipe(Recipe recipe) async {
    if (_records[recipe.id]?.isCustom != true) return false;
    _records[recipe.id] = recipe;
    return true;
  }

  @override
  Future<bool> deleteRecipe(int id) async => _records.remove(id) != null;
}

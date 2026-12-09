import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../categories/models/recipe_category.dart';
import '../data/recipe_photos.dart';
import '../models/cooking_step.dart';
import '../models/ingredient.dart';
import '../models/recipe.dart';
import '../providers/recipe_editor.dart';
import '../widgets/recipe_filter_dialog.dart';
import '../widgets/recipe_image.dart';

class AddRecipeScreen extends StatefulWidget {
  const AddRecipeScreen({this.recipe, super.key});

  final Recipe? recipe;

  @override
  State<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends State<AddRecipeScreen> {
  final _form = GlobalKey<FormState>();
  late String _title, _description, _minutes, _servings, _imagePath;
  late RecipeCategory? _category;
  late RecipeDifficulty? _difficulty;
  late List<_IngredientDraft> _ingredients;
  late List<_StepDraft> _steps;
  Uint8List? _photoBytes;
  bool _pickingPhoto = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final recipe = widget.recipe;
    _title = recipe?.title ?? '';
    _description = recipe?.description ?? '';
    _minutes = recipe?.cookingTime.toString() ?? '';
    _servings = recipe?.servings.toString() ?? '';
    _imagePath = recipe?.imagePath ?? '';
    _category = RecipeCategory.values
        .where((category) => category.label == recipe?.category)
        .firstOrNull;
    _difficulty = RecipeDifficulty.values
        .where(
          (difficulty) =>
              difficulty.label.toLowerCase() ==
              recipe?.difficulty.toLowerCase(),
        )
        .firstOrNull;
    _ingredients = [
      for (final ingredient in recipe?.ingredients ?? const <Ingredient>[])
        _IngredientDraft(
          name: ingredient.name,
          quantity: ingredient.quantity.toString().replaceAll('.', ','),
          unit: ingredient.unit,
        ),
    ];
    if (_ingredients.isEmpty) _ingredients.add(_IngredientDraft());
    _steps = [
      for (final step in recipe?.steps ?? const <CookingStep>[])
        _StepDraft(step.description),
    ];
    if (_steps.isEmpty) _steps.add(_StepDraft());
  }

  Future<void> _pickPhoto() async {
    if (_pickingPhoto || _saving) return;
    setState(() => _pickingPhoto = true);
    try {
      final photo = await pickRecipePhoto();
      if (mounted && photo != null) setState(() => _photoBytes = photo);
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Не удалось выбрать фотографию');
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _save(RecipeEditor editor) async {
    if (_saving || _pickingPhoto) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final invalidFields = _form.currentState!.validateGranularly();
    if (invalidFields.isNotEmpty) {
      final invalid = invalidFields.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && invalid.mounted) {
          Scrollable.ensureVisible(invalid.context, alignment: 0.1);
        }
      });
      return;
    }

    final original = widget.recipe;
    final draft = Recipe(
      id: original?.id ?? 0,
      title: _title.trim(),
      description: _description.trim(),
      category: _category!.label,
      cookingTime: int.parse(_minutes.trim(), radix: 10),
      difficulty: _difficulty!.label.toLowerCase(),
      servings: int.parse(_servings.trim(), radix: 10),
      imagePath: _imagePath,
      isFavorite: original?.isFavorite ?? false,
      isCustom: true,
      ingredients: [
        for (final ingredient in _ingredients)
          Ingredient(
            name: ingredient.name.trim(),
            quantity: _quantity(ingredient.quantity)!,
            unit: ingredient.unit.trim(),
          ),
      ],
      steps: [
        for (final (index, step) in _steps.indexed)
          CookingStep(
            stepNumber: index + 1,
            description: step.description.trim(),
          ),
      ],
    );

    setState(() => _saving = true);
    try {
      final saved = await editor.save(
        draft,
        original: original,
        photoBytes: _photoBytes,
      );
      if (mounted) Navigator.of(context).pop(saved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Не удалось сохранить рецепт');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.read<RecipeEditor?>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const maxContentWidth = 680.0;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.recipe == null ? 'Новый рецепт' : 'Редактировать рецепт',
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxContentWidth),
              child: InputDecorationTheme(
                data: InputDecorationThemeData(
                  filled: true,
                  fillColor: colors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: AbsorbPointer(
                  absorbing: _saving,
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        TextFormField(
                          key: const ValueKey('recipe-title'),
                          initialValue: _title,
                          decoration: const InputDecoration(
                            labelText: 'Название рецепта',
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          validator: _required,
                          onChanged: (value) => _title = value,
                        ),
                        TextFormField(
                          key: const ValueKey('recipe-description'),
                          initialValue: _description,
                          decoration: const InputDecoration(
                            labelText: 'Описание',
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          keyboardType: TextInputType.multiline,
                          minLines: 2,
                          maxLines: 4,
                          validator: _required,
                          onChanged: (value) => _description = value,
                        ),
                        DropdownButtonFormField<RecipeCategory>(
                          key: const ValueKey('recipe-category'),
                          initialValue: _category,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Категория',
                          ),
                          items: [
                            for (final category in RecipeCategory.values)
                              DropdownMenuItem(
                                value: category,
                                child: Text(category.label),
                              ),
                          ],
                          validator: (value) =>
                              value == null ? 'Выберите категорию' : null,
                          onChanged: (value) => _category = value,
                        ),
                        TextFormField(
                          key: const ValueKey('recipe-time'),
                          initialValue: _minutes,
                          decoration: const InputDecoration(
                            labelText: 'Время приготовления, мин',
                          ),
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          validator: _positiveInteger,
                          onChanged: (value) => _minutes = value,
                        ),
                        DropdownButtonFormField<RecipeDifficulty>(
                          key: const ValueKey('recipe-difficulty'),
                          initialValue: _difficulty,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Сложность',
                          ),
                          items: [
                            for (final difficulty in RecipeDifficulty.values)
                              DropdownMenuItem(
                                value: difficulty,
                                child: Text(difficulty.label),
                              ),
                          ],
                          validator: (value) =>
                              value == null ? 'Выберите сложность' : null,
                          onChanged: (value) => _difficulty = value,
                        ),
                        TextFormField(
                          key: const ValueKey('recipe-servings'),
                          initialValue: _servings,
                          decoration: const InputDecoration(
                            labelText: 'Количество порций',
                          ),
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          validator: _positiveInteger,
                          onChanged: (value) => _servings = value,
                        ),
                        Text('Ингредиенты', style: theme.textTheme.titleLarge),
                        for (final (index, ingredient) in _ingredients.indexed)
                          _IngredientFields(
                            key: ObjectKey(ingredient),
                            ingredient: ingredient,
                            number: index + 1,
                            onRemove: _ingredients.length > 1
                                ? () => setState(
                                    () => _ingredients.removeAt(index),
                                  )
                                : null,
                          ),
                        OutlinedButton.icon(
                          onPressed: () => setState(
                            () => _ingredients.add(_IngredientDraft()),
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('Добавить ингредиент'),
                        ),
                        Text(
                          'Шаги приготовления',
                          style: theme.textTheme.titleLarge,
                        ),
                        for (final (index, step) in _steps.indexed)
                          Row(
                            key: ObjectKey(step),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  initialValue: step.description,
                                  decoration: InputDecoration(
                                    labelText: 'Шаг ${index + 1}',
                                  ),
                                  keyboardType: TextInputType.multiline,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  minLines: 2,
                                  maxLines: 4,
                                  validator: _required,
                                  onChanged: (value) =>
                                      step.description = value,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Удалить шаг ${index + 1}',
                                onPressed: _steps.length > 1
                                    ? () =>
                                          setState(() => _steps.removeAt(index))
                                    : null,
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ],
                          ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _steps.add(_StepDraft())),
                          icon: const Icon(Icons.add),
                          label: const Text('Добавить шаг'),
                        ),
                        Text(
                          'Фотография блюда',
                          style: theme.textTheme.titleLarge,
                        ),
                        ..._photoFields(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: editor == null || _saving || _pickingPhoto
                    ? null
                    : () => _save(editor),
                child: Text(_saving ? 'Сохранение…' : 'Сохранить рецепт'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _photoFields() {
    final bytes = _photoBytes;
    final hasPhoto = bytes != null || _imagePath.isNotEmpty;
    return [
      if (hasPhoto)
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 180,
            child: bytes != null
                ? Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Center(
                      child: Text('Не удалось показать фотографию'),
                    ),
                  )
                : RecipeImage(recipe: widget.recipe!),
          ),
        ),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          OutlinedButton.icon(
            onPressed: _pickingPhoto ? null : _pickPhoto,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(hasPhoto ? 'Заменить фото' : 'Выбрать фото'),
          ),
          if (hasPhoto)
            TextButton(
              onPressed: _pickingPhoto
                  ? null
                  : () => setState(() {
                      _photoBytes = null;
                      _imagePath = '';
                    }),
              child: const Text('Убрать фото'),
            ),
        ],
      ),
    ];
  }
}

class _IngredientFields extends StatelessWidget {
  const _IngredientFields({
    required this.ingredient,
    required this.number,
    required this.onRemove,
    super.key,
  });

  final _IngredientDraft ingredient;
  final int number;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: TextFormField(
                initialValue: ingredient.name,
                decoration: const InputDecoration(labelText: 'Ингредиент'),
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: _required,
                onChanged: (value) => ingredient.name = value,
              ),
            ),
            IconButton(
              onPressed: onRemove,
              tooltip: 'Удалить ингредиент $number',
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final fields = [
              TextFormField(
                initialValue: ingredient.quantity,
                decoration: const InputDecoration(labelText: 'Количество'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                validator: (value) => _quantity(value) == null
                    ? 'Введите число больше нуля'
                    : null,
                onChanged: (value) => ingredient.quantity = value,
              ),
              TextFormField(
                initialValue: ingredient.unit,
                decoration: const InputDecoration(labelText: 'Ед. измерения'),
                textInputAction: TextInputAction.next,
                validator: _required,
                onChanged: (value) => ingredient.unit = value,
              ),
            ];
            final minRowWidth = MediaQuery.textScalerOf(context).scale(260);
            return constraints.maxWidth < minRowWidth
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: fields,
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      for (final field in fields) Expanded(child: field),
                    ],
                  );
          },
        ),
      ],
    );
  }
}

class _IngredientDraft {
  _IngredientDraft({this.name = '', this.quantity = '', this.unit = ''});

  String name;
  String quantity;
  String unit;
}

class _StepDraft {
  _StepDraft([this.description = '']);

  String description;
}

String? _required(String? value) =>
    (value ?? '').trim().isEmpty ? 'Обязательное поле' : null;

String? _positiveInteger(String? value) {
  final number = int.tryParse((value ?? '').trim(), radix: 10);
  return number == null || number <= 0
      ? 'Введите целое число больше нуля'
      : null;
}

double? _quantity(String? value) {
  final number = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
  return number != null && number.isFinite && number > 0 ? number : null;
}

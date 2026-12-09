import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/surface_card.dart';
import '../models/shopping_item.dart';
import '../providers/shopping_provider.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({this.onBrowseRecipes, super.key});

  final VoidCallback? onBrowseRecipes;

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final _itemController = TextEditingController();

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shopping = context.watch<ShoppingProvider?>();
    if (shopping != null && shopping.loadFailed) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              const Text(
                'Не удалось загрузить список покупок',
                textAlign: TextAlign.center,
              ),
              FilledButton(
                onPressed: shopping.load,
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Покупки',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (shopping != null && shopping.hasPurchased)
                      TextButton.icon(
                        onPressed: shopping.busy
                            ? null
                            : () => _clearPurchased(shopping),
                        icon: const Icon(Icons.done_all_rounded),
                        label: const Text('Очистить купленное'),
                      ),
                  ],
                ),
              ),
            ),
            if (shopping != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: TextField(
                    controller: _itemController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addItem(shopping),
                    decoration: InputDecoration(
                      labelText: 'Что нужно купить?',
                      suffixIcon: IconButton(
                        tooltip: 'Добавить покупку',
                        icon: const Icon(Icons.add_rounded),
                        onPressed: shopping.busy
                            ? null
                            : () => _addItem(shopping),
                      ),
                    ),
                  ),
                ),
              ),
            if (shopping != null && shopping.busy && shopping.items.isEmpty)
              const SliverToBoxAdapter(
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Загрузка списка покупок',
                  ),
                ),
              )
            else if (shopping == null || shopping.items.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    spacing: 12,
                    children: [
                      const Text('Список покупок пуст'),
                      if (widget.onBrowseRecipes != null)
                        FilledButton.tonal(
                          onPressed: widget.onBrowseRecipes,
                          child: const Text('К рецептам'),
                        ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                sliver: SliverList.separated(
                  itemCount: shopping.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = shopping.items[index];
                    final amount = _amount(item);
                    return SurfaceCard(
                      key: ValueKey(item.id),
                      color: item.isPurchased
                          ? theme.colorScheme.surfaceContainerHighest
                          : theme.colorScheme.surface,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        textColor: item.isPurchased
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                        leading: Tooltip(
                          message: 'Куплено',
                          excludeFromSemantics: true,
                          child: Checkbox(
                            value: item.isPurchased,
                            semanticLabel: 'Куплено: ${item.name}',
                            onChanged: shopping.busy
                                ? null
                                : (value) => _change(
                                    () => shopping.setPurchased(
                                      item.id,
                                      value == true,
                                    ),
                                  ),
                          ),
                        ),
                        title: Text(
                          item.name,
                          style: item.isPurchased
                              ? const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                )
                              : null,
                        ),
                        subtitle: amount == null ? null : Text(amount),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          tooltip: 'Удалить позицию',
                          onPressed: shopping.busy
                              ? null
                              : () =>
                                    _change(() => shopping.deleteItem(item.id)),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _amount(ShoppingItem item) {
    if (item.quantity == 0) return item.unit.isEmpty ? null : item.unit;
    final number = item.quantity.toString().replaceFirst(RegExp(r'\.0$'), '');
    return '${number.replaceAll('.', ',')} ${item.unit}'.trimRight();
  }

  Future<void> _addItem(ShoppingProvider shopping) async {
    final text = _itemController.text;
    final name = text.trim();
    if (name.isEmpty || shopping.busy) return;

    await _change(() async {
      await shopping.addItem(name);
      if (mounted && _itemController.text == text) _itemController.clear();
    });
  }

  Future<void> _clearPurchased(ShoppingProvider shopping) async {
    final count = shopping.items.where((item) => item.isPurchased).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Очистить купленное?'),
        content: Text('Из списка будут удалены отмеченные позиции: $count.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _change(shopping.clearPurchased);
  }

  Future<void> _change(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обновить список покупок')),
      );
    }
  }
}

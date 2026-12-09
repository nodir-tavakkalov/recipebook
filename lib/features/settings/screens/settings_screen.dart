import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/surface_card.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _ratingLabels = [
    'Оцените приложение',
    'Плохо',
    'Так себе',
    'Нормально',
    'Хорошо',
    'Отлично!',
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                const _SectionLabel('Оформление'),
                SurfaceCard(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Тёмная тема'),
                    value: settings.darkMode,
                    onChanged: (value) =>
                        _save(context, () => settings.setDarkMode(value)),
                  ),
                ),
                const SizedBox(height: 24),
                const _SectionLabel('Оценка приложения'),
                SurfaceCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var star = 1; star <= 5; star++)
                              IconButton(
                                key: ValueKey('rating-star-$star'),
                                tooltip: 'Оценка $star из 5',
                                iconSize: 36,
                                color: star <= settings.rating
                                    ? const Color(0xFFF4B400)
                                    : colors.onSurfaceVariant,
                                icon: Icon(
                                  star <= settings.rating
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                ),
                                onPressed: () => _save(
                                  context,
                                  () => settings.setRating(star),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _ratingLabels[settings.rating],
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const _SectionLabel('О приложении'),
                const SurfaceCard(
                  child: ListTile(
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('RecipeBook'),
                    subtitle: Text('Версия 1.0.0'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(
    BuildContext context,
    Future<void> Function() operation,
  ) async {
    try {
      await operation();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить настройку')),
      );
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

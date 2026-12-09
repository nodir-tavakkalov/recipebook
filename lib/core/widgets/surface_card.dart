import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// White card without a border, lifted from the grey background only by
/// contrast and a very soft shadow.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.color,
    this.radius = 16,
    this.semanticContainer = true,
    super.key,
  });

  final Widget child;
  final Color? color;
  final double radius;
  final bool semanticContainer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppPalette.softShadow,
      ),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: color ?? Theme.of(context).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        semanticContainer: semanticContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        child: child,
      ),
    );
  }
}

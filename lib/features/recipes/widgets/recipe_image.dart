import 'package:flutter/material.dart';

import '../data/recipe_photos.dart';
import '../models/recipe.dart';

class RecipeImage extends StatefulWidget {
  const RecipeImage({required this.recipe, this.width, this.height, super.key});

  final Recipe recipe;
  final double? width;
  final double? height;

  @override
  State<RecipeImage> createState() => _RecipeImageState();
}

class _RecipeImageState extends State<RecipeImage> {
  ImageProvider? _inlineImage;
  Future<ImageProvider?>? _storedImage;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant RecipeImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipe.imagePath != widget.recipe.imagePath) _loadPhoto();
  }

  void _loadPhoto() {
    final path = widget.recipe.imagePath;
    _inlineImage = inlineRecipePhoto(path);
    _storedImage = _inlineImage == null && path.isNotEmpty
        ? storedRecipePhoto(path)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final storedImage = _storedImage;
    if (storedImage == null) return _buildImage(context, _inlineImage);

    return FutureBuilder<ImageProvider?>(
      key: ValueKey(widget.recipe.imagePath),
      future: storedImage,
      builder: (context, snapshot) => _buildImage(context, snapshot.data),
    );
  }

  Widget _buildImage(BuildContext context, ImageProvider? image) {
    if (image == null) return _placeholder(context);

    return Image(
      image: image,
      width: widget.width,
      height: widget.height,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ColoredBox(
        color: colors.primaryContainer,
        child: Center(
          child: Icon(
            Icons.restaurant_rounded,
            color: colors.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}

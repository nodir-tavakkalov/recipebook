class Ingredient {
  const Ingredient({
    this.id = 0,
    this.recipeId = 0,
    required this.name,
    required this.quantity,
    required this.unit,
  });

  final int id;
  final int recipeId;
  final String name;
  final double quantity;
  final String unit;

  String get amount => '${formatQuantity(quantity)} $unit'.trimRight();
}

/// 1.0 -> "1", 1.5 -> "1,5".
String formatQuantity(double quantity) =>
    quantity.toString().replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',');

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

  String get amount {
    final number = quantity.toString().replaceFirst(RegExp(r'\.0$'), '');
    return '${number.replaceAll('.', ',')} $unit'.trimRight();
  }
}

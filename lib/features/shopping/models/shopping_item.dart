class ShoppingItem {
  const ShoppingItem({
    this.id = 0,
    required this.name,
    required this.quantity,
    required this.unit,
    this.isPurchased = false,
  });

  final int id;
  final String name;
  final double quantity;
  final String unit;
  final bool isPurchased;
}

import 'package:flutter/material.dart';

enum RecipeCategory {
  breakfast('Завтраки', Icons.breakfast_dining_rounded),
  lunch('Обеды', Icons.lunch_dining_rounded),
  dinner('Ужины', Icons.dinner_dining_rounded),
  dessert('Десерты', Icons.cake_rounded),
  salad('Салаты', Icons.eco_rounded),
  drink('Напитки', Icons.local_drink_rounded),
  soup('Супы', Icons.ramen_dining_rounded),
  snack('Закуски', Icons.tapas_rounded);

  const RecipeCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

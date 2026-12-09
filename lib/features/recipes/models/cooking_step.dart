class CookingStep {
  const CookingStep({
    this.id = 0,
    this.recipeId = 0,
    required this.stepNumber,
    required this.description,
  });

  final int id;
  final int recipeId;
  final int stepNumber;
  final String description;
}

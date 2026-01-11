// lib/models/recipe.dart

class Recipe {
  final String id;
  final String title;
  final String? imageUrl;
  final int prepTimeMin;
  final int servings;
  final List<String> ingredients;
  final String instructions; // ← оставляем обязательным, но безопасно заполняем

  // Новые поля (опциональные)
  final List<IngredientDetail>? detailedIngredients;
  final List<String>? equipment;
  final List<RecipeStep>? steps;
  final String? category;
  final String? difficulty;
  final String? cuisine;
  final int? totalTimeMin;
  final int? cookTimeMin;
  final int? calories;

  Recipe({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.prepTimeMin,
    required this.servings,
    required this.ingredients,
    required this.instructions,
    this.detailedIngredients,
    this.equipment,
    this.steps,
    this.category,
    this.difficulty,
    this.cuisine,
    this.totalTimeMin,
    this.cookTimeMin,
    this.calories,
  });

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final ingredients = List<String>.from(json['ingredients']);
    final instructions = json['instructions'] as String? ?? ''; // ✅ Безопасное приведение

    final detailedIngredients = json['detailed_ingredients'] != null
        ? (json['detailed_ingredients'] as List)
            .map((i) => IngredientDetail.fromJson(i as Map<String, dynamic>))
            .toList()
        : null;

    final equipment = json['equipment'] != null
        ? List<String>.from(json['equipment'])
        : null;

    final steps = json['steps'] != null
        ? (json['steps'] as List)
            .map((s) => RecipeStep.fromJson(s as Map<String, dynamic>))
            .toList()
        : null;

    return Recipe(
      id: json['id'],
      title: json['title'],
      imageUrl: json['image_url'],
      prepTimeMin: json['prep_time_min'],
      servings: json['servings'],
      ingredients: ingredients,
      instructions: instructions, // ✅ Теперь всегда строка
      detailedIngredients: detailedIngredients,
      equipment: equipment,
      steps: steps,
      category: json['category'],
      difficulty: json['difficulty'],
      cuisine: json['cuisine'],
      totalTimeMin: json['total_time_min'],
      cookTimeMin: json['cook_time_min'],
      calories: json['calories'],
    );
  }
}

class IngredientDetail {
  final String name;
  final double amount;
  final String unit;
  final String preparation;

  IngredientDetail({
    required this.name,
    required this.amount,
    required this.unit,
    required this.preparation,
  });

  factory IngredientDetail.fromJson(Map<String, dynamic> json) {
    return IngredientDetail(
      name: json['name'],
      amount: (json['amount'] is int) ? (json['amount'] as int).toDouble() : json['amount'],
      unit: json['unit'],
      preparation: json['preparation'] ?? '',
    );
  }
}

class RecipeStep {
  final int stepNumber;
  final String description;
  final int? timeMin;

  RecipeStep({
    required this.stepNumber,
    required this.description,
    this.timeMin,
  });

  factory RecipeStep.fromJson(Map<String, dynamic> json) {
    return RecipeStep(
      stepNumber: json['step_number'],
      description: json['description'],
      timeMin: json['time_min'],
    );
  }
}
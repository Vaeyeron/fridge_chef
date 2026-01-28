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
    // Обработка ingredients
    List<String> ingredients = [];
    final rawIngredients = json['ingredients'];
    
    if (rawIngredients is List) {
      for (var item in rawIngredients) {
        if (item is Map<String, dynamic>) {
          final name = item['name'] as String?;
          if (name != null) ingredients.add(name);
        } else if (item is String) {
          ingredients.add(item);
        }
      }
    }

    return Recipe(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Без названия',
      imageUrl: json['image_url'] as String?, // ← Теперь это строка
      prepTimeMin: (json['prep_time_min'] as num?)?.toInt() ?? 0,
      servings: (json['servings'] as num?)?.toInt() ?? 1,
      ingredients: ingredients,
      instructions: json['instructions'] as String? ?? '', // ← Теперь это строка
      detailedIngredients: _parseDetailedIngredients(json['detailed_ingredients']),
      equipment: _parseStringList(json['equipment']),
      steps: _parseSteps(json['steps']),
      category: json['category'] as String?,
      difficulty: json['difficulty'] as String?,
      cuisine: json['cuisine'] as String?,
      totalTimeMin: (json['total_time_min'] as num?)?.toInt(),
      cookTimeMin: (json['cook_time_min'] as num?)?.toInt(),
      calories: (json['calories'] as num?)?.toInt(),
    );
  }

  static List<IngredientDetail>? _parseDetailedIngredients(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map<String, dynamic>>()
          .map((i) => IngredientDetail.fromJson(i))
          .toList();
    }
    return null;
  }

  static List<String>? _parseStringList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return null;
  }

  static List<RecipeStep>? _parseSteps(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map<String, dynamic>>()
          .map((s) => RecipeStep.fromJson(s))
          .toList();
    }
    return null;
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
      name: json['name'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      unit: json['unit'] as String? ?? '',
      preparation: json['preparation'] as String? ?? '',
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
      stepNumber: (json['step_number'] as num?)?.toInt() ?? 0,
      description: json['description'] as String? ?? '',
      timeMin: (json['time_min'] as num?)?.toInt(),
    );
  }
}
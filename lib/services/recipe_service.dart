// lib/services/recipe_service.dart

import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/recipe.dart';
import '../utils/ingredient_normalizer.dart';

class RecipeService {
  static late List<Recipe> _recipes;

  // ✅ ОБНОВЛЁННЫЙ СПИСОК "ВСЕГДА ЕСТЬ"
  static final List<String> alwaysAvailableIngredients = [
    'вода',
    'соль',
    'сахар',
    'растительное масло', // ← если ты действительно **всегда** его имеешь
    'уксус',
    'перец',
    'лавровый лист',
  ];

  static List<String> get categories {
    final Set<String> uniqueCategories = {};
    for (final recipe in _recipes) {
      if (recipe.category != null) {
        uniqueCategories.add(recipe.category!);
      }
    }
    return uniqueCategories.toList()..sort();
  }

  static Future<void> loadRecipes() async {
    final String jsonString = await rootBundle.loadString('assets/data/recipes.json');
    final List<dynamic> jsonList = json.decode(jsonString);
    _recipes = jsonList.map((e) => Recipe.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ✅ ИСПОЛЬЗУЕМ detailed_ingredients ДЛЯ РАСЧЁТА
  static List<Recipe> findMatchingRecipes({
    required List<String> userIngredients,
    double minMatchRatio = 0.6,
    String? category,
  }) {
    final normalizedUser = IngredientNormalizer.normalizeList([
      ...userIngredients,
      ...alwaysAvailableIngredients,
    ]).toSet();

    return _recipes.where((recipe) {
      if (category != null && recipe.category != category) return false;

      // Берём имена из detailed_ingredients, если есть
      final recipeIngredientNames = recipe.detailedIngredients != null
          ? recipe.detailedIngredients!.map((d) => d.name).toList()
          : recipe.ingredients;

      final recipeNormalized = recipeIngredientNames
          .map((ing) => IngredientNormalizer.normalize(ing))
          .toSet();

      final matches = recipeNormalized.intersection(normalizedUser).length;
      final matchRatio = matches / recipeNormalized.length;

      return matchRatio >= minMatchRatio;
    }).toList()
      ..sort((a, b) {
        final aNames = a.detailedIngredients != null
            ? a.detailedIngredients!.map((d) => d.name).toList()
            : a.ingredients;
        final bNames = b.detailedIngredients != null
            ? b.detailedIngredients!.map((d) => d.name).toList()
            : b.ingredients;

        final aNorm = aNames.map((ing) => IngredientNormalizer.normalize(ing)).toSet();
        final bNorm = bNames.map((ing) => IngredientNormalizer.normalize(ing)).toSet();

        final aMatches = aNorm.intersection(normalizedUser).length / aNorm.length;
        final bMatches = bNorm.intersection(normalizedUser).length / bNorm.length;
        return bMatches.compareTo(aMatches);
      });
  }

  static List<Recipe> get recipes => List.unmodifiable(_recipes);
}
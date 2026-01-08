// lib/services/recipe_service.dart

import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/recipe.dart';
import '../utils/ingredient_normalizer.dart';

class RecipeService {
  static late List<Recipe> _recipes;

  // Список "всегда есть" — используется в поиске и на экране рецепта
  static final List<String> alwaysAvailableIngredients = [
    'вода',
    'соль',
    'сахар',
    'растительное масло',
  ];

  // Получение уникальных категорий из рецептов
  static List<String> get categories {
    final Set<String> uniqueCategories = {};
    for (final recipe in _recipes) {
      if (recipe.category != null) {
        uniqueCategories.add(recipe.category!);
      }
    }
    return uniqueCategories.toList()..sort();
  }

  // Загрузка рецептов из assets
  static Future<void> loadRecipes() async {
    final String jsonString = await rootBundle.loadString('assets/data/recipes.json');
    final List<dynamic> jsonList = json.decode(jsonString);
    _recipes = jsonList.map((e) => Recipe.fromJson(e as Map<String, dynamic>)).toList();
  }

  // Получение всех рецептов (для отладки)
  static List<Recipe> get recipes => List.unmodifiable(_recipes);

  // Основной метод поиска совпадающих рецептов
  static List<Recipe> findMatchingRecipes({
    required List<String> userIngredients,
    double minMatchRatio = 0.6,
    String? category,
  }) {
    // Нормализуем продукты пользователя + всегда есть
    final normalizedUser = IngredientNormalizer.normalizeList([
      ...userIngredients,
      ...alwaysAvailableIngredients,
    ]).toSet();

    return _recipes.where((recipe) {
      // Фильтр по категории
      if (category != null && recipe.category != category) return false;

      // Нормализуем ингредиенты рецепта
      final recipeNormalized = IngredientNormalizer.normalizeList(recipe.ingredients).toSet();
      final matches = recipeNormalized.intersection(normalizedUser).length;
      final matchRatio = matches / recipeNormalized.length;

      return matchRatio >= minMatchRatio;
    }).toList()
      // Сортировка: больше совпадений — выше
      ..sort((a, b) {
        final aNorm = IngredientNormalizer.normalizeList(a.ingredients).toSet();
        final bNorm = IngredientNormalizer.normalizeList(b.ingredients).toSet();
        final aMatches = aNorm.intersection(normalizedUser).length / aNorm.length;
        final bMatches = bNorm.intersection(normalizedUser).length / bNorm.length;
        return bMatches.compareTo(aMatches);
      });
  }

  // ✅ Исправление опечатки: всегда "alwaysAvailableIngredients"
  static List<String> get alwaysAvailableAssistantIngredients => alwaysAvailableIngredients;
}
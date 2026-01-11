// lib/services/recipe_service.dart

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:collection/collection.dart';
import '../models/recipe.dart';
import '../models/product.dart';

class RecipeService {
  static late List<Recipe> _recipes;

  // ✅ "Всегда есть" — только базовые типы
  static final Set<String> alwaysAvailableTypes = {
    'вода',
    'соль',
    'сахар',
    'растительное масло',
    'уксус',
    'перец чёрный',
    'лавровый лист',
  };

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

  // ✅ НОВАЯ ЛОГИКА: точное сравнение по базовому типу + количество
  static List<Recipe> findMatchingRecipes({
    required List<Product> userProducts,
    double minMatchRatio = 0.6,
    String? category,
  }) {
    // Фильтруем ТОЛЬКО актуальные (не просроченные) продукты
    final now = DateTime.now();
    final activeProducts = userProducts.where((p) => p.expiryDate == null || !p.expiryDate!.isBefore(now)).toList();

    return _recipes.where((recipe) {
      if (category != null && recipe.category != category) return false;

      final recipeIngredients = recipe.detailedIngredients ?? 
          recipe.ingredients.map((name) => IngredientDetail(name: name, amount: 1, unit: 'шт', preparation: '')).toList();

      int total = recipeIngredients.length;
      int matched = 0;

      for (final req in recipeIngredients) {
        final requiredType = normalizeIngredient(req.name);

        if (alwaysAvailableTypes.contains(requiredType)) {
          matched++;
          continue;
        }

        final found = activeProducts.firstWhereOrNull((p) => p.baseType == requiredType);

        if (found != null) {
          final requiredInBase = convertToBase(req.amount, req.unit);
          final availableInBase = convertToBase(found.amount, found.unit);

          if (availableInBase >= requiredInBase) {
            matched++;
          }
        }
      }

      return (matched / total) >= minMatchRatio;
    }).toList()
      ..sort((a, b) => _calculateMatch(b, activeProducts).compareTo(_calculateMatch(a, activeProducts)));
  }

  // Метод для получения недостающих ингредиентов с точным расчётом нехватки
  static List<MissingIngredientDetail> getMissingIngredients(Recipe recipe, List<Product> userProducts) {
    final now = DateTime.now();
    final activeProducts = userProducts.where((p) => p.expiryDate == null || !p.expiryDate!.isBefore(now)).toList();

    final recipeIngredients = recipe.detailedIngredients ?? 
        recipe.ingredients.map((name) => IngredientDetail(name: name, amount: 1, unit: 'шт', preparation: '')).toList();

    final missing = <MissingIngredientDetail>[];

    for (final req in recipeIngredients) {
      final requiredType = normalizeIngredient(req.name);

      if (alwaysAvailableTypes.contains(requiredType)) {
        continue;
      }

      final found = activeProducts.firstWhereOrNull((p) => p.baseType == requiredType);

      final requiredInBase = convertToBase(req.amount, req.unit);
      final availableInBase = found != null ? convertToBase(found.amount, found.unit) : 0.0;

      if (availableInBase < requiredInBase) {
        missing.add(
          MissingIngredientDetail(
            name: req.name,
            requiredAmount: req.amount,
            requiredUnit: req.unit,
            availableAmount: found?.amount ?? 0.0,
            availableUnit: found?.unit ?? 'шт',
            deficitInBase: requiredInBase - availableInBase,
          ),
        );
      }
    }

    return missing;
  }

  static double _calculateMatch(Recipe recipe, List<Product> activeProducts) {
    final ingredients = recipe.detailedIngredients ?? 
        recipe.ingredients.map((name) => IngredientDetail(name: name, amount: 1, unit: 'шт', preparation: '')).toList();

    int matched = 0;
    for (final req in ingredients) {
      final requiredType = normalizeIngredient(req.name);
      if (alwaysAvailableTypes.contains(requiredType)) {
        matched++;
        continue;
      }

      final found = activeProducts.firstWhereOrNull((p) => p.baseType == requiredType);
      if (found != null) {
        final reqBase = convertToBase(req.amount, req.unit);
        final availBase = convertToBase(found.amount, found.unit);
        if (availBase >= reqBase) {
          matched++;
        }
      }
    }

    return matched / ingredients.length;
  }

  // Унифицированная нормализация
  static String normalizeIngredient(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('молок') || lower.contains('молочн')) return 'молоко';
    if (lower.contains('сливочн масло') || lower.contains('масло сливочн')) return 'сливочное масло';
    if (lower.contains('растительн масло') || lower.contains('масло растительн')) return 'растительное масло';
    if (lower.contains('яйц') || lower.contains('яичн')) return 'яйцо';
    if (lower.contains('творог')) return 'творог';
    if (lower.contains('сыр')) return 'сыр';
    if (lower.contains('кефир')) return 'кефир';
    if (lower.contains('сметан')) return 'сметана';
    if (lower.contains('ряженк')) return 'ряженка';
    if (lower.contains('йогурт')) return 'йогурт';
    if (lower.contains('фарш') && (lower.contains('мяс') || lower.contains('говяж') || lower.contains('свин') || lower.contains('кури'))) return 'фарш мясной';
    if (lower.contains('куриц') || lower.contains('цыплёнок')) return 'курица';
    if (lower.contains('говядин')) return 'говядина';
    if (lower.contains('свинин')) return 'свинина';
    if (lower.contains('рыб') || lower.contains('сёмга') || lower.contains('форель') || lower.contains('тунец') || lower.contains('горбуша')) return 'рыба';
    if (lower.contains('картофель') || lower.contains('картошк')) return 'картофель';
    if (lower.contains('морковь')) return 'морковь';
    if (lower.contains('лук')) return 'лук';
    if (lower.contains('чеснок')) return 'чеснок';
    if (lower.contains('капуст')) return 'капуста';
    if (lower.contains('помидор') || lower.contains('томат')) return 'помидор';
    if (lower.contains('огурец')) return 'огурец';
    if (lower.contains('перец болгарск') || lower.contains('сладкий перец')) return 'перец болгарский';
    if (lower.contains('рис')) return 'рис';
    if (lower.contains('гречк')) return 'гречка';
    if (lower.contains('овсянк')) return 'овсянка';
    if (lower.contains('мук') || lower.contains('мука')) return 'мука';
    if (lower.contains('соль')) return 'соль';
    if (lower.contains('сахар')) return 'сахар';
    if (lower.contains('вода')) return 'вода';
    if (lower.contains('уксус')) return 'уксус';
    if (lower.contains('лавровый лист')) return 'лавровый лист';
    if (lower.contains('перец')) return 'перец чёрный';
    return lower;
  }

  static double convertToBase(double amount, String unit) {
    final lower = unit.toLowerCase().trim();
    if (lower == 'г' || lower == 'грамм') return amount;
    if (lower == 'кг' || lower == 'килограмм') return amount * 1000;
    if (lower == 'мл' || lower == 'миллилитр') return amount;
    if (lower == 'л' || lower == 'литр') return amount * 1000;
    return amount;
  }

  static List<Recipe> get recipes => List.unmodifiable(_recipes);

  static List<String> get cuisines {
  final Set<String> unique = {};
  for (final recipe in _recipes) {
    if (recipe.cuisine != null) {
      unique.add(recipe.cuisine!);
    }
  }
  return unique.toList()..sort();
}
}

class MissingIngredient {
  final String name;
  final double amount;
  final String unit;

  MissingIngredient({required this.name, required this.amount, required this.unit});
}

class MissingIngredientDetail {
  final String name;
  final double requiredAmount;
  final String requiredUnit;
  final double availableAmount;
  final String availableUnit;
  final double deficitInBase; // для внутреннего использования

  MissingIngredientDetail({
    required this.name,
    required this.requiredAmount,
    required this.requiredUnit,
    required this.availableAmount,
    required this.availableUnit,
    required this.deficitInBase,
  });
}
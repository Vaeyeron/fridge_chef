import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';
import '../utils/ingredient_normalizer.dart';

class IngredientService {
  static List<String> _allIngredients = [];

  // Загружаем все ингредиенты из recipes.json
  static Future<void> loadIngredients() async {
    final String jsonString = await rootBundle.loadString('assets/data/recipes.json');
    final List<dynamic> jsonList = json.decode(jsonString);

    final Set<String> uniqueIngredients = <String>{};

    for (var recipe in jsonList) {
      final List<dynamic> ingredients = recipe['ingredients'];
      for (var ing in ingredients) {
        // Нормализуем и добавляем
        uniqueIngredients.add(IngredientNormalizer.normalize(ing));
      }
    }

    _allIngredients = uniqueIngredients.toList()
      ..sort((a, b) => a.compareTo(b)); // сортируем по алфавиту
  }

  static List<String> get allIngredients => _allIngredients;

  // Получить подсказки по запросу
  static List<String> getSuggestions(String query) {
    if (query.isEmpty) {
      return _allIngredients.take(10).toList(); // первые 10
    }

    final normalizedQuery = IngredientNormalizer.normalize(query);
    return _allIngredients
        .where((ing) => ing.startsWith(normalizedQuery) || ing.contains(query.toLowerCase()))
        .take(8)
        .toList();
  }
}
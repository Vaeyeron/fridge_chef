// lib/utils/ingredient_normalizer.dart

class IngredientNormalizer {
  // ✅ Публичный метод — можно вызывать извне
  static String normalize(String ingredient) {
    return _normalizeIngredient(ingredient);
  }

  // Приватный метод — внутренний
  static String _normalizeIngredient(String ing) {
    final lower = ing.toLowerCase().trim();

    final replacements = {
      'молоко': ['молок'],
      'творог': ['творог'],
      'сыр': ['сыр'],
      'кефир': ['кефир'],
      'сметана': ['сметан'],
      'ряженка': ['ряженк'],
      'йогурт': ['йогурт'],
      'масло сливочное': ['масло сливочн', 'сливочное масло'],
      'масло растительное': ['масло растительн', 'растительное масло', 'подсолнечное масло', 'оливковое масло'],
      'яйцо': ['яйц', 'яичн'],
      'фарш мясной': ['фарш мясн', 'фарш говяжий', 'фарш свиной', 'фарш куриный'],
      'курица': ['куриц', 'цыплёнок'],
      'говядина': ['говядин'],
      'свинина': ['свинин'],
      'рыба': ['рыб', 'сёмга', 'форель', 'тунец', 'горбуша'],
      'картофель': ['картоф', 'картошк'],
      'морковь': ['морков'],
      'лук': ['лук'],
      'чеснок': ['чеснок'],
      'капуста': ['капуст'],
      'помидор': ['помидор', 'томат'],
      'огурец': ['огурец'],
      'перец болгарский': ['перец болгарск', 'сладкий перец'],
      'рис': ['рис'],
      'гречка': ['гречк'],
      'овсянка': ['овсянк'],
      'мука': ['мук', 'мука'],
      'соль': ['соль'],
      'сахар': ['сахар'],
      'вода': ['вода'],
    };

    for (final entry in replacements.entries) {
      final keyword = entry.key;
      final patterns = entry.value;
      for (final pattern in patterns) {
        if (lower.contains(pattern)) {
          return keyword;
        }
      }
    }

    return lower; // Если не найдено — возвращаем как есть
  }

  // Метод для нормализации списка (для поиска рецептов)
  static Set<String> normalizeList(List<String> ingredients) {
    final Set<String> normalized = {};
    for (String ing in ingredients) {
      normalized.add(normalize(ing));
    }
    return normalized;
  }
}
// lib/utils/ingredient_normalizer.dart

class IngredientNormalizer {
  static String normalize(String name) {
    if (name.isEmpty) return name;
    return _normalizeName(name);
  }

  static List<String> normalizeList(List<String> names) {
    return names.map(normalize).toList();
  }

  static String _normalizeName(String name) {
    final lower = name.toLowerCase().trim();

    // 🔄 Определяем правила в порядке убывания длины (самые длинные — первыми)
    final rules = [
      // Сливочное масло
      if (lower.contains('сливочное масло') || lower.contains('масло сливочное'))
        'сливочное масло',

      // Растительное масло
      if (lower.contains('растительное масло') ||
          lower.contains('масло растительное') ||
          lower.contains('подсолнечное масло') ||
          lower.contains('оливковое масло'))
        'растительное масло',

      // Остальные продукты
      if (lower.contains('молок') || lower.contains('молочн')) 'молоко',
      if (lower.contains('творог')) 'творог',
      if (lower.contains('сыр')) 'сыр',
      if (lower.contains('кефир')) 'кефир',
      if (lower.contains('сметан')) 'сметана',
      if (lower.contains('ряженк')) 'ряженка',
      if (lower.contains('йогурт')) 'йогурт',
      if (lower.contains('яйц') || lower.contains('яичн')) 'яйцо',
      if (lower.contains('фарш') && (lower.contains('мяс') || lower.contains('говяж') || lower.contains('свин') || lower.contains('кури'))) 'фарш мясной',
      if (lower.contains('куриц') || lower.contains('цыплёнок')) 'курица',
      if (lower.contains('говядин')) 'говядина',
      if (lower.contains('свинин')) 'свинина',
      if (lower.contains('рыб') || lower.contains('сёмга') || lower.contains('форель') || lower.contains('тунец') || lower.contains('горбуша')) 'рыба',
      if (lower.contains('картоф') || lower.contains('картошк')) 'картофель',
      if (lower.contains('морков')) 'морковь',
      if (lower.contains('лук') && !lower.contains('чесн')) 'лук',
      if (lower.contains('чеснок')) 'чеснок',
      if (lower.contains('капуст')) 'капуста',
      if (lower.contains('помидор') || lower.contains('томат')) 'помидор',
      if (lower.contains('огурец')) 'огурец',
      if (lower.contains('перец болгарск') || lower.contains('сладкий перец')) 'перец болгарский',
      if (lower.contains('рис')) 'рис',
      if (lower.contains('гречк')) 'гречка',
      if (lower.contains('овсянк')) 'овсянка',
      if (lower.contains('мук') || lower.contains('мука')) 'мука',
      if (lower.contains('соль')) 'соль',
      if (lower.contains('сахар')) 'сахар',
      if (lower.contains('вода')) 'вода',
    ];

    // Возвращаем первое найденное совпадение
    if (rules.isNotEmpty) {
      return rules[0];
    }

    // Если ничего не нашлось — возвращаем как есть
    return lower;
  }
}
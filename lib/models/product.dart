// lib/models/product.dart

class Product {
  final String name; // Полное название: "молоко EcoNiva"
  final String normalizedType; // Нормализованный тип: "молоко"
  final double amount;
  final String unit;
  final DateTime? expiryDate;
  final String category;

  Product({
    required this.name,
    required this.amount,
    required this.unit,
    this.expiryDate,
    String? category,
  })  : normalizedType = _normalizeName(name),
        category = category ?? _detectCategory(_normalizeName(name));

  // Публичный метод — можно вызывать извне
  static String detectCategory(String name) {
    return _detectCategory(_normalizeName(name));
  }

  // Нормализация: "молоко EcoNiva" → "молоко"
  static String _normalizeName(String name) {
    final lower = name.toLowerCase().trim();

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

    return lower;
  }

  static String _detectCategory(String normalizedType) {
    final lower = normalizedType.toLowerCase();

    if (lower.contains('молок') || lower.contains('кефир') || lower.contains('йогурт') ||
        lower.contains('ряженк') || lower.contains('сметан') || lower.contains('творог') ||
        lower.contains('сыр')) {
      return 'Молочные продукты';
    }

    if (lower.contains('мяс') || lower.contains('говядин') || lower.contains('свинин') ||
        lower.contains('куриц') || lower.contains('фарш') || lower.contains('рыб')) {
      return 'Мясо и рыба';
    }

    if (lower.contains('яйц')) {
      return 'Яйца';
    }

    if (lower.contains('картоф') || lower.contains('морков') || lower.contains('лук') ||
        lower.contains('помидор') || lower.contains('огурец') || lower.contains('капуст')) {
      return 'Овощи';
    }

    return 'Прочее';
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      name: json['name'] != null ? json['name'] as String : 'Без названия',
      amount: json['amount'] is int
          ? (json['amount'] as int).toDouble()
          : json['amount'] is double
              ? json['amount'] as double
              : 1.0,
      unit: json['unit'] != null ? json['unit'] as String : 'шт',
      expiryDate: json['expiryDate'] != null ? DateTime.parse(json['expiryDate'] as String) : null,
      category: json['category'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'amount': amount,
      'unit': unit,
      'expiryDate': expiryDate?.toIso8601String(),
      'category': category,
    };
  }
}
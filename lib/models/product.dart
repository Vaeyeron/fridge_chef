// lib/models/product.dart

class Product {
  final String name;
  final String normalizedType;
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

  // Приватный метод — внутренний
  static String _detectCategory(String normalizedType) {
    final lower = normalizedType.toLowerCase();

    if (lower.contains('молок') || lower.contains('кефир') || lower.contains('йогурт') ||
        lower.contains('ряженк') || lower.contains('сметан') || lower.contains('творог') ||
        lower.contains('сыр') || lower.contains('сливк') || lower.contains('маскарпоне') ||
        lower.contains('рикотта') || lower.contains('фета') || lower.contains('бри') ||
        lower.contains('моцарелл') || lower.contains('чеддер') || lower.contains('гауда')) {
      return 'Молочные продукты';
    }

    if (lower.contains('мяс') || lower.contains('говядин') || lower.contains('свинин') ||
        lower.contains('куриц') || lower.contains('индей') || lower.contains('фарш') ||
        lower.contains('рыб') || lower.contains('сёмга') || lower.contains('форел') ||
        lower.contains('тунец') || lower.contains('горбуш') || lower.contains('креветк') ||
        lower.contains('кальмар') || lower.contains('осьминог') || lower.contains('икра')) {
      return 'Мясо и рыба';
    }

    if (lower.contains('яйц')) {
      return 'Яйца';
    }

    if (lower.contains('картоф') || lower.contains('морков') || lower.contains('лук') ||
        lower.contains('чеснок') || lower.contains('капуст') || lower.contains('помидор') ||
        lower.contains('огурец') || lower.contains('перец') || lower.contains('баклажан') ||
        lower.contains('кабачок') || lower.contains('тыква') || lower.contains('свёкл')) {
      return 'Овощи';
    }

    if (lower.contains('рис') || lower.contains('гречк') || lower.contains('овсянк') ||
        lower.contains('манк') || lower.contains('перловк') || lower.contains('пшено') ||
        lower.contains('булгур') || lower.contains('чечевиц') || lower.contains('нут') ||
        lower.contains('фасоль')) {
      return 'Крупы';
    }

    if (lower.contains('мук') || lower.contains('хлеб') || lower.contains('булк') ||
        lower.contains('печень') || lower.contains('сухар') || lower.contains('тесто')) {
      return 'Выпечка';
    }

    if (lower.contains('масл') || lower.contains('соль') || lower.contains('сахар') ||
        lower.contains('уксус') || lower.contains('перец') || lower.contains('специ') ||
        lower.contains('соус') || lower.contains('горчиц') || lower.contains('майонез') ||
        lower.contains('кетчуп')) {
      return 'Приправы и масло';
    }

    if (lower.contains('чай') || lower.contains('кофе') || lower.contains('сок') ||
        lower.contains('вода') || lower.contains('газиров') || lower.contains('вин') ||
        lower.contains('пив') || lower.contains('лимонад') || lower.contains('квас')) {
      return 'Напитки';
    }

    if (lower.contains('мёд') || lower.contains('варень') || lower.contains('шоколад') ||
        lower.contains('конфет') || lower.contains('торт') || lower.contains('морожен')) {
      return 'Сладости';
    }

    return 'Прочее';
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

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      name: json['name'] != null ? json['name'] as String : 'Без названия',
      amount: json['amount'] is int
          ? (json['amount'] as int).toDouble()
          : json['amount'] is double
              ? json['amount'] as double
              : 1.0,
      unit: json['unit'] != null ? json['unit'] as String : 'шт',
      expiryDate: json['expiryDate'] != null
          ? DateTime.parse(json['expiryDate'] as String)
          : null,
      category: json['category'] != null ? json['category'] as String : null,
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
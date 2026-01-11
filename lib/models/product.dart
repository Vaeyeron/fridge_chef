// lib/models/product.dart

class Product {
  final String baseType;   // ← нормализованный тип: "молоко", "яйцо"
  final String brand;      // ← бренд: "Домик в деревне", "Село"
  final double amount;
  final String unit;
  final DateTime? expiryDate;
  final String category;

  // Полное название для отображения
  String get displayName => brand.isEmpty ? baseType : '$baseType $brand';

  Product({
    required this.baseType,
    this.brand = '',
    required this.amount,
    required this.unit,
    this.expiryDate,
    String? category,
  }) : category = category ?? _detectCategory(baseType);

  // Для обратной совместимости — можно создавать из полного имени
  factory Product.fromFullName({
    required String fullName,
    required double amount,
    required String unit,
    DateTime? expiryDate,
    String? category,
  }) {
    final normalized = _normalizeName(fullName);
    final brand = fullName.toLowerCase().contains(normalized)
        ? fullName.replaceFirst(RegExp(normalized, caseSensitive: false), '').trim()
        : '';
    return Product(
      baseType: normalized,
      brand: brand,
      amount: amount,
      unit: unit,
      expiryDate: expiryDate,
      category: category,
    );
  }

  static String _normalizeName(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('молок') || lower.contains('молочн')) return 'молоко';
    if (lower.contains('творог')) return 'творог';
    if (lower.contains('сыр')) return 'сыр';
    if (lower.contains('кефир')) return 'кефир';
    if (lower.contains('сметан')) return 'сметана';
    if (lower.contains('ряженк')) return 'ряженка';
    if (lower.contains('йогурт')) return 'йогурт';
    if (lower.contains('сливочн масло') || lower.contains('масло сливочн')) return 'сливочное масло';
    if (lower.contains('растительн масло') || lower.contains('масло растительн') ||
        lower.contains('подсолнечн масло') || lower.contains('оливковое масло')) return 'растительное масло';
    if (lower.contains('яйц') || lower.contains('яичн')) return 'яйцо';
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

  static String _detectCategory(String baseType) {
    final lower = baseType.toLowerCase();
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

  // Для сохранения/загрузки
  Map<String, dynamic> toJson() {
    return {
      'baseType': baseType,
      'brand': brand,
      'amount': amount,
      'unit': unit,
      'expiryDate': expiryDate?.toIso8601String(),
      'category': category,
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      baseType: json['baseType'] as String? ?? 'Без типа', // ✅ Безопасное значение
      brand: json['brand'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      unit: json['unit'] as String? ?? 'шт',
      expiryDate: json['expiryDate'] != null ? DateTime.parse(json['expiryDate'] as String) : null,
      category: json['category'] as String? ?? 'Прочее',
    );
  }
}
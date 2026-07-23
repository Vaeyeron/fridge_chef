import 'package:cloud_firestore/cloud_firestore.dart';

// ✅ БЕЗОПАСНЫЙ ENUM ЕДИНИЦ ИЗМЕРЕНИЯ С FALLBACK
enum Unit { kg, l, pcs }

class Ingredient {
  final String name;
  final double amount;
  final Unit unit;

  const Ingredient({
    required this.name,
    required this.amount,
    required this.unit,
  });

  factory Ingredient.fromMap(Map<String, dynamic> map) {
    // ✅ БЕЗОПАСНОЕ ПРЕОБРАЗОВАНИЕ ЕДИНИЦЫ ИЗМЕРЕНИЯ
    final unitString = (map['unit'] as String?)?.toLowerCase() ?? 'pcs';
    
    // Маппинг русских обозначений на enum
    final Map<String, Unit> unitMapping = {
      'кг': Unit.kg,
      'kg': Unit.kg,
      'kilogram': Unit.kg,
      'литр': Unit.l,
      'l': Unit.l,
      'liter': Unit.l,
      'штука': Unit.pcs,
      'шт': Unit.pcs,
      'pcs': Unit.pcs,
      'piece': Unit.pcs,
    };

    final unit = unitMapping[unitString] ?? Unit.pcs; // Fallback на pcs

    return Ingredient(
      name: map['name'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      unit: unit,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'amount': amount,
        'unit': unit.name,
      };
}

class Recipe {
  final String id;
  final String title;
  final List<Ingredient> ingredients;
  final int totalTimeMin;
  final int calories;
  final String? categoryId;
  final String? description;

  const Recipe({
    required this.id,
    required this.title,
    required this.ingredients,
    required this.totalTimeMin,
    required this.calories,
    this.categoryId,
    this.description,
  });

  // Для провайдера доступности
  List<Map<String, dynamic>> get ingredientsAsMaps =>
      ingredients.map((i) => i.toMap()).toList();

  factory Recipe.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;

    // ✅ БЕЗОПАСНЫЙ ПАРСИНГ ИНГРЕДИЕНТОВ
    final ingredientsRaw = data['ingredients'] as List<dynamic>?;
    final List<Ingredient> ingredients = ingredientsRaw != null
        ? ingredientsRaw
            .whereType<Map<String, dynamic>>()
            .map((e) => Ingredient.fromMap(e))
            .toList()
        : [];

    // ✅ БЕЗОПАСНЫЙ ПАРСИНГ ЧИСЛОВЫХ ПОЛЕЙ
    final totalTimeMinRaw = data['total_time_min'] as num?;
    final caloriesRaw = data['calories'] as num?;

    return Recipe(
      id: doc.id,
      title: data['title'] as String? ?? 'Без названия',
      ingredients: ingredients,
      totalTimeMin: totalTimeMinRaw?.toInt().clamp(1, 9999) ?? 30,
      calories: caloriesRaw?.toInt().clamp(0, 9999) ?? 0,
      categoryId: data['category_id'] as String?,
      description: data['description'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'ingredients': ingredients.map((i) => i.toMap()).toList(),
        'total_time_min': totalTimeMin,
        'calories': calories,
        'category_id': categoryId,
        'description': description,
      };
}
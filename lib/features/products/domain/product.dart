import 'package:cloud_firestore/cloud_firestore.dart';

enum ProductUnit { kg, l, pcs }

extension ProductUnitExtension on ProductUnit {
  String get localizedName {
    switch (this) {
      case ProductUnit.kg: return 'кг';
      case ProductUnit.l: return 'л';
      case ProductUnit.pcs: return 'шт';
    }
  }

  int get baseMultiplier => this == ProductUnit.pcs ? 1 : 1000;
}

class Product {
  final String id;
  final String name;
  final String normalizedName;
  final int quantityBase;
  final ProductUnit unit;
  final DateTime? expirationDate;
  final String? brand;
  final String? categoryId;
  final DateTime addedAt;
  final String? photoUrl;
  final String? addedBy;
  
  // ✅ НОВОЕ ПОЛЕ: Группа для схлопывания
  final String? groupName;

  const Product({
    required this.id,
    required this.name,
    required this.normalizedName,
    required this.quantityBase,
    required this.unit,
    this.expirationDate,
    this.brand,
    this.categoryId,
    required this.addedAt,
    this.photoUrl,
    this.addedBy,
    this.groupName,
  });

  double get displayQuantity => quantityBase / unit.baseMultiplier;

  bool get isExpired => expirationDate != null && expirationDate!.isBefore(DateTime.now());
  
  bool get isExpiringSoon {
    if (expirationDate == null) return false;
    final now = DateTime.now();
    final diff = expirationDate!.difference(now).inDays;
    return diff >= 0 && diff <= 3;
  }

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    
    final unitString = data['unit'] as String? ?? 'pcs';
    final unit = ProductUnit.values.firstWhere(
      (e) => e.name == unitString,
      orElse: () => ProductUnit.pcs,
    );

    return Product(
      id: doc.id,
      name: data['name'] as String? ?? '',
      normalizedName: data['normalizedName'] as String? ?? '',
      quantityBase: (data['quantityBase'] as num?)?.toInt() ?? 0,
      unit: unit,
      expirationDate: (data['expirationDate'] as Timestamp?)?.toDate(),
      brand: data['brand'] as String?,
      categoryId: data['categoryId'] as String?,
      addedAt: (data['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      photoUrl: data['photoUrl'] as String?,
      addedBy: data['addedBy'] as String?,
      // ✅ ЧТЕНИЕ ГРУППЫ
      groupName: data['groupName'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'normalizedName': normalizedName,
        'quantityBase': quantityBase,
        'unit': unit.name,
        'expirationDate': expirationDate != null ? Timestamp.fromDate(expirationDate!) : null,
        'brand': brand,
        'categoryId': categoryId,
        'addedAt': Timestamp.fromDate(addedAt),
        'photoUrl': photoUrl,
        'addedBy': addedBy,
        // ✅ ЗАПИСЬ ГРУППЫ
        'groupName': groupName,
      };

  Product copyWith({
    String? id,
    String? name,
    String? normalizedName,
    int? quantityBase,
    ProductUnit? unit,
    DateTime? expirationDate,
    String? brand,
    String? categoryId,
    DateTime? addedAt,
    String? photoUrl,
    String? addedBy,
    String? groupName,
  }) =>
      Product(
        id: id ?? this.id,
        name: name ?? this.name,
        normalizedName: normalizedName ?? this.normalizedName,
        quantityBase: quantityBase ?? this.quantityBase,
        unit: unit ?? this.unit,
        expirationDate: expirationDate ?? this.expirationDate,
        brand: brand ?? this.brand,
        categoryId: categoryId ?? this.categoryId,
        addedAt: addedAt ?? this.addedAt,
        photoUrl: photoUrl ?? this.photoUrl,
        addedBy: addedBy ?? this.addedBy,
        groupName: groupName ?? this.groupName,
      );
}

// ✅ КЛАСС ДЛЯ АГРЕГАЦИИ ПРОДУКТОВ В ГРУППЫ
class ProductGroup {
  final String groupName; // Название группы (или имя продукта, если группы нет)
  final List<Product> products; // Список всех продуктов внутри этой группы
  
  ProductGroup(this.groupName, this.products);

  // Флаг: true, если в группе всего 1 продукт (не надо открывать экран группы)
  bool get isSingleProduct => products.length == 1;

  // Самый близкий срок годности среди всех продуктов группы (для кольца свежести)
  DateTime? get nearestExpiration {
    final validDates = products.where((p) => p.expirationDate != null).map((p) => p.expirationDate!).toList();
    if (validDates.isEmpty) return null;
    return validDates.reduce((a, b) => a.isBefore(b) ? a : b);
  }

  // Общее количество (если единицы измерения совпадают)
  double get totalQuantity {
    if (products.isEmpty) return 0;
    // Упрощение: считаем, что в одной группе единицы измерения одинаковые (берем первый)
    final unit = products.first.unit.baseMultiplier;
    final totalBase = products.fold<int>(0, (sum, p) => sum + p.quantityBase);
    return totalBase / unit;
  }
  
  // Количество уникальных видов продуктов в группе
  int get uniqueTypesCount => products.length;
}
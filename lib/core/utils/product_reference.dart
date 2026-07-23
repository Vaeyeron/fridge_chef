import '../../features/products/domain/product.dart';

class ReferenceProduct {
  final String name;
  final String normalizedName;
  final String category;
  final ProductUnit unit;
  final int defaultShelfLifeDays;
  
  // ✅ НОВОЕ ПОЛЕ: Группа для схлопывания в UI
  final String? groupName; 

  const ReferenceProduct({
    required this.name,
    required this.normalizedName,
    required this.category,
    required this.unit,
    required this.defaultShelfLifeDays,
    this.groupName, // Опционально
  });
}

/// Расширенный справочник популярных продуктов с поддержкой группировки
const List<ReferenceProduct> kReferenceProducts = [
  // === ХЛЕБ И ВЫПЕЧКА (Группируем) ===
  ReferenceProduct(
    name: 'Белый хлеб',
    normalizedName: 'хлеб белый',
    category: 'Хлеб и выпечка',
    unit: ProductUnit.pcs,
    defaultShelfLifeDays: 3,
    groupName: 'Хлеб', // ✅ Группа
  ),
  ReferenceProduct(
    name: 'Чёрный хлеб',
    normalizedName: 'хлеб чёрный',
    category: 'Хлеб и выпечка',
    unit: ProductUnit.pcs,
    defaultShelfLifeDays: 4,
    groupName: 'Хлеб', // ✅ Та же группа
  ),
  ReferenceProduct(
    name: 'Батон',
    normalizedName: 'батон',
    category: 'Хлеб и выпечка',
    unit: ProductUnit.pcs,
    defaultShelfLifeDays: 3,
    groupName: 'Хлеб', // ✅ Тоже в группу
  ),
  ReferenceProduct(
    name: 'Лаваш',
    normalizedName: 'лаваш',
    category: 'Хлеб и выпечка',
    unit: ProductUnit.pcs,
    defaultShelfLifeDays: 5,
    groupName: 'Хлеб',
  ),

  // === МОЛОЧНЫЕ ПРОДУКТЫ (Группируем молоко по жирности) ===
  ReferenceProduct(
    name: 'Молоко 3.2%',
    normalizedName: 'молоко 3.2',
    category: 'Молочные продукты',
    unit: ProductUnit.l,
    defaultShelfLifeDays: 7,
    groupName: 'Молоко', 
  ),
  ReferenceProduct(
    name: 'Молоко 1.5%',
    normalizedName: 'молоко 1.5',
    category: 'Молочные продукты',
    unit: ProductUnit.l,
    defaultShelfLifeDays: 7,
    groupName: 'Молоко',
  ),
  ReferenceProduct(
    name: 'Кефир',
    normalizedName: 'кефир',
    category: 'Молочные продукты',
    unit: ProductUnit.l,
    defaultShelfLifeDays: 5,
    groupName: null, // Не группируем, так как это отдельный продукт
  ),
  ReferenceProduct(
    name: 'Йогурт',
    normalizedName: 'йогурт',
    category: 'Молочные продукты',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 10,
    groupName: null,
  ),

  // === ОВОЩИ (Не группируем) ===
  ReferenceProduct(
    name: 'Огурцы',
    normalizedName: 'огурец',
    category: 'Овощи',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 7,
    groupName: null,
  ),
  ReferenceProduct(
    name: 'Помидоры',
    normalizedName: 'помидор',
    category: 'Овощи',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 7,
    groupName: null,
  ),
  ReferenceProduct(
    name: 'Картофель',
    normalizedName: 'картофель',
    category: 'Овощи',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 30,
    groupName: null,
  ),

  // === ФРУКТЫ (Не группируем) ===
  ReferenceProduct(
    name: 'Яблоки',
    normalizedName: 'яблоко',
    category: 'Фрукты',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 14,
    groupName: null,
  ),
  ReferenceProduct(
    name: 'Бананы',
    normalizedName: 'банан',
    category: 'Фрукты',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 7,
    groupName: null,
  ),

  // === МЯСО (Не группируем) ===
  ReferenceProduct(
    name: 'Курица',
    normalizedName: 'курица',
    category: 'Мясо и птица',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 3,
    groupName: null,
  ),
  ReferenceProduct(
    name: 'Говядина',
    normalizedName: 'говядина',
    category: 'Мясо и птица',
    unit: ProductUnit.kg,
    defaultShelfLifeDays: 3,
    groupName: null,
  ),
];

/// Поиск продуктов по названию (с поддержкой синонимов)
List<ReferenceProduct> searchReferenceProducts(String query) {
  if (query.isEmpty) return [];
  
  final lowerQuery = query.toLowerCase();
  return kReferenceProducts.where((product) {
    return product.name.toLowerCase().contains(lowerQuery) ||
           product.normalizedName.contains(lowerQuery);
  }).toList();
}
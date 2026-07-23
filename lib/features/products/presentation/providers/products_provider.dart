import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/product_repository.dart';
import '../../domain/product.dart';

// ✅ ИСХОДНЫЙ СТРИМ ПРОДУКТОВ (без группировки)
final productsStreamProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(productRepositoryProvider).watchProducts();
});

// ✅ НОВЫЙ ПРОВАЙДЕР С ГРУППИРОВКОЙ
final groupedProductsProvider = Provider<List<ProductGroup>>((ref) {
  final productsAsync = ref.watch(productsStreamProvider);
  final products = productsAsync.valueOrNull ?? [];
  
  if (products.isEmpty) return [];

  final Map<String, List<Product>> groupsMap = {};

  for (final product in products) {
    // Ключ группировки: если есть groupName, используем его. 
    // Иначе используем ID продукта (чтобы каждый продукт без группы был отдельной "группой" из 1 элемента)
    final key = product.groupName ?? product.id; 
    
    if (!groupsMap.containsKey(key)) {
      groupsMap[key] = [];
    }
    groupsMap[key]!.add(product);
  }

  final List<ProductGroup> result = [];
  for (final entry in groupsMap.entries) {
    // Если groupName не был задан (key == product.id), то название группы - это имя продукта
    final name = entry.value.first.groupName ?? entry.value.first.name;
    result.add(ProductGroup(name, entry.value));
  }

  // Сортировка групп: сначала те, где есть просрочка/скорая порча
  result.sort((a, b) {
    final dateA = a.nearestExpiration ?? DateTime(9999);
    final dateB = b.nearestExpiration ?? DateTime(9999);
    return dateA.compareTo(dateB);
  });

  return result;
});

// ✅ ПРОВАЙДЕР ДЛЯ ПРОСРОЧЕННЫХ ПРОДУКТОВ
final expiredProductsProvider = Provider<List<Product>>((ref) {
  final productsAsync = ref.watch(productsStreamProvider);
  final products = productsAsync.valueOrNull ?? [];
  return products.where((p) => p.isExpired).toList();
});
import '../../products/domain/product.dart';

class MissingIngredient {
  final String name;
  final double needed;
  final double available;
  final ProductUnit unit;

  const MissingIngredient({
    required this.name,
    required this.needed,
    required this.available,
    required this.unit,
  });
}

class RecipeAvailability {
  final bool isAvailable;
  final List<MissingIngredient> missing;

  const RecipeAvailability({
    required this.isAvailable,
    required this.missing,
  });
}

/// Проверяет доступность ингредиентов рецепта
RecipeAvailability checkRecipeAvailability({
  required List<Map<String, dynamic>> recipeIngredients,
  required List<Product> allProducts,
  required Map<String, double> lockedQuantities,
}) {
  const kAlwaysAvailableIngredients = {'соль', 'перец', 'вода', 'масло'};

  final missing = <MissingIngredient>[];

  for (final ing in recipeIngredients) {
    final rawName = ing['name'] as String;
    final normalized = (ing['normalizedName'] as String? ?? rawName).toLowerCase();

    // Пропускаем всегда доступные ингредиенты
    if (kAlwaysAvailableIngredients.contains(normalized)) continue;

    final needed = (ing['amount'] as num).toDouble();
    final unitStr = ing['unit'] as String? ?? 'pcs';
    final unit = ProductUnit.values.firstWhere(
      (e) => e.name == unitStr,
      orElse: () => ProductUnit.pcs,
    );

    final matching = allProducts
        .where((p) => p.normalizedName == normalized)
        .toList();

    // ✅ ИСПРАВЛЕНО: используем displayQuantity вместо quantity
    double totalAvailable =
        matching.fold(0.0, (sum, p) => sum + p.displayQuantity);

    final locked = lockedQuantities[normalized] ?? 0.0;
    final effectiveAvailable =
        (totalAvailable - locked).clamp(0.0, double.infinity);

    if (effectiveAvailable < needed) {
      missing.add(MissingIngredient(
        name: rawName,
        needed: needed,
        available: effectiveAvailable,
        unit: unit,
      ));
    }
  }

  return RecipeAvailability(
    isAvailable: missing.isEmpty,
    missing: missing,
  );
}
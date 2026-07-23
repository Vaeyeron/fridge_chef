import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/recipe_availability.dart';
import '../../../products/presentation/providers/products_provider.dart';
import 'active_sessions_provider.dart';

final recipeAvailabilityProvider = Provider.family<RecipeAvailability, List<Map<String, dynamic>>>(
  (ref, ingredients) {
    final productsAsync = ref.watch(productsStreamProvider);
    final locked = ref.watch(lockedQuantitiesProvider);

    final products = productsAsync.valueOrNull ?? [];

    return checkRecipeAvailability(
      recipeIngredients: ingredients,
      allProducts: products,
      lockedQuantities: locked,
    );
  },
);
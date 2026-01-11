// lib/screens/recipe_search_screen.dart

import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/recipe.dart';
import '../services/product_service.dart';
import '../services/recipe_service.dart';
import 'recipe_detail_screen.dart';
import 'package:collection/collection.dart';

class RecipeSearchScreen extends StatefulWidget {
  const RecipeSearchScreen({super.key});

  @override
  State<RecipeSearchScreen> createState() => _RecipeSearchScreenState();
}

class _RecipeSearchScreenState extends State<RecipeSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  double _matchRatio = 0.6;
  String _selectedCategory = 'Все категории';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Recipe> get _filteredAndSortedRecipes {
    final recipes = RecipeService.findMatchingRecipes(
      userProducts: ProductService.products,
      minMatchRatio: _matchRatio,
      category: _selectedCategory != 'Все категории' ? _selectedCategory : null,
    );

    if (_searchQuery.isNotEmpty) {
      return recipes.where((recipe) {
        return recipe.title.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    return recipes;
  }

  int _calculateMatchPercentage(Recipe recipe) {
    final recipeIngredients = recipe.detailedIngredients ?? 
        recipe.ingredients.map((name) => IngredientDetail(name: name, amount: 1, unit: 'шт', preparation: '')).toList();

    int matched = 0;
    for (final required in recipeIngredients) {
      final normalizedReq = RecipeService.normalizeIngredient(required.name);
      if (RecipeService.alwaysAvailableTypes.contains(normalizedReq)) {
        matched++;
        continue;
      }

      final found = ProductService.products.firstWhereOrNull(
        (p) => p.baseType == normalizedReq,
      );

      if (found != null) {
        final reqBase = RecipeService.convertToBase(required.amount, required.unit);
        final availBase = RecipeService.convertToBase(found.amount, found.unit);
        if (availBase >= reqBase) {
          matched++;
        }
      }
    }
    return (matched / recipeIngredients.length * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['Все категории', ...RecipeService.categories];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Рецепты'),
        backgroundColor: Colors.orange,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Поиск по названию рецепта...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Фильтры
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    items: categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedCategory = value;
                        });
                      }
                    },
                    decoration: const InputDecoration(labelText: 'Категория'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Slider(
                    value: _matchRatio,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    label: '${(_matchRatio * 100).round()}%',
                    onChanged: (value) {
                      setState(() {
                        _matchRatio = value;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          // Список рецептов
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _filteredAndSortedRecipes.length,
              itemBuilder: (context, index) {
                final recipe = _filteredAndSortedRecipes[index];
                final matchPercent = _calculateMatchPercentage(recipe);

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: recipe.imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              recipe.imageUrl!,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const Icon(Icons.error),
                            ),
                          )
                        : const Icon(Icons.restaurant_menu, size: 48),
                    title: Text(recipe.title),
                    subtitle: Text('Совпадение: $matchPercent%'),
                    trailing: Icon(
                      matchPercent >= 100 ? Icons.check_circle : Icons.warning,
                      color: matchPercent >= 100 ? Colors.green : Colors.orange,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RecipeDetailScreen(recipe: recipe),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
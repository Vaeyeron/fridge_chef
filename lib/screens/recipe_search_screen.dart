// lib/screens/recipe_search_screen.dart

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/recipe.dart';
import '../services/recipe_service.dart';
import '../services/product_service.dart';
import '../utils/ingredient_normalizer.dart';
import 'recipe_detail_screen.dart';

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

  // ✅ Полный набор: свои + всегда есть
  List<String> get _userIngredientsWithAlwaysAvailable {
    final userNormalized = ProductService.products.map((p) => p.normalizedType).toList();
    return [
      ...userNormalized,
      ...RecipeService.alwaysAvailableIngredients,
    ];
  }

  List<Recipe> get _filteredAndSortedRecipes {
    final recipes = RecipeService.findMatchingRecipes(
      userIngredients: _userIngredientsWithAlwaysAvailable,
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

  @override
  Widget build(BuildContext context) {
    final categories = ['Все категории', ...RecipeService.categories];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Рецепты'),
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {});
            },
            tooltip: 'Обновить поиск',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: 'Поиск по названию рецепта...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value.toLowerCase();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Минимум совпадений: ${(_matchRatio * 100).toInt()}%'),
                        Slider(
                          value: _matchRatio,
                          min: 0.1,
                          max: 1.0,
                          label: '${(_matchRatio * 100).toInt()}%',
                          onChanged: (value) {
                            setState(() {
                              _matchRatio = value;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: _selectedCategory,
                      items: categories.map((category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                      isExpanded: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _buildRecipeList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeList() {
    final recipes = _filteredAndSortedRecipes;
    if (recipes.isEmpty) {
      return const Center(
        child: Text('Нет подходящих рецептов', style: TextStyle(fontSize: 18, color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: recipes.length,
      itemBuilder: (context, index) {
        final recipe = recipes[index];
        return _buildRecipeCard(recipe);
      },
    );
  }

  Widget _buildRecipeCard(Recipe recipe) {
    final availableSet = _userIngredientsWithAlwaysAvailable.toSet();
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        title: Text(recipe.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Совпадений: ${_calculateMatchPercentage(recipe)}%'),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: recipe.ingredients.take(3).map((ing) {
                final normalized = IngredientNormalizer.normalize(ing);
                final isAvailable = availableSet.contains(normalized);
                return Chip(
                  label: Text(ing),
                  backgroundColor: isAvailable ? Colors.green[100] : Colors.red[100],
                  labelStyle: TextStyle(
                    color: isAvailable ? Colors.green[900] : Colors.red[900],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.share, color: Colors.blue),
              onPressed: () => _shareRecipe(recipe),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
                );
              },
            ),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
          );
        },
      ),
    );
  }

  int _calculateMatchPercentage(Recipe recipe) {
    final userSet = _userIngredientsWithAlwaysAvailable.toSet();
    final recipeNames = recipe.detailedIngredients != null
        ? recipe.detailedIngredients!.map((d) => d.name).toList()
        : recipe.ingredients;
    final recipeNormalized = recipeNames
        .map((ing) => IngredientNormalizer.normalize(ing))
        .toSet();

    final matches = recipeNormalized.intersection(userSet).length;
    return (matches / recipeNormalized.length * 100).round();
  }

  void _shareRecipe(Recipe recipe) {
    final text = '''
${recipe.title}

Ингредиенты:
${recipe.detailedIngredients != null
        ? recipe.detailedIngredients!.map((d) => '• ${d.name} — ${d.amount} ${d.unit}').join('\n')
        : recipe.ingredients.map((ing) => '• $ing').join('\n')}

Инструкция:
${recipe.instructions}
''';
    Share.share(text);
  }
}
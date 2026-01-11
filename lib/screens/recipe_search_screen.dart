// lib/screens/recipe_search_screen.dart

import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import '../models/product.dart';
import '../models/recipe.dart';
import '../services/product_service.dart';
import '../services/recipe_service.dart';
import 'recipe_detail_screen.dart';

class RecipeSearchScreen extends StatefulWidget {
  final String initialCategory;
  final String initialSearchQuery;

  const RecipeSearchScreen({
    super.key,
    this.initialCategory = 'Все категории',
    this.initialSearchQuery = '',
  });

  @override
  State<RecipeSearchScreen> createState() => _RecipeSearchScreenState();
}

class _RecipeSearchScreenState extends State<RecipeSearchScreen> {
  late TextEditingController _searchController;
  late String _searchQuery;
  late String _selectedCategory;
  late String _selectedDifficulty;
  late String _selectedCuisine;
  late RangeValues _calorieRange;
  bool _showAllRecipes = false;

  // Копии для отмены изменений в модалке
  late String _tempCategory;
  late String _tempDifficulty;
  late String _tempCuisine;
  late RangeValues _tempCalorieRange;

  List<String> get categories => ['Все категории', ...RecipeService.categories];
  List<String> get difficulties => ['Любая', 'легко', 'средне', 'сложно'];
  List<String> get cuisines => ['Любая', ...RecipeService.cuisines];

  void _refreshRecipes() {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _searchQuery = widget.initialSearchQuery;
    _selectedCategory = 'Все категории';
    _selectedDifficulty = 'Любая';
    _selectedCuisine = 'Любая';
    _calorieRange = const RangeValues(0, 1000);
    _searchController = TextEditingController(text: _searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Recipe> get _filteredAndSortedRecipes {
    List<Recipe> recipes = _showAllRecipes ? RecipeService.recipes : _getAvailableRecipes();

    if (_searchQuery.isNotEmpty) {
      recipes = recipes.where((r) => r.title.toLowerCase().contains(_searchQuery)).toList();
    }
    if (_selectedCategory != 'Все категории') {
      recipes = recipes.where((r) => r.category == _selectedCategory).toList();
    }
    if (_selectedDifficulty != 'Любая') {
      recipes = recipes.where((r) => r.difficulty == _selectedDifficulty).toList();
    }
    if (_selectedCuisine != 'Любая') {
      recipes = recipes.where((r) => r.cuisine == _selectedCuisine).toList();
    }
    recipes = recipes.where((r) {
      if (r.calories == null) return true;
      return r.calories! >= _calorieRange.start && r.calories! <= _calorieRange.end;
    }).toList();

    return recipes;
  }

  List<Recipe> _getAvailableRecipes() {
    final now = DateTime.now();
    final activeProducts = ProductService.products
        .where((p) => p.expiryDate == null || !p.expiryDate!.isBefore(now))
        .toList();

    // Только рецепты, где хватает ВСЕХ ингредиентов
    return RecipeService.recipes.where((recipe) {
      final missing = RecipeService.getMissingIngredients(recipe, activeProducts);
      return missing.isEmpty;
    }).toList();
  }

  bool _canCookRecipe(Recipe recipe) {
    final now = DateTime.now();
    final activeProducts = ProductService.products
        .where((p) => p.expiryDate == null || !p.expiryDate!.isBefore(now))
        .toList();
    final missing = RecipeService.getMissingIngredients(recipe, activeProducts);
    return missing.isEmpty;
  }

  void _openFilters() {
    // Инициализация временных значений
    _tempCategory = _selectedCategory;
    _tempDifficulty = _selectedDifficulty;
    _tempCuisine = _selectedCuisine;
    _tempCalorieRange = _calorieRange;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Фильтры', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),

              // Категория
              DropdownButtonFormField<String>(
                value: _tempCategory,
                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (value) => setState(() => _tempCategory = value!),
                decoration: const InputDecoration(labelText: 'Категория'),
              ),
              const SizedBox(height: 12),

              // Сложность
              DropdownButtonFormField<String>(
                value: _tempDifficulty,
                items: difficulties.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (value) => setState(() => _tempDifficulty = value!),
                decoration: const InputDecoration(labelText: 'Сложность'),
              ),
              const SizedBox(height: 12),

              // Кухня
              DropdownButtonFormField<String>(
                value: _tempCuisine,
                items: cuisines.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (value) => setState(() => _tempCuisine = value!),
                decoration: const InputDecoration(labelText: 'Кухня'),
              ),
              const SizedBox(height: 12),

              // Калории
              const Text('Калории (на всё блюдо)', style: TextStyle(fontWeight: FontWeight.w500)),
              RangeSlider(
                values: _tempCalorieRange,
                min: 0,
                max: 2000,
                divisions: 20,
                labels: RangeLabels(
                  _tempCalorieRange.start.round().toString(),
                  _tempCalorieRange.end.round().toString(),
                ),
                onChanged: (RangeValues values) {
                  setState(() {
                    _tempCalorieRange = values;
                  });
                },
              ),
              const SizedBox(height: 24),

              // Кнопки
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context); // Отмена
                      },
                      child: const Text('Отмена'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        // Применить изменения
                        setState(() {
                          _selectedCategory = _tempCategory;
                          _selectedDifficulty = _tempDifficulty;
                          _selectedCuisine = _tempCuisine;
                          _calorieRange = _tempCalorieRange;
                        });
                        Navigator.pop(context);
                      },
                      child: const Text('Применить'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Рецепты'),
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.white),
            onPressed: _openFilters,
            tooltip: 'Фильтры',
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _refreshRecipes,
            tooltip: 'Обновить список',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight + 60),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Поиск по названию...',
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(value: 'available', label: Text('Доступные')),
                    ButtonSegment<String>(value: 'all', label: Text('Все')),
                  ],
                  selected: {_showAllRecipes ? 'all' : 'available'},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      _showAllRecipes = newSelection.first == 'all';
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: _filteredAndSortedRecipes.isEmpty
          ? const Center(child: Text('Рецепты не найдены'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _filteredAndSortedRecipes.length,
              itemBuilder: (context, index) {
                final recipe = _filteredAndSortedRecipes[index];
                final canCook = _canCookRecipe(recipe);

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: recipe.imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/${recipe.imageUrl!}',
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.restaurant_menu, size: 48),
                            ),
                          )
                        : const Icon(Icons.restaurant_menu, size: 48),
                    title: Text(recipe.title),
                    subtitle: _buildSubtitle(recipe, canCook),
                    trailing: Icon(
                      canCook ? Icons.check_circle : Icons.warning,
                      color: canCook ? Colors.green : Colors.orange,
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
    );
  }

  Widget _buildSubtitle(Recipe recipe, bool canCook) {
    final parts = <String>[];

    if (recipe.category != null) parts.add(recipe.category!);
    if (recipe.cuisine != null) parts.add(recipe.cuisine!);
    if (recipe.calories != null) parts.add('${recipe.calories} ккал');

    if (_showAllRecipes) {
      parts.add(canCook ? '✅ Можно' : '❌ Нельзя');
    } else {
      parts.add('Совпадение: ${_calculateMatchPercentage(recipe)}%');
    }

    return Text(parts.join(' • '));
  }

  int _calculateMatchPercentage(Recipe recipe) {
    final now = DateTime.now();
    final activeProducts = ProductService.products
        .where((p) => p.expiryDate == null || !p.expiryDate!.isBefore(now))
        .toList();

    final recipeIngredients = recipe.detailedIngredients ?? 
        recipe.ingredients.map((name) => IngredientDetail(name: name, amount: 1, unit: 'шт', preparation: '')).toList();

    int matched = 0;
    for (final required in recipeIngredients) {
      final normalizedReq = RecipeService.normalizeIngredient(required.name);
      if (RecipeService.alwaysAvailableTypes.contains(normalizedReq)) {
        matched++;
        continue;
      }

      final found = activeProducts.firstWhereOrNull(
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
}
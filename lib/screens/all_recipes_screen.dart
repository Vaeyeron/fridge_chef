// lib/screens/all_recipes_screen.dart

import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../services/recipe_service.dart';
import 'recipe_detail_screen.dart';
import 'recipe_search_screen.dart';

class AllRecipesScreen extends StatefulWidget {
  final String initialCategory;
  final String initialSearchQuery;

  const AllRecipesScreen({
    super.key,
    this.initialCategory = 'Все категории',
    this.initialSearchQuery = '',
  });

  @override
  State<AllRecipesScreen> createState() => _AllRecipesScreenState();
}

class _AllRecipesScreenState extends State<AllRecipesScreen> {
  late TextEditingController _searchController;
  late String _searchQuery;
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _searchQuery = widget.initialSearchQuery;
    _selectedCategory = widget.initialCategory;
    _searchController = TextEditingController(text: _searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Recipe> get _filteredRecipes {
    List<Recipe> recipes = RecipeService.recipes;

    // Фильтр по категории
    if (_selectedCategory != 'Все категории') {
      recipes = recipes.where((r) => r.category == _selectedCategory).toList();
    }

    // Поиск по названию
    if (_searchQuery.isNotEmpty) {
      recipes = recipes.where((recipe) {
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
        title: const Text('Все рецепты'),
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: const Icon(Icons.kitchen, color: Colors.white),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => RecipeSearchScreen(
                    initialCategory: _selectedCategory,
                    initialSearchQuery: _searchQuery,
                  ),
                ),
              );
            },
            tooltip: 'Доступные рецепты',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight + 80),
          child: Column(
            children: [
              // Поиск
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
              // Фильтр по категории — ЕДИНСТВЕННЫЙ
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
            ],
          ),
        ),
      ),
      body: _filteredRecipes.isEmpty
          ? const Center(child: Text('Рецепты не найдены'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _filteredRecipes.length,
              itemBuilder: (context, index) {
                final recipe = _filteredRecipes[index];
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
                    subtitle: Text(recipe.category ?? 'Без категории'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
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
}
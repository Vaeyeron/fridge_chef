// lib/screens/recipe_search_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeSearchScreen extends StatefulWidget {
  final String initialSearchQuery;

  const RecipeSearchScreen({
    super.key,
    this.initialSearchQuery = '',
  });

  @override
  State<RecipeSearchScreen> createState() => _RecipeSearchScreenState();
}

class _RecipeSearchScreenState extends State<RecipeSearchScreen> {
  List<Map<String, dynamic>> _recipes = [];
  String searchQuery = '';
  bool _isSearching = false;
  String _selectedCategory = 'Все категории';
  String _selectedDifficulty = 'Любая';
  String _selectedCuisine = 'Любая';
  RangeValues _calorieRange = const RangeValues(0, 1000);
  bool _showFilters = false;

  // Списки для фильтров
  final List<String> _categories = [
    'Все категории',
    'Завтрак',
    'Обед',
    'Ужин',
    'Десерт',
    'Супы',
    'Салаты',
    'Выпечка',
  ];

  final List<String> _difficulties = [
    'Любая',
    'Легко',
    'Средне',
    'Сложно',
  ];

  final List<String> _cuisines = [
    'Любая',
    'Русская',
    'Итальянская',
    'Французская',
    'Китайская',
    'Японская',
    'Мексиканская',
    'Индийская',
  ];

  bool get _hasActiveFilters {
    return _selectedCategory != 'Все категории' ||
        _selectedDifficulty != 'Любая' ||
        _selectedCuisine != 'Любая' ||
        _calorieRange.start > 0 ||
        _calorieRange.end < 1000;
  }

  @override
  void initState() {
    super.initState();
    searchQuery = widget.initialSearchQuery;
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    try {
      // Загружаем рецепты из Firestore
      final snapshot = await FirebaseFirestore.instance
          .collection('recipes')
          .get();

      final List<Map<String, dynamic>> recipes = [];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        recipes.add(data);
      }

      setState(() {
        _recipes = recipes;
      });
    } catch (e) {
      print('Ошибка загрузки рецептов: $e');
      // Для теста добавляем заглушки
      setState(() {
        _recipes = [
          {
            'id': '1',
            'name': 'Омлет классический',
            'category': 'Завтрак',
            'difficulty': 'Легко',
            'cuisine': 'Русская',
            'calories': 250,
            'ingredients': [
              {'name': 'яйца', 'amount': 2, 'unit': 'шт'},
              {'name': 'молоко', 'amount': 50, 'unit': 'мл'},
              {'name': 'соль', 'amount': 1, 'unit': 'щепотка'},
            ],
          },
          {
            'id': '2',
            'name': 'Борщ',
            'category': 'Супы',
            'difficulty': 'Средне',
            'cuisine': 'Русская',
            'calories': 350,
            'ingredients': [
              {'name': 'свекла', 'amount': 200, 'unit': 'г'},
              {'name': 'капуста', 'amount': 150, 'unit': 'г'},
              {'name': 'мясо', 'amount': 300, 'unit': 'г'},
            ],
          },
        ];
      });
    }
  }

  List<Map<String, dynamic>> _filterRecipes() {
    List<Map<String, dynamic>> filtered = _recipes;

    // Фильтр поиска
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((recipe) {
        final name = recipe['title'] as String? ?? '';
        return name.toLowerCase().contains(searchQuery.toLowerCase());
      }).toList();
    }

    // Фильтр категории
    if (_selectedCategory != 'Все категории') {
      filtered = filtered.where((recipe) {
        final category = recipe['category'] as String? ?? '';
        return category == _selectedCategory;
      }).toList();
    }

    // Фильтр сложности
    if (_selectedDifficulty != 'Любая') {
      filtered = filtered.where((recipe) {
        final difficulty = recipe['difficulty'] as String? ?? '';
        return difficulty == _selectedDifficulty;
      }).toList();
    }

    // Фильтр кухни
    if (_selectedCuisine != 'Любая') {
      filtered = filtered.where((recipe) {
        final cuisine = recipe['cuisine'] as String? ?? '';
        return cuisine == _selectedCuisine;
      }).toList();
    }

    // Фильтр калорий
    filtered = filtered.where((recipe) {
      final calories = recipe['calories'] as int? ?? 0;
      return calories >= _calorieRange.start && calories <= _calorieRange.end;
    }).toList();

    return filtered;
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = 'Все категории';
      _selectedDifficulty = 'Любая';
      _selectedCuisine = 'Любая';
      _calorieRange = const RangeValues(0, 1000);
      _showFilters = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredRecipes = _filterRecipes();

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Поиск рецептов...',
                  border: InputBorder.none,
                ),
                style: const TextStyle(color: Colors.white),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
              )
            : const Text('Поиск рецептов'),
        actions: [
          if (!_isSearching)
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                setState(() {
                  _isSearching = true;
                });
              },
            ),
          if (_isSearching)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isSearching = false;
                  searchQuery = '';
                });
              },
            ),
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.filter_list),
                if (_hasActiveFilters)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () {
              setState(() {
                _showFilters = !_showFilters;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Панель фильтров
          if (_showFilters)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.orange.withOpacity(0.1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Фильтры',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Очистить всё'),
                      ),
                    ],
                  ),
                  // Категория
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    items: _categories.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value!;
                      });
                    },
                    decoration: const InputDecoration(labelText: 'Категория'),
                  ),
                  // Сложность
                  DropdownButtonFormField<String>(
                    value: _selectedDifficulty,
                    items: _difficulties.map((difficulty) {
                      return DropdownMenuItem(
                        value: difficulty,
                        child: Text(difficulty),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedDifficulty = value!;
                      });
                    },
                    decoration: const InputDecoration(labelText: 'Сложность'),
                  ),
                  // Кухня
                  DropdownButtonFormField<String>(
                    value: _selectedCuisine,
                    items: _cuisines.map((cuisine) {
                      return DropdownMenuItem(
                        value: cuisine,
                        child: Text(cuisine),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCuisine = value!;
                      });
                    },
                    decoration: const InputDecoration(labelText: 'Кухня'),
                  ),
                  // Калории
                  Text('Калории: ${_calorieRange.start.toInt()} - ${_calorieRange.end.toInt()}'),
                  RangeSlider(
                    values: _calorieRange,
                    min: 0,
                    max: 1000,
                    divisions: 100,
                    labels: RangeLabels(
                      _calorieRange.start.toInt().toString(),
                      _calorieRange.end.toInt().toString(),
                    ),
                    onChanged: (values) {
                      setState(() {
                        _calorieRange = values;
                      });
                    },
                  ),
                ],
              ),
            ),
          // Список рецептов
          Expanded(
            child: filteredRecipes.isEmpty
                ? const Center(child: Text('Рецепты не найдены'))
                : ListView.builder(
                    itemCount: filteredRecipes.length,
                    itemBuilder: (context, index) {
                      final recipe = filteredRecipes[index];
                      return ListTile(
                        title: Text(recipe['title'] ?? 'Без названия'),
                        subtitle: Text(
                          '${recipe['category'] ?? ''} • ${recipe['calories'] ?? 0} ккал',
                        ),
                        onTap: () {
                          // TODO: Открыть детали рецепта
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
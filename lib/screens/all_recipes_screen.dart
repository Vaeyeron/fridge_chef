import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'recipe_detail_screen.dart';

class AllRecipesScreen extends StatefulWidget {
  const AllRecipesScreen({super.key});

  @override
  State<AllRecipesScreen> createState() => _AllRecipesScreenState();
}

class _AllRecipesScreenState extends State<AllRecipesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showFilters = false;
  
  // Фильтры (применяются только к "Доступным рецептам")
  String _selectedCategory = 'Все категории';
  String _selectedDifficulty = 'Любая';
  String _selectedCuisine = 'Любая';
  RangeValues _calorieRange = const RangeValues(0, 1000);

  // Списки для фильтров (строчные буквы как в JSON)
  final List<String> _categories = [
    'Все категории',
    'завтрак',
    'основное',
    'десерт',
    'супы',
    'салаты',
    'выпечка',
  ];

  final List<String> _difficulties = [
    'Любая',
    'легко',
    'средне',
    'сложно',
  ];

  final List<String> _cuisines = [
    'Любая',
    'французская',
    'европейская',
    'итальянская',
    'греческая',
    'русская',
  ];

  bool get _hasActiveFilters {
    return _selectedCategory != 'Все категории' ||
        _selectedDifficulty != 'Любая' ||
        _selectedCuisine != 'Любая' ||
        _calorieRange.start > 0 ||
        _calorieRange.end < 1000;
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = 'Все категории';
      _selectedDifficulty = 'Любая';
      _selectedCuisine = 'Любая';
      _calorieRange = const RangeValues(0, 1000);
      _searchController.clear();
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Не авторизован')));
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Рецепты'),
          backgroundColor: Colors.orange,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Доступные'),
              Tab(text: 'Все рецепты'),
            ],
          ),
          actions: [
            // Фильтры только для активной вкладки "Доступные"
            Builder(
              builder: (context) {
                final tabController = DefaultTabController.of(context);
                final isAvailableTab = tabController?.index == 0;
                
                if (!isAvailableTab) return const SizedBox();
                
                return Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.filter_list, color: Colors.white),
                      onPressed: () => setState(() => _showFilters = !_showFilters),
                    ),
                    if (_hasActiveFilters)
                      Positioned(
                        top: 4,
                        right: 4,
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
                );
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // Панель поиска (общая для обеих вкладок)
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Поиск рецептов...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.green.shade400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.green.shade600, width: 2),
                  ),
                ),
                onChanged: (value) => setState(() => _searchQuery = value.toLowerCase().trim()),
              ),
            ),

            // Панель фильтров (только для "Доступных")
            Builder(
              builder: (context) {
                final tabController = DefaultTabController.of(context);
                final isAvailableTab = tabController?.index == 0;
                
                if (!isAvailableTab || !_showFilters) return const SizedBox();
                
                return Container(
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
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          TextButton(
                            onPressed: _clearFilters,
                            child: const Text('Очистить всё', style: TextStyle(color: Colors.orange)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      // Категория
                      _buildFilterDropdown(
                        'Категория',
                        _selectedCategory,
                        _categories,
                        (value) => setState(() => _selectedCategory = value),
                      ),
                      const SizedBox(height: 12),
                      
                      // Сложность
                      _buildFilterDropdown(
                        'Сложность',
                        _selectedDifficulty,
                        _difficulties,
                        (value) => setState(() => _selectedDifficulty = value),
                      ),
                      const SizedBox(height: 12),
                      
                      // Кухня
                      _buildFilterDropdown(
                        'Кухня',
                        _selectedCuisine,
                        _cuisines,
                        (value) => setState(() => _selectedCuisine = value),
                      ),
                      const SizedBox(height: 12),
                      
                      // Калории
                      Text('Калории: ${_calorieRange.start.toInt()} - ${_calorieRange.end.toInt()} ккал'),
                      RangeSlider(
                        values: _calorieRange,
                        min: 0,
                        max: 1000,
                        divisions: 100,
                        labels: RangeLabels(
                          _calorieRange.start.toInt().toString(),
                          _calorieRange.end.toInt().toString(),
                        ),
                        onChanged: (values) => setState(() => _calorieRange = values),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Содержимое табов
            Expanded(
              child: TabBarView(
                children: [
                  _buildAvailableRecipesTab(user.uid), // ← Доступные рецепты
                  _buildAllRecipesTab(),               // ← Все рецепты
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableRecipesTab(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('recipes').snapshots(),
      builder: (context, recipesSnapshot) {
        if (recipesSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!recipesSnapshot.hasData || recipesSnapshot.data!.docs.isEmpty) {
          return const Center(child: Text('Нет рецептов'));
        }

        // Загружаем продукты пользователя
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('products')
              .snapshots(),
          builder: (context, productsSnapshot) {
            if (productsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            // Парсим продукты пользователя (по base_name)
            final userProducts = <String>{};
            if (productsSnapshot.hasData) {
              for (final doc in productsSnapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                final baseName = _getString(data, 'base_name') ?? _getString(data, 'name') ?? '';
                if (baseName.isNotEmpty) {
                  userProducts.add(baseName);
                }
              }
            }

            // Фильтруем рецепты
            final availableRecipes = <QueryDocumentSnapshot>[];
            final allRecipes = recipesSnapshot.data!.docs;

            for (final recipeDoc in allRecipes) {
              final recipeData = recipeDoc.data() as Map<String, dynamic>;
              final detailedIngredients = recipeData['detailed_ingredients'];
              
              bool hasAllIngredients = true;
              
              if (detailedIngredients is List) {
                for (var item in detailedIngredients) {
                  if (item is Map<String, dynamic>) {
                    final ingredientName = _getString(item, 'name') ?? '';
                    if (ingredientName.isEmpty) continue;
                    
                    // Проверяем "всегда доступные"
                    if (_isAlwaysAvailable(ingredientName)) {
                      continue;
                    }
                    
                    // Проверяем наличие у пользователя
                    if (!userProducts.contains(ingredientName)) {
                      hasAllIngredients = false;
                      break;
                    }
                  }
                }
              }
              
              if (hasAllIngredients) {
                availableRecipes.add(recipeDoc);
              }
            }
            
            final filteredRecipes = _filterRecipes(availableRecipes);
            
            if (filteredRecipes.isEmpty) {
              return const Center(child: Text('Нет доступных рецептов'));
            }
            
            return _buildRecipesGrid(filteredRecipes);
          },
        );
      },
    );
  }

  // Метод для проверки "всегда доступных" ингредиентов
  bool _isAlwaysAvailable(String ingredientName) {
    final normalized = ingredientName.toLowerCase().trim();
    return _alwaysAvailableIngredients.contains(normalized);
  }

  // Список "всегда доступных" ингредиентов (добавьте в начало класса)
  static const Set<String> _alwaysAvailableIngredients = {
    'вода', 'соль', 'сахар', 'масло растительное', 'растительное масло',
    'масло сливочное', 'сливочное масло', 'уксус', 'черный перец',
    'перец черный', 'перец', 'масло', 'ванильный сахар', 'сода', 'разрыхлитель'
  };

  Widget _buildAllRecipesTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('recipes').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('Нет рецептов'));
        }
        
        final recipes = snapshot.data!.docs;
        final filteredRecipes = _filterAllRecipes(recipes);
        
        if (filteredRecipes.isEmpty) {
          return const Center(child: Text('Рецепты не найдены'));
        }
        
        return _buildRecipesGrid(filteredRecipes);
      },
    );
  }

  Widget _buildRecipesGrid(List<QueryDocumentSnapshot> recipes) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 300,
        childAspectRatio: 0.85,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: recipes.length,
      itemBuilder: (context, i) {
        final doc = recipes[i];
        final data = doc.data() as Map<String, dynamic>;
        
        final title = _getString(data, 'title') ?? 'Без названия';
        final category = _getString(data, 'category');
        final calories = _getInt(data, 'calories') ?? 0;
        final totalTime = _getInt(data, 'total_time_min') ?? 0;
        
        return _RecipeCard(
          title: title,
          category: category,
          calories: calories,
          totalTime: totalTime,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RecipeDetailScreen(document: doc),
              ),
            );
          },
        );
      },
    );
  }

  // Фильтрация для доступных рецептов
  List<QueryDocumentSnapshot> _filterRecipes(List<QueryDocumentSnapshot> recipes) {
    return recipes.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      
      // === ПОИСК ===
      final title = (_getString(data, 'title') ?? '').toLowerCase();
      if (_searchQuery.isNotEmpty && !title.contains(_searchQuery)) {
        return false;
      }
      
      // === КАТЕГОРИЯ ===
      if (_selectedCategory != 'Все категории') {
        final recipeCategory = _getString(data, 'category') ?? '';
        if (recipeCategory != _selectedCategory) {
          return false;
        }
      }
      
      // === СЛОЖНОСТЬ ===
      if (_selectedDifficulty != 'Любая') {
        final recipeDifficulty = _getString(data, 'difficulty') ?? '';
        if (recipeDifficulty != _selectedDifficulty) {
          return false;
        }
      }
      
      // === КУХНЯ ===
      if (_selectedCuisine != 'Любая') {
        final recipeCuisine = _getString(data, 'cuisine') ?? '';
        if (recipeCuisine != _selectedCuisine) {
          return false;
        }
      }
      
      // === КАЛОРИИ ===
      final recipeCalories = _getInt(data, 'calories') ?? 0;
      if (recipeCalories < _calorieRange.start || recipeCalories > _calorieRange.end) {
        return false;
      }
      
      return true;
    }).toList();
  }

  // Фильтрация для всех рецептов (без проверки ингредиентов)
  List<QueryDocumentSnapshot> _filterAllRecipes(List<QueryDocumentSnapshot> recipes) {
    return recipes.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      
      // === ПОИСК ===
      final title = (_getString(data, 'title') ?? '').toLowerCase();
      if (_searchQuery.isNotEmpty && !title.contains(_searchQuery)) {
        return false;
      }
      
      return true;
    }).toList();
  }

  List<String> _parseIngredients(dynamic ingredientsData) {
    final List<String> result = [];
    if (ingredientsData is List) {
      for (var item in ingredientsData) {
        if (item is Map<String, dynamic>) {
          final name = item['name'] as String?;
          if (name != null) result.add(name);
        } else if (item is String) {
          result.add(item);
        }
      }
    }
    return result;
  }

  Widget _buildFilterDropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
      onChanged: (value) {
        if (value != null) {
          onChanged(value);
        }
      },
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  String? _getString(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is String ? value : null;
  }
  
  int? _getInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is int) return value;
    if (value is double) return value.toInt();
    return null;
  }
}

// Компонент карточки рецепта
class _RecipeCard extends StatelessWidget {
  final String title;
  final String? category;
  final int calories;
  final int totalTime;
  final VoidCallback onTap;

  const _RecipeCard({
    required this.title,
    this.category,
    this.calories = 0,
    required this.totalTime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final categoryStr = category ?? '';

    return Card(
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (categoryStr.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: Colors.orange.withOpacity(0.2),
                child: Text(
                  categoryStr,
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _InfoChip('$totalTime мин', Icons.access_time),
                  if (calories > 0) _InfoChip('$calories ккал', Icons.whatshot),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String text;
  final IconData icon;

  const _InfoChip(this.text, this.icon);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
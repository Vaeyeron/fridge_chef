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
  
  // Фильтры
  String _selectedCategory = 'Все категории';
  String _selectedDifficulty = 'Любая';
  String _selectedCuisine = 'Любая';
  RangeValues _calorieRange = const RangeValues(0, 1000);

  // Списки для фильтров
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

  // "Всегда доступные" ингредиенты
  static const Set<String> _alwaysAvailableIngredients = {
    'вода', 'соль', 'сахар', 'масло растительное', 'растительное масло',
    'масло сливочное', 'сливочное масло', 'уксус', 'черный перец',
    'перец черный', 'перец', 'масло', 'ванильный сахар', 'сода', 'разрыхлитель'
  };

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

  // НОВЫЙ МЕТОД: проверка просроченности
  bool _isExpired(Timestamp? expiryTimestamp) {
    if (expiryTimestamp == null) return false;
    return expiryTimestamp.toDate().isBefore(DateTime.now());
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
          foregroundColor: Colors.white,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Доступные'),
              Tab(text: 'Все рецепты'),
            ],
          ),
          actions: [
            Stack(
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
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Поиск рецептов...',
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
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
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        TextButton(
                          onPressed: _clearFilters,
                          child: const Text('Очистить всё', style: TextStyle(color: Colors.orange)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    _buildFilterDropdown(
                      'Категория',
                      _selectedCategory,
                      _categories,
                      (value) => setState(() => _selectedCategory = value),
                    ),
                    const SizedBox(height: 12),
                    
                    _buildFilterDropdown(
                      'Сложность',
                      _selectedDifficulty,
                      _difficulties,
                      (value) => setState(() => _selectedDifficulty = value),
                    ),
                    const SizedBox(height: 12),
                    
                    _buildFilterDropdown(
                      'Кухня',
                      _selectedCuisine,
                      _cuisines,
                      (value) => setState(() => _selectedCuisine = value),
                    ),
                    const SizedBox(height: 12),
                    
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
              ),

            Expanded(
              child: TabBarView(
                children: [
                  _buildAvailableRecipesTab(user.uid),
                  _buildAllRecipesTab(),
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

            // ИЗМЕНЕНО: используем List<ProductItem>
            final userProducts = <String, List<ProductItem>>{};
            if (productsSnapshot.hasData) {
              for (final doc in productsSnapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                final baseName = _getString(data, 'base_name') ?? _getString(data, 'name') ?? '';
                final amount = (_getDouble(data, 'amount') ?? 0.0);
                final unit = _getString(data, 'unit') ?? 'шт';
                final expiryDate = data['expiry_date'] as Timestamp?; // ← ДОБАВЛЕНО
                
                if (baseName.isNotEmpty) {
                  userProducts.putIfAbsent(baseName, () => []).add(ProductItem(
                    fullName: _getString(data, 'full_name') ?? baseName,
                    baseName: baseName,
                    amount: amount,
                    unit: unit,
                    expiryDate: expiryDate, // ← ДОБАВЛЕНО
                  ));
                }
              }
            }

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
                    final requiredAmount = _getDouble(item, 'amount') ?? 1.0;
                    final requiredUnit = _getString(item, 'unit') ?? 'шт';
                    
                    if (ingredientName.isEmpty) continue;
                    
                    if (_isAlwaysAvailable(ingredientName)) {
                      continue;
                    }
                    
                    // СУММИРУЕМ ВСЕ НЕПРОСРОЧЕННЫЕ ПРОДУКТЫ
                    final availableProducts = userProducts[ingredientName]?.where((p) => !_isExpired(p.expiryDate)).toList() ?? [];
                    final totalAvailableInBase = availableProducts.fold(0.0, (sum, p) => sum + _convertToBaseUnit(p.amount, p.unit));
                    final requiredInBase = _convertToBaseUnit(requiredAmount, requiredUnit);
                    
                    if (totalAvailableInBase < requiredInBase) {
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
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      itemCount: recipes.length,
      itemBuilder: (context, i) {
        final doc = recipes[i];
        final data = doc.data() as Map<String, dynamic>;
        
        final title = _getString(data, 'title') ?? 'Без названия';
        final category = _getString(data, 'category');
        final calories = _getInt(data, 'calories') ?? 0;
        final totalTime = _getInt(data, 'total_time_min') ?? 0;
        final imageUrl = _getString(data, 'image_url');
        
        return _RecipeCard(
          title: title,
          category: category,
          calories: calories,
          totalTime: totalTime,
          imageUrl: imageUrl,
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

  List<QueryDocumentSnapshot> _filterRecipes(List<QueryDocumentSnapshot> recipes) {
    return recipes.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      
      final title = (_getString(data, 'title') ?? '').toLowerCase();
      if (_searchQuery.isNotEmpty && !title.contains(_searchQuery)) {
        return false;
      }
      
      if (_selectedCategory != 'Все категории') {
        final recipeCategory = _getString(data, 'category') ?? '';
        if (recipeCategory != _selectedCategory) {
          return false;
        }
      }
      
      if (_selectedDifficulty != 'Любая') {
        final recipeDifficulty = _getString(data, 'difficulty') ?? '';
        if (recipeDifficulty != _selectedDifficulty) {
          return false;
        }
      }
      
      if (_selectedCuisine != 'Любая') {
        final recipeCuisine = _getString(data, 'cuisine') ?? '';
        if (recipeCuisine != _selectedCuisine) {
          return false;
        }
      }
      
      final recipeCalories = _getInt(data, 'calories') ?? 0;
      if (recipeCalories < _calorieRange.start || recipeCalories > _calorieRange.end) {
        return false;
      }
      
      return true;
    }).toList();
  }

  List<QueryDocumentSnapshot> _filterAllRecipes(List<QueryDocumentSnapshot> recipes) {
    return recipes.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      
      final title = (_getString(data, 'title') ?? '').toLowerCase();
      if (_searchQuery.isNotEmpty && !title.contains(_searchQuery)) {
        return false;
      }
      
      return true;
    }).toList();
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
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      final num = double.tryParse(value);
      return num?.toInt();
    }
    return null;
  }
  
  double? _getDouble(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  bool _isAlwaysAvailable(String ingredientName) {
    final normalized = ingredientName.toLowerCase().trim();
    return _alwaysAvailableIngredients.contains(normalized);
  }

  double _convertToBaseUnit(double amount, String unit) {
    switch (unit.toLowerCase()) {
      case 'кг': return amount * 1000;
      case 'г': return amount;
      case 'л': return amount * 1000;
      case 'мл': return amount;
      default: return amount;
    }
  }
}

// ГОРИЗОНТАЛЬНАЯ МИНИ-КАРТОЧКА (БЕЗ ОШИБОК)
class _RecipeCard extends StatelessWidget {
  final String title;
  final String? category;
  final int calories;
  final int totalTime;
  final String? imageUrl;
  final VoidCallback onTap;

  const _RecipeCard({
    required this.title,
    this.category,
    this.calories = 0,
    required this.totalTime,
    this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth * 0.95; // 95% ширины экрана

    return SizedBox(
      width: cardWidth,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              // ЛЕВАЯ ЧАСТЬ — ТЕКСТ
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Категория
                      if (category != null && category!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            category!,
                            style: const TextStyle(
                              color: Colors.orange,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),

                      // Название — крупное
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                          color: Colors.black,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),

                      // Время и калории — в строку
                      Row(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.access_time_outlined, size: 16, color: Colors.grey),
                              const SizedBox(width: 6),
                              Text(
                                '$totalTime мин',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          if (calories > 0)
                            Row(
                              children: [
                                Icon(Icons.whatshot_outlined, size: 16, color: Colors.grey),
                                const SizedBox(width: 6),
                                Text(
                                  '$calories ккал',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ПРАВАЯ ЧАСТЬ — ИЗОБРАЖЕНИЕ
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  image: imageUrl != null && imageUrl!.isNotEmpty
                      ? DecorationImage(
                          image: AssetImage('assets/images/$imageUrl'),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: (imageUrl == null || imageUrl!.isEmpty) ? Colors.grey[200] : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ОБНОВЛЁННЫЙ ProductItem
class ProductItem {
  final String fullName;
  final String baseName;
  final double amount;
  final String unit;
  final Timestamp? expiryDate; // ← ДОБАВЛЕНО

  ProductItem({
    required this.fullName,
    required this.baseName,
    required this.amount,
    required this.unit,
    this.expiryDate, // ← ДОБАВЛЕНО
  });
}
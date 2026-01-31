import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'cooking_steps_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  final DocumentSnapshot document;

  const RecipeDetailScreen({super.key, required this.document});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  static const Set<String> _alwaysAvailableIngredients = {
    'вода', 'соль', 'сахар', 'масло растительное', 'растительное масло',
    'масло сливочное', 'сливочное масло', 'уксус', 'черный перец',
    'перец черный', 'перец', 'масло', 'ванильный сахар', 'сода', 'разрыхлитель'
  };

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

    return Scaffold(
      appBar: AppBar(
        title: Text(_getString(widget.document.data() as Map<String, dynamic>, 'title') ?? 'Рецепт'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: () => _shareRecipe(),
            tooltip: 'Поделиться рецептом',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('products')
            .snapshots(),
        builder: (context, productsSnapshot) {
          if (productsSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.orange));
          }

          final userProducts = <String, List<ProductItem>>{}; // ← ИЗМЕНЕНО: список продуктов
          if (productsSnapshot.hasData) {
            for (final doc in productsSnapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              final fullName = _getString(data, 'full_name') ?? '';
              final baseName = _getString(data, 'base_name') ?? fullName;
              final amount = (_getDouble(data, 'amount') ?? 0.0);
              final unit = _getString(data, 'unit') ?? 'шт';
              final expiryDate = data['expiry_date'] as Timestamp?; // ← ДОБАВЛЕНО
              
              if (baseName.isNotEmpty) {
                userProducts.putIfAbsent(baseName, () => []).add(ProductItem(
                  fullName: fullName,
                  baseName: baseName,
                  amount: amount,
                  unit: unit,
                  expiryDate: expiryDate, // ← ДОБАВЛЕНО
                ));
              }
            }
          }

          final recipeData = widget.document.data() as Map<String, dynamic>;
          final title = _getString(recipeData, 'title') ?? 'Без названия';
          final instructions = _getString(recipeData, 'instructions') ?? '';
          final prepTime = _getInt(recipeData, 'prep_time_min') ?? 0;
          final cookTime = _getInt(recipeData, 'cook_time_min') ?? 0;
          final totalTime = _getInt(recipeData, 'total_time_min') ?? (prepTime + cookTime);
          final servings = _getInt(recipeData, 'servings') ?? 1;
          final calories = _getInt(recipeData, 'calories') ?? 0;
          final category = _getString(recipeData, 'category');
          final cuisine = _getString(recipeData, 'cuisine');
          final difficulty = _getString(recipeData, 'difficulty');
          final imageUrl = _getString(recipeData, 'image_url');
          
          final recipeIngredients = _parseDetailedIngredients(recipeData['detailed_ingredients']);
          
          final ingredientStatuses = <IngredientStatus>[];
          bool hasMissing = false;
          
          for (final ing in recipeIngredients) {
            final normalizedName = ing.name.toLowerCase().trim();
            
            if (_alwaysAvailableIngredients.contains(normalizedName)) {
              ingredientStatuses.add(IngredientStatus(
                name: ing.name,
                amount: ing.amount,
                unit: ing.unit,
                isAvailable: true,
                missingDisplay: '',
                hasExpired: false, // ← ДОБАВЛЕНО
              ));
              continue;
            }
            
            // СУММИРУЕМ ВСЕ НЕПРОСРОЧЕННЫЕ ПРОДУКТЫ
            final availableProducts = userProducts[ing.name]?.where((p) => !_isExpired(p.expiryDate)).toList() ?? [];
            final totalAvailableInBase = availableProducts.fold(0.0, (sum, p) => sum + _convertToBaseUnit(p.amount, p.unit));
            final requiredInBase = _convertToBaseUnit(ing.amount, ing.unit);
            
            // Проверяем наличие ПРОСРОЧЕННЫХ продуктов
            final expiredProducts = userProducts[ing.name]?.where((p) => _isExpired(p.expiryDate)).toList() ?? [];
            final hasExpired = expiredProducts.isNotEmpty;
            
            final isAvailable = totalAvailableInBase >= requiredInBase;
            if (!isAvailable) {
              hasMissing = true;
              if (hasExpired && totalAvailableInBase == 0) {
                // Есть только просроченные
                ingredientStatuses.add(IngredientStatus(
                  name: ing.name,
                  amount: ing.amount,
                  unit: ing.unit,
                  isAvailable: false,
                  missingDisplay: 'Просрочен',
                  hasExpired: true, // ← ДОБАВЛЕНО
                ));
              } else {
                // Не хватает даже с учётом всех свежих
                final missingInBase = requiredInBase - totalAvailableInBase;
                final missingDisplay = _formatAmount(missingInBase, ing.unit);
                ingredientStatuses.add(IngredientStatus(
                  name: ing.name,
                  amount: ing.amount,
                  unit: ing.unit,
                  isAvailable: false,
                  missingDisplay: missingDisplay,
                  hasExpired: false, // ← ДОБАВЛЕНО
                ));
              }
            } else {
              ingredientStatuses.add(IngredientStatus(
                name: ing.name,
                amount: ing.amount,
                unit: ing.unit,
                isAvailable: true,
                missingDisplay: '',
                hasExpired: false, // ← ДОБАВЛЕНО
              ));
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imageUrl != null && imageUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/$imageUrl',
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 200,
                          color: Colors.grey[300],
                          child: const Center(child: Icon(Icons.image, size: 48, color: Colors.grey)),
                        );
                      },
                    ),
                  ),
                if (imageUrl != null && imageUrl.isNotEmpty)
                  const SizedBox(height: 16),

                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (prepTime > 0) Chip(label: Text('⏱️ Подготовка: $prepTime мин')),
                    if (cookTime > 0) Chip(label: Text('🔥 Готовка: $cookTime мин')),
                    if (totalTime > 0) Chip(label: Text('⏳ Всего: $totalTime мин')),
                    Chip(label: Text('🍽️ Порций: $servings')),
                    if (calories > 0) Chip(label: Text('🔥 Калории: $calories ккал')),
                    if (category != null) Chip(label: Text('🏷️ $category')),
                    if (cuisine != null) Chip(label: Text('🌍 $cuisine')),
                    if (difficulty != null) Chip(label: Text('💡 $difficulty')),
                  ],
                ),
                const SizedBox(height: 16),

                if (hasMissing)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '❌ Недостаточно ингредиентов',
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...ingredientStatuses.where((s) => !s.isAvailable).map((status) {
                          return Text('• ${status.missingDisplay} ${status.name}');
                        }).toList(),
                      ],
                    ),
                  ),

                if (recipeIngredients.isNotEmpty)
                  _buildSection('Ингредиенты', children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ingredientStatuses.map((status) {
                        final text = '${status.amount.toStringAsFixed(status.amount % 1 == 0 ? 0 : 1)} ${status.unit} ${status.name}';
                        
                        return Chip(
                          label: Text(text),
                          backgroundColor: status.isAvailable 
                              ? Colors.green[100] 
                              : (status.hasExpired ? Colors.orange[100] : Colors.red[100]), // ← ИЗМЕНЕНО
                          labelStyle: TextStyle(
                            color: status.isAvailable 
                                ? Colors.green[900] 
                                : (status.hasExpired ? Colors.orange[900] : Colors.red[900]), // ← ИЗМЕНЕНО
                            fontWeight: FontWeight.w500,
                          ),
                        );
                      }).toList(),
                    ),
                  ])
                else
                  _buildSection('Ингредиенты', children: [
                    const Text('Ингредиенты не указаны'),
                  ]),

                _buildSection('Инструкция', children: [
                  Text(
                    instructions,
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ]),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('products')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox.shrink();
            }

            final userProducts = <String, List<ProductItem>>{}; // ← ИЗМЕНЕНО
            if (snapshot.hasData) {
              for (final doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                final fullName = _getString(data, 'full_name') ?? '';
                final baseName = _getString(data, 'base_name') ?? fullName;
                final amount = (_getDouble(data, 'amount') ?? 0.0);
                final unit = _getString(data, 'unit') ?? 'шт';
                final expiryDate = data['expiry_date'] as Timestamp?; // ← ДОБАВЛЕНО
                
                if (baseName.isNotEmpty) {
                  userProducts.putIfAbsent(baseName, () => []).add(ProductItem(
                    fullName: fullName,
                    baseName: baseName,
                    amount: amount,
                    unit: unit,
                    expiryDate: expiryDate, // ← ДОБАВЛЕНО
                  ));
                }
              }
            }

            final recipeData = widget.document.data() as Map<String, dynamic>;
            final recipeIngredients = _parseDetailedIngredients(recipeData['detailed_ingredients']);
            
            bool canCook = true;
            for (final ing in recipeIngredients) {
              final normalizedName = ing.name.toLowerCase().trim();
              if (_alwaysAvailableIngredients.contains(normalizedName)) continue;
              
              // СУММИРУЕМ ВСЕ НЕПРОСРОЧЕННЫЕ ПРОДУКТЫ
              final availableProducts = userProducts[ing.name]?.where((p) => !_isExpired(p.expiryDate)).toList() ?? [];
              final totalAvailableInBase = availableProducts.fold(0.0, (sum, p) => sum + _convertToBaseUnit(p.amount, p.unit));
              final requiredInBase = _convertToBaseUnit(ing.amount, ing.unit);
              
              if (totalAvailableInBase < requiredInBase) {
                canCook = false;
                break;
              }
            }

            return ElevatedButton(
              onPressed: canCook ? _onCookingPressed : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: canCook ? Colors.orange : Colors.grey,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
              ),
              child: canCook
                  ? const Text('Готовлю!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))
                  : const Text('Недостаточно ингредиентов', style: TextStyle(fontSize: 18)),
            );
          },
        ),
      ),
    );
  }

  List<RecipeIngredient> _parseDetailedIngredients(dynamic ingredientsData) {
    final List<RecipeIngredient> result = [];
    if (ingredientsData is List) {
      for (var item in ingredientsData) {
        if (item is Map<String, dynamic>) {
          final name = _getString(item, 'name') ?? '';
          final amount = _getDouble(item, 'amount') ?? 1.0;
          final unit = _getString(item, 'unit') ?? 'шт';
          if (name.isNotEmpty) {
            result.add(RecipeIngredient(name: name, amount: amount, unit: unit));
          }
        }
      }
    }
    return result;
  }

  // НОВЫЙ МЕТОД: передача ингредиентов в экран готовки
  void _onCookingPressed() {
    final recipeData = widget.document.data() as Map<String, dynamic>;
    final instructions = _getString(recipeData, 'instructions') ?? '';
    final title = _getString(recipeData, 'title') ?? 'Рецепт';
    
    // Получаем ингредиенты для удаления после готовки
    final detailedIngredients = recipeData['detailed_ingredients'] as List?;
    List<Map<String, dynamic>> usedIngredients = [];
    if (detailedIngredients != null) {
      usedIngredients = detailedIngredients
          .map((item) => item as Map<String, dynamic>)
          .toList();
    }
    
    List<String> steps = _parseInstructions(instructions);
    if (steps.isEmpty) steps = ['Инструкция не указана'];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CookingStepsScreen(
          recipeTitle: title,
          steps: steps,
          usedIngredients: usedIngredients, // ← ПЕРЕДАЁМ ИНГРЕДИЕНТЫ
          initialStep: 0,
        ),
      ),
    );
  }

  // Метод для разбора инструкций на шаги
  List<String> _parseInstructions(String instructions) {
    if (instructions.trim().isEmpty) return [];
    
    // Разбиваем по номерам: "1. ", "2. ", etc.
    final stepPattern = RegExp(r'\d+\.\s');
    if (stepPattern.hasMatch(instructions)) {
      return instructions
          .split(stepPattern)
          .where((step) => step.trim().isNotEmpty)
          .map((step) => step.trim())
          .toList();
    }
    
    // Разбиваем по точкам с новой строки
    if (instructions.contains('\n')) {
      return instructions
          .split('\n')
          .where((step) => step.trim().isNotEmpty)
          .map((step) => step.trim())
          .toList();
    }
    
    // Если нет явных разделителей — один шаг
    return [instructions.trim()];
  }

  String _formatAmount(double baseAmount, String originalUnit) {
    if (originalUnit == 'г' || originalUnit == 'кг') {
      if (baseAmount >= 1000) {
        return '${(baseAmount / 1000).toStringAsFixed(1)} кг';
      } else {
        return '${baseAmount.toStringAsFixed(0)} г';
      }
    } else if (originalUnit == 'мл' || originalUnit == 'л') {
      if (baseAmount >= 1000) {
        return '${(baseAmount / 1000).toStringAsFixed(1)} л';
      } else {
        return '${baseAmount.toStringAsFixed(0)} мл';
      }
    } else {
      return '${baseAmount.toStringAsFixed(0)} $originalUnit';
    }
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

  // ✅ ДОБАВЛЕННЫЙ МЕТОД
  void _shareRecipe() {
    final recipeData = widget.document.data() as Map<String, dynamic>;
    final title = _getString(recipeData, 'title') ?? '';
    final recipeIngredients = _parseDetailedIngredients(recipeData['detailed_ingredients']);
    final instructions = _getString(recipeData, 'instructions') ?? '';

    final text = '''
$title

Ингредиенты:
${recipeIngredients.map((ing) {
      final amountStr = ing.amount == ing.amount.toInt()
          ? ing.amount.toInt().toString()
          : ing.amount.toStringAsFixed(1);
      return '• $amountStr ${ing.unit} ${ing.name}';
    }).join('\n')}

Инструкция:
$instructions
''';
    Share.share(text);
  }

  Widget _buildSection(String title, {required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...children,
        const SizedBox(height: 24),
      ],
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
}

class RecipeIngredient {
  final String name;
  final double amount;
  final String unit;

  RecipeIngredient({required this.name, required this.amount, required this.unit});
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

// ОБНОВЛЁННЫЙ IngredientStatus
class IngredientStatus {
  final String name;
  final double amount;
  final String unit;
  final bool isAvailable;
  final String missingDisplay;
  final bool hasExpired; // ← ДОБАВЛЕНО

  IngredientStatus({
    required this.name,
    required this.amount,
    required this.unit,
    required this.isAvailable,
    required this.missingDisplay,
    required this.hasExpired, // ← ДОБАВЛЕНО
  });
}
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'cooking_steps_screen.dart';
import '../cooking_state.dart';
import '../models/product_item.dart';
import '../utils/product_loader.dart';

class RecipeDetailScreen extends StatefulWidget {
  final DocumentSnapshot document;

  const RecipeDetailScreen({super.key, required this.document});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  bool _isExpired(DateTime? expiryDate) {
    if (expiryDate == null) return false;
    return expiryDate.isBefore(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Не авторизован')));
    }

    final documentData = widget.document.data() as Map<String, dynamic>? ?? {};
    final title = _getString(documentData, 'title') ?? 'Рецепт';
    final prepTime = _getInt(documentData, 'prep_time_min') ?? 0;
    final cookTime = _getInt(documentData, 'cook_time_min') ?? 0;
    final totalTime = _getInt(documentData, 'total_time_min') ?? (prepTime + cookTime);
    final servings = _getInt(documentData, 'servings') ?? 1;
    final calories = _getInt(documentData, 'calories') ?? 0;
    final category = _getString(documentData, 'category');
    final cuisine = _getString(documentData, 'cuisine');
    final difficulty = _getString(documentData, 'difficulty');
    final imageUrl = _getString(documentData, 'image_url');
    
    final detailedIngredients = documentData['detailed_ingredients'];
    final recipeIngredients = _parseDetailedIngredients(detailedIngredients);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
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
      body: FutureBuilder<Map<String, List<ProductItem>>>(
        future: ProductLoader.loadUserProducts(),
        builder: (context, productsSnapshot) {
          if (productsSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.orange));
          }

          final userProducts = productsSnapshot.data ?? {};

          final ingredientStatuses = <IngredientStatus>[];
          bool hasMissing = false;
          
          for (final ing in recipeIngredients) {
            final normalizedName = ing.name.toLowerCase().trim();
            
            if (_isAlwaysAvailable(normalizedName)) {
              ingredientStatuses.add(IngredientStatus(
                name: ing.name,
                amount: ing.amount,
                unit: ing.unit,
                isAvailable: true,
                missingDisplay: '',
                hasExpired: false,
              ));
              continue;
            }
            
            final availableProducts = userProducts[ing.name]?.where((p) => !_isExpired(p.expiryDate)).toList() ?? [];
            final totalAvailableInBase = availableProducts.fold(0.0, (sum, p) => sum + _convertToBaseUnit(p.amount, p.unit));
            final requiredInBase = _convertToBaseUnit(ing.amount, ing.unit);
            
            final expiredProducts = userProducts[ing.name]?.where((p) => _isExpired(p.expiryDate)).toList() ?? [];
            final hasExpired = expiredProducts.isNotEmpty;
            
            final isAvailable = totalAvailableInBase >= requiredInBase;
            if (!isAvailable) {
              hasMissing = true;
              if (hasExpired && totalAvailableInBase == 0) {
                ingredientStatuses.add(IngredientStatus(
                  name: ing.name,
                  amount: ing.amount,
                  unit: ing.unit,
                  isAvailable: false,
                  missingDisplay: 'Просрочен',
                  hasExpired: true,
                ));
              } else {
                final missingInBase = requiredInBase - totalAvailableInBase;
                final missingDisplay = _formatAmount(missingInBase, ing.unit);
                ingredientStatuses.add(IngredientStatus(
                  name: ing.name,
                  amount: ing.amount,
                  unit: ing.unit,
                  isAvailable: false,
                  missingDisplay: missingDisplay,
                  hasExpired: false,
                ));
              }
            } else {
              ingredientStatuses.add(IngredientStatus(
                name: ing.name,
                amount: ing.amount,
                unit: ing.unit,
                isAvailable: true,
                missingDisplay: '',
                hasExpired: false,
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
                    Column(
                      children: ingredientStatuses.map((status) {
                        final text = '${status.amount.toStringAsFixed(status.amount % 1 == 0 ? 0 : 1)} ${status.unit} ${status.name}';
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Chip(
                            label: Text(text),
                            backgroundColor: status.isAvailable 
                                ? Colors.green[100] 
                                : (status.hasExpired ? Colors.orange[100] : Colors.red[100]),
                            labelStyle: TextStyle(
                              color: status.isAvailable 
                                  ? Colors.green[900] 
                                  : (status.hasExpired ? Colors.orange[900] : Colors.red[900]),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ])
                else
                  _buildSection('Ингредиенты', children: [
                    const Text('Ингредиенты не указаны'),
                  ]),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<bool>(
          future: cookingManager.canStartCooking(
            recipeId: widget.document.id,
            usedIngredients: recipeIngredients.map((ing) => {
              'name': ing.name,
              'amount': ing.amount,
              'unit': ing.unit,
            }).toList(),
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox.shrink();
            }

            final canCook = snapshot.data ?? false;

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

  void _onCookingPressed() {
    final documentData = widget.document.data() as Map<String, dynamic>? ?? {};
    final instructions = _getString(documentData, 'instructions') ?? '';
    final title = _getString(documentData, 'title') ?? 'Рецепт';
    
    final detailedIngredients = documentData['detailed_ingredients'] as List?;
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
          recipeId: widget.document.id,
          recipeTitle: title,
          steps: steps,
          usedIngredients: usedIngredients,
          initialStep: 0,
        ),
      ),
    );
  }

  List<String> _parseInstructions(String instructions) {
    if (instructions.trim().isEmpty) return [];
    
    final stepPattern = RegExp(r'\d+\.\s');
    if (stepPattern.hasMatch(instructions)) {
      return instructions
          .split(stepPattern)
          .where((step) => step.trim().isNotEmpty)
          .map((step) => step.trim())
          .toList();
    }
    
    if (instructions.contains('\n')) {
      return instructions
          .split('\n')
          .where((step) => step.trim().isNotEmpty)
          .map((step) => step.trim())
          .toList();
    }
    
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

  void _shareRecipe() {
    final documentData = widget.document.data() as Map<String, dynamic>? ?? {};
    final title = _getString(documentData, 'title') ?? '';
    final recipeIngredients = _parseDetailedIngredients(documentData['detailed_ingredients']);
    final instructions = _getString(documentData, 'instructions') ?? '';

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

  String? _getString(Map<String, dynamic>? map, String key) {
    if (map == null) return null;
    final value = map[key]; // ← ДОБАВЬТЕ ;
    return value is String ? value : null;
  }

  int? _getInt(Map<String, dynamic>? map, String key) {
    if (map == null) return null;
    final value = map[key]; // ← ДОБАВЬТЕ ;
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      final num = double.tryParse(value);
      return num?.toInt();
    }
    return null;
  }

  double? _getDouble(Map<String, dynamic>? map, String key) {
    if (map == null) return null;
    final value = map[key]; // ← ДОБАВЬТЕ ;
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  bool _isAlwaysAvailable(String ingredientName) {
    final normalized = ingredientName.toLowerCase().trim();
    
    final extendedAlwaysAvailable = [
      'вода',
      'соль',
      'сахар',
      'масло',
      'растительное масло',
      'сливочное масло', 
      'уксус',
      'черный перец',
      'ванильный сахар',
      'сода',
      'разрыхлитель'
    ];
    
    return extendedAlwaysAvailable.any((item) => normalized.contains(item));
  }
}

class RecipeIngredient {
  final String name;
  final double amount;
  final String unit;

  RecipeIngredient({required this.name, required this.amount, required this.unit});
}

class IngredientStatus {
  final String name;
  final double amount;
  final String unit;
  final bool isAvailable;
  final String missingDisplay;
  final bool hasExpired;

  IngredientStatus({
    required this.name,
    required this.amount,
    required this.unit,
    required this.isAvailable,
    required this.missingDisplay,
    required this.hasExpired,
  });
}
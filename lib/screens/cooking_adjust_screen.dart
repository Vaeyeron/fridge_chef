import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'cooking_complete_screen.dart';

class ProductItem {
  final String id;
  final String fullName;
  final double amount;
  final String unit;

  ProductItem({
    required this.id,
    required this.fullName,
    required this.amount,
    required this.unit,
  });
}

class CookingAdjustScreen extends StatefulWidget {
  final String recipeTitle;
  final List<Map<String, dynamic>> usedIngredients;

  const CookingAdjustScreen({
    super.key,
    required this.recipeTitle,
    required this.usedIngredients,
  });

  @override
  State<CookingAdjustScreen> createState() => _CookingAdjustScreenState();
}

class _CookingAdjustScreenState extends State<CookingAdjustScreen> {
  bool _isProcessing = false;
  Map<String, String?> _selectedProducts = {};
  Map<String, List<ProductItem>> _ingredientProducts = {};
  Map<String, double> _adjustedAmounts = {};
  bool _isLoading = true;

  static const Set<String> _alwaysAvailableIngredients = {
    'вода', 'соль', 'сахар', 'масло растительное', 'растительное масло',
    'масло сливочное', 'сливочное масло', 'уксус', 'черный перец',
    'перец черный', 'перец', 'масло', 'ванильный сахар', 'сода', 'разрыхлитель'
  };

  // Нормализует название
  String _normalizeName(String name) {
    return name.toLowerCase().trim();
  }

  bool _isAlwaysAvailable(String ingredientName) {
    final normalized = _normalizeName(ingredientName);
    return _alwaysAvailableIngredients.contains(normalized);
  }

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      
      final filteredIngredients = widget.usedIngredients.where((ingredient) {
        final name = ingredient['name'] as String;
        return !_isAlwaysAvailable(name);
      }).toList();
      
      if (filteredIngredients.isEmpty) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }
      
      for (final ingredient in filteredIngredients) {
        final name = ingredient['name'] as String;
        final normalizedName = _normalizeName(name);
        final amount = (ingredient['amount'] as num).toDouble();
        _adjustedAmounts[normalizedName] = amount;
        
        final productsSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('products')
            .where('base_name', isEqualTo: normalizedName)
            .get();
            
        final products = productsSnapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return ProductItem(
            id: doc.id,
            fullName: data['full_name'] as String? ?? name,
            amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
            unit: data['unit'] as String? ?? 'шт',
          );
        }).toList();
        
        _ingredientProducts[normalizedName] = products;
        
        if (products.isNotEmpty && products.length == 1) {
          _selectedProducts[normalizedName] = products[0].id;
        } else if (products.isEmpty) {
          _selectedProducts[normalizedName] = null;
        }
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showEditAmountDialog(BuildContext context, String normalizedName, double currentAmount, String unit) {
    final TextEditingController controller = TextEditingController(
      text: currentAmount.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Изменить количество'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Количество ($unit)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              final input = controller.text.trim();
              if (input.isEmpty) {
                Navigator.pop(context);
                return;
              }
              
              final newAmount = double.tryParse(input);
              if (newAmount == null || newAmount < 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Введите корректное количество (≥ 0)')),
                );
                return;
              }
              
              setState(() {
                _adjustedAmounts[normalizedName] = newAmount;
              });
              Navigator.pop(context);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemoval() async {
    if (_isProcessing) return;
    
    final displayIngredients = widget.usedIngredients.where((ingredient) {
      final name = ingredient['name'] as String;
      return !_isAlwaysAvailable(name);
    }).toList();
    
    final hasUnselected = displayIngredients.any((ing) {
      final name = ing['name'] as String;
      final normalizedName = _normalizeName(name);
      final products = _ingredientProducts[normalizedName] ?? [];
      return products.length > 1 && _selectedProducts[normalizedName] == null;
    });
    
    if (hasUnselected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите продукт для всех ингредиентов')),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CookingCompleteScreen(
          recipeTitle: widget.recipeTitle,
          selectedProducts: _selectedProducts,
          adjustedAmounts: _adjustedAmounts,
          usedIngredients: widget.usedIngredients,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayIngredients = widget.usedIngredients.where((ingredient) {
      final name = ingredient['name'] as String;
      return !_isAlwaysAvailable(name);
    }).toList();

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Настройка ${widget.recipeTitle}'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Выберите продукты и укажите фактически использованное количество:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (displayIngredients.isEmpty)
                const Center(child: Text('Нет продуктов для настройки', style: TextStyle(color: Colors.grey)))
              else
                ...displayIngredients.map((ingredient) {
                  final name = ingredient['name'] as String;
                  final normalizedName = _normalizeName(name);
                  final originalAmount = (ingredient['amount'] as num).toDouble();
                  final unit = ingredient['unit'] as String;
                  final products = _ingredientProducts[normalizedName] ?? [];
                  final adjustedAmount = _adjustedAmounts[normalizedName] ?? originalAmount;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.food_bank, color: Colors.green),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('$name ($originalAmount $unit)'),
                                    if (products.length > 1)
                                      ...products.map((product) {
                                        return ListTile(
                                          title: Text('${product.fullName} (${product.amount} ${product.unit})'),
                                          leading: Radio<String>(
                                            value: product.id,
                                            groupValue: _selectedProducts[normalizedName],
                                            onChanged: (value) {
                                              setState(() {
                                                _selectedProducts[normalizedName] = value;
                                              });
                                            },
                                            activeColor: Colors.orange,
                                          ),
                                          dense: true,
                                        );
                                      }).toList()
                                    else if (products.isNotEmpty)
                                      Text('Используется: ${products.first.fullName}')
                                    else
                                      const Text('Нет подходящих продуктов', style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          // КНОПКИ +/- + ТАПАБЕЛЬНОЕ ПОЛЕ
                          if (products.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove, size: 18),
                                  onPressed: () {
                                    setState(() {
                                      _adjustedAmounts[normalizedName] = (adjustedAmount - 1).clamp(0.0, 999.0);
                                    });
                                  },
                                ),
                                GestureDetector(
                                  onTap: () => _showEditAmountDialog(context, normalizedName, adjustedAmount, unit),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.orange[100],
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: Colors.orange, width: 1),
                                    ),
                                    child: Text(
                                      adjustedAmount.toStringAsFixed(adjustedAmount % 1 == 0 ? 0 : 2),
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add, size: 18),
                                  onPressed: () {
                                    setState(() {
                                      _adjustedAmounts[normalizedName] = (adjustedAmount + 1).clamp(0.0, 999.0);
                                    });
                                  },
                                ),
                                Text(unit),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),

              const SizedBox(height: 24),

              if (displayIngredients.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _confirmRemoval,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Подтвердить и завершить', style: TextStyle(fontSize: 16)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
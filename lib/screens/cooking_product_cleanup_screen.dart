import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CookingProductCleanupScreen extends StatefulWidget {
  final String recipeTitle;
  final List<Map<String, dynamic>> usedIngredients;

  const CookingProductCleanupScreen({
    super.key,
    required this.recipeTitle,
    required this.usedIngredients,
  });

  @override
  State<CookingProductCleanupScreen> createState() => _CookingProductCleanupScreenState();
}

class _CookingProductCleanupScreenState extends State<CookingProductCleanupScreen> {
  bool _isProcessing = false;
  Map<String, List<ProductItem>> _ingredientProducts = {};
  Map<String, double> _plannedAmounts = {};
  Map<String, String> _displayUnits = {};
  Map<String, Map<String, double>> _productAmounts = {};
  bool _isLoading = true;

  static const Set<String> _alwaysAvailable = {
    'вода', 'соль', 'сахар', 'масло растительное', 'растительное масло',
    'масло сливочное', 'сливочное масло', 'уксус', 'черный перец',
    'перец черный', 'перец', 'масло', 'ванильный сахар', 'сода', 'разрыхлитель'
  };

  String _normalize(String name) => name.toLowerCase().trim();

  double _convertToDisplayUnit(double amount, String unit) {
    switch (unit.toLowerCase()) {
      case 'г': return amount / 1000;
      case 'мл': return amount / 1000;
      case 'кг': return amount;
      case 'л': return amount;
      default: return amount;
    }
  }

  String _getDisplayUnit(String originalUnit) {
    switch (originalUnit.toLowerCase()) {
      case 'г':
      case 'кг': return 'кг';
      case 'мл':
      case 'л': return 'л';
      default: return 'шт';
    }
  }

  // НОВЫЙ МЕТОД: проверка просроченности
  bool _isExpired(Timestamp? expiryTimestamp) {
    if (expiryTimestamp == null) return false;
    return expiryTimestamp.toDate().isBefore(DateTime.now());
  }

  @override
  void initState() {
    super.initState();
    _loadAndCalculate();
  }

  Future<void> _loadAndCalculate() async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      
      for (final ingredient in widget.usedIngredients) {
        final name = ingredient['name'] as String;
        if (_alwaysAvailable.contains(_normalize(name))) continue;
        
        final normalizedName = _normalize(name);
        final originalAmount = (ingredient['amount'] as num).toDouble();
        final originalUnit = ingredient['unit'] as String;
        
        final displayAmount = _convertToDisplayUnit(originalAmount, originalUnit);
        final displayUnit = _getDisplayUnit(originalUnit);
        
        _plannedAmounts[normalizedName] = displayAmount;
        _displayUnits[normalizedName] = displayUnit;
        
        // Загружаем ВСЕ продукты
        final snapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('products')
            .where('base_name', isEqualTo: normalizedName)
            .get();
            
        final allProducts = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final expiryDate = data['expiry_date'] as Timestamp?;
          return ProductItem(
            id: doc.id,
            fullName: data['full_name'] as String? ?? name,
            amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
            unit: data['unit'] as String? ?? 'шт',
            expiryDate: expiryDate, // ← ДОБАВЛЕНО
          );
        }).toList();
        
        // ФИЛЬТРУЕМ ТОЛЬКО НЕПРОСРОЧЕННЫЕ
        final products = allProducts.where((product) => !_isExpired(product.expiryDate)).toList();
        
        _ingredientProducts[normalizedName] = products;
        _productAmounts[normalizedName] = {};
        
        double remaining = displayAmount;
        for (final product in products) {
          if (remaining <= 0) {
            _productAmounts[normalizedName]![product.id] = 0.0;
          } else if (product.amount >= remaining) {
            _productAmounts[normalizedName]![product.id] = remaining;
            remaining = 0;
          } else {
            _productAmounts[normalizedName]![product.id] = product.amount;
            remaining -= product.amount;
          }
        }
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double _getTotalSelected(String normalizedName) {
    return (_productAmounts[normalizedName] ?? {}).values.fold(0.0, (sum, amount) => sum + amount);
  }

  bool _isSufficient(String normalizedName) {
    final required = _plannedAmounts[normalizedName] ?? 0.0;
    return _getTotalSelected(normalizedName) >= required - 0.001;
  }

  Future<void> _confirmRemoval() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final batch = FirebaseFirestore.instance.batch();
      
      for (final entry in _productAmounts.entries) {
        final normalizedName = entry.key;
        final productIdAmounts = entry.value;
        
        for (final productEntry in productIdAmounts.entries) {
          final productId = productEntry.key;
          final amountToRemove = productEntry.value;
          
          if (amountToRemove <= 0) continue;
          
          final docRef = FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('products')
              .doc(productId);
              
          final docSnapshot = await docRef.get();
          if (!docSnapshot.exists) continue;
          
          final currentAmount = (docSnapshot.data()!['amount'] as num).toDouble();
          final newAmount = currentAmount - amountToRemove;
          
          if (newAmount <= 0) {
            batch.delete(docRef);
          } else {
            batch.update(docRef, {'amount': double.parse(newAmount.toStringAsFixed(2))});
          }
        }
      }
      
      await batch.commit();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Продукты обработаны!')));
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ошибка при удалении')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showEditAmountDialog({
    required String normalizedName,
    required String productId,
    required double currentAmount,
    required String unit,
    required double maxAmount,
  }) {
    final TextEditingController controller = TextEditingController(text: currentAmount.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Изменить количество'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 24),
                  onPressed: () {
                    final value = double.tryParse(controller.text) ?? 0.0;
                    if (value > 0) {
                      final newValue = (value - 1).clamp(0.0, maxAmount);
                      controller.text = newValue.toString();
                    }
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      hintText: 'Количество ($unit)',
                      helperText: 'Доступно: ${maxAmount.toStringAsFixed(maxAmount % 1 == 0 ? 0 : 2)} $unit',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) {
                      final newAmount = double.tryParse(value) ?? 0.0;
                      if (newAmount > maxAmount) {
                        controller.text = maxAmount.toString();
                      }
                    },
                    autofocus: true,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 24),
                  onPressed: () {
                    final value = double.tryParse(controller.text) ?? 0.0;
                    final newValue = (value + 1).clamp(0.0, maxAmount);
                    controller.text = newValue.toString();
                  },
                ),
              ],
            ),
          ],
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
              
              if (newAmount > maxAmount) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Нельзя указать больше, чем доступно (${maxAmount.toStringAsFixed(maxAmount % 1 == 0 ? 0 : 2)} $unit)')),
                );
                return;
              }
              
              setState(() {
                _productAmounts[normalizedName]![productId] = newAmount;
              });
              Navigator.pop(context);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayIngredients = widget.usedIngredients.where((ing) {
      final name = ing['name'] as String;
      return !_alwaysAvailable.contains(_normalize(name));
    }).toList();

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text('Очистка после "${widget.recipeTitle}"'),
        backgroundColor: Colors.green,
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
                'Укажите, сколько вы использовали из каждого продукта:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              if (_isLoading) 
                const Center(child: CircularProgressIndicator())
              else if (displayIngredients.isEmpty)
                const Center(child: Text('Нет продуктов для удаления', style: TextStyle(color: Colors.grey)))
              else
                ...displayIngredients.map((ingredient) {
                  final name = ingredient['name'] as String;
                  final normalizedName = _normalize(name);
                  final displayUnit = _displayUnits[normalizedName] ?? 'шт';
                  final requiredAmount = _plannedAmounts[normalizedName] ?? 0.0;
                  final products = _ingredientProducts[normalizedName] ?? [];
                  final totalSelected = _getTotalSelected(normalizedName);
                  final isSufficient = _isSufficient(normalizedName);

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
                                    Text('$name', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Text(
                                      'Требуется: ${requiredAmount.toStringAsFixed(requiredAmount % 1 == 0 ? 0 : 2)} $displayUnit • Выбрано: ${totalSelected.toStringAsFixed(totalSelected % 1 == 0 ? 0 : 2)} $displayUnit',
                                      style: TextStyle(color: isSufficient ? Colors.green : Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          ...products.map((product) {
                            final selectedAmount = _productAmounts[normalizedName]?[product.id] ?? 0.0;
                            
                            return ListTile(
                              title: Text(product.fullName),
                              subtitle: Text('${product.amount} ${product.unit}'),
                              trailing: GestureDetector(
                                onTap: () => _showEditAmountDialog(
                                  normalizedName: normalizedName,
                                  productId: product.id,
                                  currentAmount: selectedAmount,
                                  unit: displayUnit,
                                  maxAmount: product.amount,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.green[100],
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: Colors.green, width: 1),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        selectedAmount.toStringAsFixed(selectedAmount % 1 == 0 ? 0 : 2),
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(displayUnit),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _confirmRemoval,
                  icon: _isProcessing 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Icon(Icons.delete_forever, color: Colors.white),
                  label: const Text('Удалить выбранные продукты', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                child: const Text('Вернуться к рецептам', style: TextStyle(color: Colors.green)),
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
  final String id;
  final String fullName;
  final double amount;
  final String unit;
  final Timestamp? expiryDate; // ← ДОБАВЛЕНО

  ProductItem({
    required this.id,
    required this.fullName,
    required this.amount,
    required this.unit,
    this.expiryDate, // ← ДОБАВЛЕНО
  });
}
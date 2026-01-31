import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CookingCompleteScreen extends StatefulWidget {
  final String recipeTitle;
  final Map<String, String?> selectedProducts;
  final Map<String, double> adjustedAmounts;
  final List<Map<String, dynamic>> usedIngredients;

  const CookingCompleteScreen({
    super.key,
    required this.recipeTitle,
    required this.selectedProducts,
    required this.adjustedAmounts,
    required this.usedIngredients,
  });

  @override
  State<CookingCompleteScreen> createState() => _CookingCompleteScreenState();
}

class _CookingCompleteScreenState extends State<CookingCompleteScreen> {
  bool _isProcessing = false;

  static const Set<String> _alwaysAvailableIngredients = {
    'вода', 'соль', 'сахар', 'масло растительное', 'растительное масло',
    'масло сливочное', 'сливочное масло', 'уксус', 'черный перец',
    'перец черный', 'перец', 'масло', 'ванильный сахар', 'сода', 'разрыхлитель'
  };

  bool _isAlwaysAvailable(String ingredientName) {
    final normalized = ingredientName.toLowerCase().trim();
    return _alwaysAvailableIngredients.contains(normalized);
  }

  Future<void> _removeSelectedProducts() async {
    if (_isProcessing) return;
    
    setState(() => _isProcessing = true);
    
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final batch = FirebaseFirestore.instance.batch();
      
      final filteredIngredients = widget.usedIngredients.where((ingredient) {
        final name = ingredient['name'] as String;
        return !_isAlwaysAvailable(name);
      }).toList();
      
      for (final ingredient in filteredIngredients) {
        final name = ingredient['name'] as String;
        final requiredAmount = widget.adjustedAmounts[name] ?? (ingredient['amount'] as num).toDouble();
        final requiredUnit = ingredient['unit'] as String;
        
        final selectedDocId = widget.selectedProducts[name];
        if (selectedDocId == null) continue;
        
        final docSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('products')
            .doc(selectedDocId)
            .get();
            
        if (!docSnapshot.exists) continue;
        
        final productData = docSnapshot.data()!;
        final currentAmount = (productData['amount'] as num).toDouble();
        final currentUnit = productData['unit'] as String;
        
        // Конвертируем требуемое количество в единицы продукта
        double requiredInProductUnit = requiredAmount;
        
        // Если в рецепте мл, а в продукте л → конвертируем
        if (requiredUnit.toLowerCase() == 'мл' && currentUnit.toLowerCase() == 'л') {
          requiredInProductUnit = requiredAmount / 1000;
        }
        // Если в рецепте г, а в продукте кг → конвертируем
        else if (requiredUnit.toLowerCase() == 'г' && currentUnit.toLowerCase() == 'кг') {
          requiredInProductUnit = requiredAmount / 1000;
        }
        // Если единицы совпадают — оставляем как есть
        else if (requiredUnit.toLowerCase() != currentUnit.toLowerCase()) {
          // Разные единицы (например, шт vs кг) — пропускаем
          continue;
        }
        
        // Вычитаем в единицах продукта
        final newAmount = currentAmount - requiredInProductUnit;
        
        if (newAmount <= 0) {
          batch.delete(docSnapshot.reference);
        } else {
          // Округляем до 2 знаков
          final roundedAmount = double.parse(newAmount.toStringAsFixed(2));
          batch.update(docSnapshot.reference, {'amount': roundedAmount});
        }
      }
      
      await batch.commit();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Продукты обработаны!')),
        );
        
        // Автоматически возвращаемся к рецептам через 1 секунду
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (mounted) {
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка при обработке продуктов')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Готово! ${widget.recipeTitle}'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 80, color: Colors.green),
            const SizedBox(height: 24),
            const Text(
              'Приятного аппетита!',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Вы успешно приготовили ${widget.recipeTitle}!',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _removeSelectedProducts,
                icon: _isProcessing 
                    ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                    : const Icon(Icons.delete_forever, color: Colors.white),
                label: Text(
                  _isProcessing ? 'Удаляем...' : 'Удалить использованные продукты',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    );
  }
}
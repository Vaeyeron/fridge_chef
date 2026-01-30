import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CookingCompleteScreen extends StatefulWidget {
  final String recipeTitle;
  final List<Map<String, dynamic>> usedIngredients;

  const CookingCompleteScreen({
    super.key,
    required this.recipeTitle,
    required this.usedIngredients,
  });

  @override
  State<CookingCompleteScreen> createState() => _CookingCompleteScreenState();
}

class _CookingCompleteScreenState extends State<CookingCompleteScreen> {
  bool _isProcessing = false;

  // Конвертирует единицы в базовые (г/мл)
  double _convertToBaseUnit(double amount, String unit) {
    switch (unit.toLowerCase()) {
      case 'кг': return amount * 1000;
      case 'г': return amount;
      case 'л': return amount * 1000;
      case 'мл': return amount;
      default: return amount; // для штук и других единиц
    }
  }

  // Конвертирует базовые единицы обратно в исходные
  double _convertFromBaseUnit(double baseAmount, String originalUnit) {
    switch (originalUnit.toLowerCase()) {
      case 'кг': return baseAmount / 1000;
      case 'г': return baseAmount;
      case 'л': return baseAmount / 1000;
      case 'мл': return baseAmount;
      default: return baseAmount;
    }
  }

  Future<void> _removeUsedIngredients() async {
    if (_isProcessing) return;
    
    setState(() => _isProcessing = true);
    
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final batch = FirebaseFirestore.instance.batch();
      
      for (final ingredient in widget.usedIngredients) {
        final name = ingredient['name'] as String;
        final requiredAmount = (ingredient['amount'] as num).toDouble();
        final requiredUnit = ingredient['unit'] as String;
        
        // Конвертируем требуемое количество в базовые единицы
        final requiredInBase = _convertToBaseUnit(requiredAmount, requiredUnit);
        
        // Находим все продукты с этим base_name
        final productsSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('products')
            .where('base_name', isEqualTo: name)
            .get();
            
        double remainingRequired = requiredInBase;
        
        // Обрабатываем каждый найденный продукт
        for (final doc in productsSnapshot.docs) {
          if (remainingRequired <= 0) break;
          
          final productData = doc.data();
          final currentAmount = (productData['amount'] as num).toDouble();
          final currentUnit = productData['unit'] as String;
          
          // Конвертируем текущее количество в базовые единицы
          final currentInBase = _convertToBaseUnit(currentAmount, currentUnit);
          
          if (currentInBase <= 0) {
            // Удаляем пустой продукт
            batch.delete(doc.reference);
            continue;
          }
          
          if (currentInBase >= remainingRequired) {
            // Хватает этого продукта для покрытия остатка
            final newAmountInBase = currentInBase - remainingRequired;
            final newAmount = _convertFromBaseUnit(newAmountInBase, currentUnit);
            
            if (newAmount <= 0) {
              batch.delete(doc.reference);
            } else {
              batch.update(doc.reference, {'amount': newAmount});
            }
            
            remainingRequired = 0;
          } else {
            // Используем весь этот продукт и переходим к следующему
            batch.delete(doc.reference);
            remainingRequired -= currentInBase;
          }
        }
        
        // Если остались невыполненные требования — игнорируем (пользователь сам добавит)
      }
      
      await batch.commit();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Использованные продукты удалены!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка при удалении продуктов')),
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
          children: [
            // Поздравление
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

            // Список использованных ингредиентов
            const Text(
              'Использованные ингредиенты:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: widget.usedIngredients.length,
                itemBuilder: (context, index) {
                  final ingredient = widget.usedIngredients[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      title: Text(ingredient['name']),
                      subtitle: Text('${ingredient['amount']} ${ingredient['unit']}'),
                      leading: const Icon(Icons.food_bank, color: Colors.green),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Кнопка удаления
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _removeUsedIngredients,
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

            // Кнопка возврата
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
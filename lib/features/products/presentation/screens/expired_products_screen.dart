import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/product.dart';
import '../providers/products_provider.dart';
import '../../data/product_repository.dart';

class ExpiredProductsScreen extends ConsumerWidget {
  const ExpiredProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expiredProducts = ref.watch(expiredProductsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Просроченные', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: expiredProducts.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline, size: 64, color: AppTheme.primaryGreen),
                  const SizedBox(height: 16),
                  const Text(
                    'Нет просроченных продуктов',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Все продукты в порядке!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...expiredProducts.map((product) => _buildExpiredProductCard(context, ref, product)).toList(),
              ],
            ),
    );
  }

  Widget _buildExpiredProductCard(BuildContext context, WidgetRef ref, Product product) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${product.displayQuantity} ${product.unit.localizedName}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Истек: ${_formatDate(product.expirationDate!)}',
                        style: const TextStyle(color: AppTheme.errorRed, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed, size: 32),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _extendShelfLife(context, ref, product),
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: const Text('Всё ещё годен'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryGreen,
                      side: BorderSide(color: AppTheme.primaryGreen),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _discardProduct(context, ref, product),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Выбросить'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.errorRed,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _discardProduct(BuildContext context, WidgetRef ref, Product product) async {
    try {
      // ✅ ЛОГИКА UNDO:
      // 1. Сохраняем данные перед удалением
      final deletedProduct = product;
      
      // 2. Удаляем из Firestore
      await ref.read(productRepositoryProvider).deleteProduct(product.id);
      
      if (context.mounted) {
        // 3. Показываем SnackBar с кнопкой Отменить
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${deletedProduct.name} удален'),
            action: SnackBarAction(
              label: 'Отменить',
              textColor: AppTheme.accentOrange,
              onPressed: () {
                // 4. Восстанавливаем продукт
                ref.read(productRepositoryProvider).addProduct(deletedProduct);
              },
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка удаления: $e')),
        );
      }
    }
  }

  Future<void> _extendShelfLife(BuildContext context, WidgetRef ref, Product product) async {
    // Открываем диалог выбора новой даты
    final newDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'Выберите новый срок годности',
    );

    if (newDate != null && context.mounted) {
      try {
        // Обновляем срок годности продукта
        final updatedProduct = product.copyWith(expirationDate: newDate);
        
        // Используем метод updateProduct
        await ref.read(productRepositoryProvider).updateProduct(updatedProduct);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Срок годности "${product.name}" продлен до ${_formatDate(newDate)}'),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ошибка обновления: $e')),
          );
        }
      }
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }
}
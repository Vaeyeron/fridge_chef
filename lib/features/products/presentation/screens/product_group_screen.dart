import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/product.dart';
import 'edit_product_screen.dart';

class ProductGroupScreen extends ConsumerWidget {
  final ProductGroup group;

  const ProductGroupScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(group.groupName),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Заголовок с суммарной информацией
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              '${group.uniqueTypesCount} вида · ${group.totalQuantity.toStringAsFixed(1)} шт всего',
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),

          // Список конкретных продуктов внутри группы
          ...group.products.map((product) => ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryGreen.withOpacity(0.1),
                  child: Text(
                    product.name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                subtitle: Text('${product.displayQuantity} ${product.unit.localizedName}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (product.expirationDate != null)
                      Text(
                        _formatExpirationText(product.expirationDate!),
                        style: TextStyle(
                          color: _getExpirationColor(product.expirationDate!),
                          fontSize: 12,
                        ),
                      ),
                    const SizedBox(height: 4),
                    const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                  ],
                ),
                onTap: () {
                  // Логика перехода к редактированию конкретного продукта
                  // Если у продукта несколько батчей -> BatchListScreen
                  // Если один -> EditProductScreen
                  
                  // Для простоты пока всегда открываем EditProductScreen
                  // В реальном приложении нужно проверить количество батчей через провайдер
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProductScreen(productId: product.id),
                    ),
                  );
                },
              )).toList(),

          const Divider(height: 32),

          // Кнопка "Добавить ещё вид"
          OutlinedButton.icon(
            onPressed: () {
              // TODO: Открыть AddProductDialog с предзаполненным поиском по groupName
              // showModalBottomSheet(context: context, builder: (_) => AddProductDialog(initialGroupName: group.groupName));
            },
            icon: const Icon(Icons.add_circle_outline),
            label: Text('Добавить ещё вид ${group.groupName.toLowerCase()}'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accentOrange,
              side: BorderSide(color: AppTheme.accentOrange),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  String _formatExpirationText(DateTime date) {
    final now = DateTime.now();
    final diff = date.difference(now).inDays;
    if (diff < 0) return 'Просрочено';
    if (diff == 0) return 'Сегодня';
    if (diff == 1) return 'Завтра';
    return '${date.day}.${date.month}';
  }

  Color _getExpirationColor(DateTime date) {
    final now = DateTime.now();
    final diff = date.difference(now).inDays;
    if (diff < 0) return AppTheme.errorRed;
    if (diff <= 3) return Colors.orange;
    return Colors.grey[600]!;
  }
}
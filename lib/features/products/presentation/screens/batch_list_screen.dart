import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/product.dart';
import '../providers/products_provider.dart';
import 'edit_product_screen.dart';

class BatchListScreen extends ConsumerWidget {
  final String normalizedName;

  const BatchListScreen({super.key, required this.normalizedName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Выберите партию: $normalizedName'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
        error: (e, _) => Center(child: Text('Ошибка: $e')),
        data: (products) {
          // Фильтруем продукты по normalizedName
          final batches = products.where((p) => p.normalizedName == normalizedName).toList();

          if (batches.isEmpty) {
            return const Center(child: Text('Партии не найдены'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...batches.map((batch) => _buildBatchCard(context, batch)).toList(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBatchCard(BuildContext context, Product batch) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(batch.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('${batch.displayQuantity} ${batch.unit.localizedName}'),
            Text('До: ${_formatDate(batch.expirationDate)}', 
                 style: TextStyle(color: batch.isExpired ? AppTheme.errorRed : Colors.grey[700])),
            if (batch.brand != null && batch.brand!.isNotEmpty)
              Text('Бренд: ${batch.brand}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              // ✅ ИСПРАВЛЕНО: передаем productId вместо объекта product
              builder: (_) => EditProductScreen(productId: batch.id),
            ),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'бессрочно';
    return '${date.day}.${date.month}.${date.year}';
  }
}
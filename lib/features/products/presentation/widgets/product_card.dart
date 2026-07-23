import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_styles.dart';
import '../../domain/product.dart';
import '../screens/edit_product_screen.dart';
import '../screens/batch_list_screen.dart';
import '../../data/product_repository.dart';
import 'package:intl/intl.dart'; // Для форматирования дат

class ProductCard extends ConsumerWidget {
  final Product product;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onLongPress;
  final ValueChanged<bool> onSelectChanged;
  final int totalBatches; // Количество батчей этого продукта

  const ProductCard({
    super.key,
    required this.product,
    required this.isSelectionMode,
    required this.isSelected,
    required this.onLongPress,
    required this.onSelectChanged,
    required this.totalBatches,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Вычисляем процент оставшегося срока
    final freshnessPercent = _calculateFreshnessPercent(product);
    final ringColor = _getRingColor(freshnessPercent, product.isExpiringSoon, product.isExpired);
    
    // Получаем стиль категории для заглушки
    final categoryStyle = getCategoryStyle(product.categoryId);

    return Dismissible(
      key: Key(product.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppTheme.errorRed,
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 32),
      ),
      confirmDismiss: (direction) async {
        final deletedProduct = product;
        await ref.read(productRepositoryProvider).deleteProduct(product.id);
        
        // Удаляем фото из Storage асинхронно
        // В реальном приложении лучше делать это через Cloud Function или в репозитории
        // Здесь упрощенно:
        // ref.read(photoServiceProvider).deleteProductPhoto(...);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${deletedProduct.name} удален'),
              action: SnackBarAction(
                label: 'Отменить',
                textColor: AppTheme.accentOrange,
                onPressed: () {
                  ref.read(productRepositoryProvider).addProduct(deletedProduct);
                },
              ),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return true;
      },
      child: InkWell(
        onLongPress: onLongPress,
        onTap: () {
          if (isSelectionMode) {
            onSelectChanged(!isSelected);
          } else {
            if (totalBatches > 1) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BatchListScreen(normalizedName: product.normalizedName),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProductScreen(productId: product.id),
                ),
              );
            }
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryGreen.withOpacity(0.1) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppTheme.primaryGreen : Colors.grey.shade200,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // 1. Кольцо свежести + Фото/Заглушка
              Stack(
                alignment: Alignment.center,
                children: [
                  // Кольцо прогресса
                  SizedBox(
                    width: 70,
                    height: 70,
                    child: CircularProgressIndicator(
                      value: freshnessPercent,
                      strokeWidth: 6,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                    ),
                  ),
                  // Фото или Заглушка
                  ClipOval(
                    child: Container(
                      width: 60,
                      height: 60,
                      color: categoryStyle.backgroundColor,
                      child: product.photoUrl != null
                          ? CachedNetworkImage(
                              imageUrl: product.photoUrl!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Center(
                                child: Text(categoryStyle.emoji, style: const TextStyle(fontSize: 24)),
                              ),
                              errorWidget: (context, url, error) => Center(
                                child: Text(categoryStyle.emoji, style: const TextStyle(fontSize: 24)),
                              ),
                            )
                          : Center(
                              child: Text(
                                categoryStyle.emoji,
                                style: const TextStyle(fontSize: 30),
                              ),
                            ),
                    ),
                  ),
                  // Бейдж "N партий"
                  if (totalBatches > 1)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$totalBatches парт.',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
              
              const SizedBox(width: 16),

              // 2. Информация о продукте
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    
                    // Если скоро истекает - показываем кнопку рецепта, иначе количество
                    if (product.isExpiringSoon || product.isExpired)
                      GestureDetector(
                        onTap: () {
                          // TODO: Навигация к поиску рецептов с фильтром по normalizedName
                          // Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeSearchScreen(query: product.normalizedName)));
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.errorRed.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            product.isExpired ? 'Истек срок' : 'Найти рецепт',
                            style: TextStyle(
                              color: AppTheme.errorRed,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                    else
                      Text(
                        '${product.displayQuantity} ${product.unit.localizedName}',
                        style: const TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      
                    const SizedBox(height: 4),
                    
                    // Срок годности текстом (для точности)
                    if (product.expirationDate != null)
                      Text(
                        _formatExpirationText(product.expirationDate!),
                        style: TextStyle(
                          color: product.isExpired ? AppTheme.errorRed : (product.isExpiringSoon ? Colors.orange : Colors.grey[600]),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),

              // 3. Аватар добавившего (если есть addedBy)
              if (product.addedBy != null && !isSelectionMode)
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppTheme.primaryGreen.withOpacity(0.2),
                  child: Text(
                    product.addedBy!.substring(0, 1).toUpperCase(), // Заглушка: первая буква ID
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                  ),
                ),
                
              // Чекбокс в режиме выбора
              if (isSelectionMode)
                Checkbox(
                  value: isSelected,
                  onChanged: (v) => onSelectChanged(v ?? false),
                  activeColor: AppTheme.primaryGreen,
                ),
            ],
          ),
        ),
      ),
    );
  }

  double _calculateFreshnessPercent(Product product) {
    if (product.expirationDate == null) return 1.0;
    
    final now = DateTime.now();
    final expiration = product.expirationDate!;
    
    // Предполагаем, что дата добавления - это сейчас минус какой-то период, 
    // но так как мы не храним дату добавления явно в этом примере для расчета,
    // используем упрощенную логику: 
    // Если срок годности в будущем, считаем от "сейчас" до "срока".
    // Для более точного "кольца" нужно хранить createdAt.
    
    // Упрощенная логика для визуализации:
    // Если осталось меньше 1 дня -> 0% (или мало)
    // Если осталось много -> 100%
    
    final daysLeft = expiration.difference(now).inDays;
    
    if (daysLeft <= 0) return 0.0;
    
    // Допустим, "полный круг" это 14 дней (средний срок для молочки/мяса)
    // Или можно брать defaultShelfLifeDays из справочника, если он доступен здесь.
    const int maxDays = 14; 
    
    return (daysLeft / maxDays).clamp(0.0, 1.0);
  }

  Color _getRingColor(double percent, bool isExpiringSoon, bool isExpired) {
    if (isExpired) return AppTheme.errorRed;
    if (isExpiringSoon) return Colors.orange;
    if (percent > 0.5) return AppTheme.primaryGreen;
    return Colors.yellow[700]!;
  }

  String _formatExpirationText(DateTime date) {
    final now = DateTime.now();
    final diff = date.difference(now).inDays;
    
    if (diff < 0) return 'Просрочено ${-diff} дн.';
    if (diff == 0) return 'Истекает сегодня';
    if (diff == 1) return 'Истекает завтра';
    return 'До ${DateFormat('dd.MM').format(date)}';
  }
}
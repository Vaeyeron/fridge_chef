import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/product.dart';
import '../providers/products_provider.dart';
import '../widgets/add_product_dialog.dart';
import 'expired_products_screen.dart';
import 'product_group_screen.dart';
import 'edit_product_screen.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  late AnimationController _tabAnimationController;
  late Animation<double> _tabOpacity;

  bool _isSelectionMode = false;
  final Set<String> _selectedProductIds = {};
  
  Timer? _expirationTimer;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    
    _tabAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _tabOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(_tabAnimationController);

    _startExpirationTimer();
  }

  void _startExpirationTimer() {
    _expirationTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabAnimationController.dispose();
    _expirationTimer?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }

  List<ProductGroup> _filterGroups(List<ProductGroup> groups) {
    if (_searchQuery.isEmpty) return groups;
    final query = _searchQuery.toLowerCase();

    return groups.where((group) {
      if (group.groupName.toLowerCase().contains(query)) return true;
      for (final product in group.products) {
        if (product.name.toLowerCase().contains(query) || 
            product.normalizedName.contains(query)) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ groupedProducts — это просто List, так как Provider синхронный
    final List<ProductGroup> groupedProducts = ref.watch(groupedProductsProvider);
    
    // ✅ allProductsAsync — это AsyncValue, так как StreamProvider асинхронный
    final AsyncValue<List<Product>> allProductsAsync = ref.watch(productsStreamProvider);
    
    final int expiredCount = allProductsAsync.valueOrNull?.where((p) => p.isExpired).length ?? 0;

    if (expiredCount > 0 && _tabAnimationController.status != AnimationStatus.completed) {
      _tabAnimationController.forward();
    } else if (expiredCount == 0 && _tabAnimationController.status != AnimationStatus.dismissed) {
      _tabAnimationController.reverse();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Продукты', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                _isSelectionMode = false;
                _selectedProductIds.clear();
              }),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(productsStreamProvider),
        // ✅ Используем состояния от allProductsAsync для отображения загрузки/ошибки
        child: allProductsAsync.when(
          loading: () => _buildSkeletonList(),
          error: (e, _) => Center(child: Text('Ошибка: $e')),
          data: (_) { 
            // Данные уже есть в groupedProducts благодаря реактивности Riverpod
            return Column(
              children: [
                _buildTabs(expiredCount),
                
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildSearchBar(),
                ),

                if (_isSelectionMode) _buildSelectionBar(),

                Expanded(
                  child: _buildGroupedList(groupedProducts),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: _isSelectionMode 
          ? null 
          : FloatingActionButton.extended(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const AddProductDialog(),
                );
              },
              backgroundColor: AppTheme.accentOrange,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Добавить продукт'),
            ),
    );
  }

  Widget _buildGroupedList(List<ProductGroup> groups) {
    if (groups.isEmpty && _searchQuery.isEmpty) {
      return _buildEmptyState();
    }

    final List<ProductGroup> filteredGroups = _filterGroups(groups);
    
    if (filteredGroups.isEmpty && _searchQuery.isNotEmpty) {
      return _buildNoSearchResultsState();
    }

    final Map<String, List<ProductGroup>> categorizedGroups = {};
    for (final ProductGroup group in filteredGroups) {
      final String category = group.products.first.categoryId ?? 'Без категории';
      if (!categorizedGroups.containsKey(category)) {
        categorizedGroups[category] = [];
      }
      categorizedGroups[category]!.add(group);
    }

    final List<String> sortedCategories = _sortCategories(categorizedGroups.keys.toList());

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        ...sortedCategories.map((String category) {
          final List<ProductGroup> items = categorizedGroups[category]!;
          if (items.isEmpty) return const SizedBox.shrink();
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(category, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ...items.map((ProductGroup group) => _buildGroupCard(group)).toList(),
            ],
          );
        }).toList(),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildGroupCard(ProductGroup group) {
    if (group.isSingleProduct) {
      final Product product = group.products.first;
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryGreen.withOpacity(0.1),
          child: Text(product.name.substring(0, 1).toUpperCase()),
        ),
        title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text('${product.displayQuantity} ${product.unit.localizedName}'),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EditProductScreen(productId: product.id),
            ),
          );
        },
      );
    } else {
      return InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductGroupScreen(group: group),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: CircularProgressIndicator(
                      value: _calculateFreshnessPercent(group.nearestExpiration),
                      strokeWidth: 6,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(_getRingColor(group.nearestExpiration)),
                    ),
                  ),
                  Icon(Icons.shopping_basket, size: 30, color: Colors.grey[700]),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.groupName,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${group.uniqueTypesCount} вида · ${group.totalQuantity.toStringAsFixed(1)} шт всего',
                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    if (group.nearestExpiration != null)
                      Text(
                        _formatExpirationText(group.nearestExpiration!),
                        style: TextStyle(
                          color: _getExpirationTextColor(group.nearestExpiration!),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      );
    }
  }

  double _calculateFreshnessPercent(DateTime? date) {
    if (date == null) return 1.0;
    final DateTime now = DateTime.now();
    final int daysLeft = date.difference(now).inDays;
    if (daysLeft <= 0) return 0.0;
    const int maxDays = 14; 
    return (daysLeft / maxDays).clamp(0.0, 1.0);
  }

  Color _getRingColor(DateTime? date) {
    if (date == null) return AppTheme.primaryGreen;
    final DateTime now = DateTime.now();
    final int diff = date.difference(now).inDays;
    if (diff < 0) return AppTheme.errorRed;
    if (diff <= 3) return Colors.orange;
    return AppTheme.primaryGreen;
  }

  Color _getExpirationTextColor(DateTime date) {
    final DateTime now = DateTime.now();
    final int diff = date.difference(now).inDays;
    if (diff < 0) return AppTheme.errorRed;
    if (diff <= 3) return Colors.orange;
    return Colors.grey[600]!;
  }

  String _formatExpirationText(DateTime date) {
    final DateTime now = DateTime.now();
    final int diff = date.difference(now).inDays;
    if (diff < 0) return 'Просрочено ${-diff} дн.';
    if (diff == 0) return 'Истекает сегодня';
    if (diff == 1) return 'Истекает завтра';
    return 'До ${date.day}.${date.month}';
  }

  Widget _buildTabs(int expiredCount) {
    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {}, 
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen,
                  borderRadius: BorderRadius.circular(25),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Мои продукты', 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            width: expiredCount > 0 ? MediaQuery.of(context).size.width * 0.35 : 0,
            child: expiredCount > 0
                ? GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (context, animation, secondaryAnimation) => 
                              const ExpiredProductsScreen(),
                          transitionsBuilder: (context, animation, secondaryAnimation, child) {
                            const begin = Offset(1.0, 0.0);
                            const end = Offset.zero;
                            const curve = Curves.easeInOutCubic;
                            var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                            return SlideTransition(position: animation.drive(tween), child: child);
                          },
                          transitionDuration: const Duration(milliseconds: 300),
                        ),
                      );
                    },
                    child: Container(
                      height: 50,
                      margin: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
                      ),
                      alignment: Alignment.center,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          FadeTransition(
                            opacity: _tabOpacity,
                            child: const Text('Просроченные', style: TextStyle(color: AppTheme.errorRed, fontWeight: FontWeight.bold, fontSize: 14)),
                          ),
                          if (expiredCount > 0)
                            Positioned(
                              right: 8, top: 8,
                              child: ScaleTransition(
                                scale: _tabOpacity,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(color: AppTheme.errorRed, shape: BoxShape.circle),
                                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                  child: Text('$expiredCount', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Поиск продукта...',
        prefixIcon: const Icon(Icons.search, color: Colors.grey),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(icon: const Icon(Icons.clear), onPressed: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                });
              })
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        filled: true,
        fillColor: Colors.grey[100],
      ),
      onChanged: (val) {
        if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
        _debounceTimer = Timer(const Duration(milliseconds: 200), () {
          if (mounted) setState(() => _searchQuery = val);
        });
      },
    );
  }

  Widget _buildSelectionBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppTheme.primaryGreen.withOpacity(0.1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Выбрано: ${_selectedProductIds.length}'),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isSelectionMode = false;
                _selectedProductIds.clear();
              });
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            child: const Text('Удалить', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        height: 80,
        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.shopping_basket_outlined, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('Здесь пока пусто', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Добавьте первый продукт'),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => showModalBottomSheet(context: context, builder: (_) => const AddProductDialog()),
            icon: const Icon(Icons.add),
            label: const Text('Добавить продукт'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResultsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 24),
            Text('Ничего не найдено', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[700])),
            const SizedBox(height: 12),
            Text('По запросу "$_searchQuery"', style: TextStyle(color: Colors.grey[600], fontSize: 16), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Text('Проверьте правильность написания\nили попробуйте другой запрос', style: TextStyle(color: Colors.grey[500], fontSize: 14), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  List<String> _sortCategories(List<String> categories) {
    const priority = ['Молочные продукты', 'Мясо и птица', 'Овощи', 'Фрукты', 'Крупы', 'Специи'];
    categories.sort((a, b) {
      final indexA = priority.indexOf(a);
      final indexB = priority.indexOf(b);
      if (indexA == -1 && indexB == -1) return a.compareTo(b);
      if (indexA == -1) return 1;
      if (indexB == -1) return -1;
      return indexA.compareTo(indexB);
    });
    return categories;
  }
}
// lib/screens/all_products_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import 'product_input_form.dart';

class AllProductsScreen extends StatefulWidget {
  const AllProductsScreen({super.key});

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> with TickerProviderStateMixin {
  late TabController _mainTabController;
  TabController? _expiredTabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _mainTabController = TabController(length: 2, vsync: this);
    _updateExpiredTabController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mainTabController.dispose();
    _expiredTabController?.dispose();
    super.dispose();
  }

  void _updateExpiredTabController() {
    final now = DateTime.now();
    final hasExpired = ProductService.products.any((p) => p.expiryDate != null && p.expiryDate!.isBefore(now));
    final newLength = hasExpired ? 2 : 1;

    if (_expiredTabController == null || _expiredTabController!.length != newLength) {
      _expiredTabController?.dispose();
      _expiredTabController = TabController(length: newLength, vsync: this);
    }
  }

  @override
  Widget build(BuildContext context) {
    _updateExpiredTabController();

    final now = DateTime.now();
    final hasExpired = ProductService.products.any((p) => p.expiryDate != null && p.expiryDate!.isBefore(now));
    final hasProducts = ProductService.products.isNotEmpty;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ваши продукты'),
          backgroundColor: Colors.green,
          bottom: TabBar(
            controller: _mainTabController,
            tabs: const [
              Tab(icon: Icon(Icons.add), text: 'Добавить'),
              Tab(icon: Icon(Icons.list), text: 'Список'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _mainTabController,
          children: [
            // Вкладка 1: Добавить — БЕЗ КНОПКИ ОЧИСТИТЬ
            ProductInputForm(
              onProductAdded: (product) {
                ProductService.addProduct(product);
                setState(() {});
                if (_mainTabController.index == 0) {
                  _mainTabController.animateTo(1);
                }
              },
            ),

            // Вкладка 2: Список — С КНОПКОЙ ОЧИСТИТЬ
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Поиск по продуктам или категориям...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(8)),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.toLowerCase();
                      });
                    },
                  ),
                ),

                if (_expiredTabController != null && hasExpired)
                  TabBar(
                    controller: _expiredTabController,
                    tabs: const [
                      Tab(text: 'Актуальные'),
                      Tab(text: 'Просроченные'),
                    ],
                  ),

                Expanded(
                  child: _expiredTabController != null
                      ? TabBarView(
                          controller: _expiredTabController!,
                          children: [
                            _buildActiveProductsTab(now),
                            if (hasExpired) _buildExpiredProductsTab(now),
                          ],
                        )
                      : const Center(child: CircularProgressIndicator()),
                ),

                // Кнопка "Очистить всё" — ТОЛЬКО на экране "Список" и если есть продукты
                if (hasProducts)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Очистить всё?'),
                                content: const Text('Удалить все продукты?'),
                                actions: [
                                  TextButton(
                                    onPressed: Navigator.of(context).pop,
                                    child: const Text('Отмена'),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      ProductService.clearAll(); // ✅ Используем clearAll
                                      if (mounted) setState(() {});
                                      Navigator.of(context).pop();
                                    },
                                    child: const Text('Удалить всё'),
                                  ),
                                ],
                              ),
                            );
                          },
                          icon: const Icon(Icons.delete_forever, color: Colors.red),
                          label: const Text('Очистить всё', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Map<String, List<Product>> _groupProductsByCategory(List<Product> products) {
    final Map<String, List<Product>> grouped = {};
    for (final product in products) {
      final category = product.category;
      grouped.putIfAbsent(category, () => []).add(product);
    }
    return grouped;
  }

  Widget _buildActiveProductsTab(DateTime now) {
    final activeProducts = ProductService.products
        .where((p) => p.expiryDate == null || !p.expiryDate!.isBefore(now))
        .toList();

    final filtered = _searchQuery.isEmpty
        ? activeProducts
        : activeProducts.where((p) {
            final nameMatch = p.name.toLowerCase().contains(_searchQuery);
            final categoryMatch = p.category.toLowerCase().contains(_searchQuery);
            return nameMatch || categoryMatch;
          }).toList();

    if (filtered.isEmpty) {
      return const Center(
        child: Text(
          'Нет актуальных продуктов',
          style: TextStyle(fontSize: 18, color: Colors.grey),
        ),
      );
    }

    final grouped = _groupProductsByCategory(filtered);
    final sortedCategories = grouped.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: sortedCategories.length,
      itemBuilder: (context, index) {
        final category = sortedCategories[index];
        final products = grouped[category]!..sort((a, b) => a.name.compareTo(b.name));
        return _buildCollapsibleCategory(category, products, now, isExpired: false);
      },
    );
  }

  Widget _buildExpiredProductsTab(DateTime now) {
    final expiredProducts = ProductService.products
        .where((p) => p.expiryDate != null && p.expiryDate!.isBefore(now))
        .toList();

    final filtered = _searchQuery.isEmpty
        ? expiredProducts
        : expiredProducts.where((p) {
            final nameMatch = p.name.toLowerCase().contains(_searchQuery);
            final categoryMatch = p.category.toLowerCase().contains(_searchQuery);
            return nameMatch || categoryMatch;
          }).toList();

    if (filtered.isEmpty) {
      return const Center(child: Text('Нет просроченных', style: TextStyle(color: Colors.grey)));
    }

    final grouped = _groupProductsByCategory(filtered);
    final sortedCategories = grouped.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: sortedCategories.length,
      itemBuilder: (context, index) {
        final category = sortedCategories[index];
        final products = grouped[category]!..sort((a, b) => a.name.compareTo(b.name));
        return _buildCollapsibleCategory(category, products, now, isExpired: true);
      },
    );
  }

  Widget _buildCollapsibleCategory(String category, List<Product> products, DateTime now, {bool isExpired = false}) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ExpansionTile(
        title: Text(category),
        subtitle: Text('${products.length} ${_getProductCountLabel(products.length)}'),
        initiallyExpanded: products.length <= 3,
        children: products.map((product) {
          return ListTile(
            key: ObjectKey(product), // ✅ Ключ для корректного удаления
            leading: isExpired
                ? const Icon(Icons.warning, color: Colors.red)
                : const Icon(Icons.kitchen, color: Colors.green),
            title: Text(product.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${product.amount.toStringAsFixed(product.amount == product.amount.toInt() ? 0 : 1)} ${product.unit}'),
                if (isExpired)
                  Text('Просрочено: ${DateFormat('dd.MM.yyyy').format(product.expiryDate!)}')
                else if (product.expiryDate != null)
                  Text('До ${DateFormat('dd.MM.yyyy').format(product.expiryDate!)}')
                else
                  const Text('Без срока'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Кнопка "-"
                IconButton(
                  icon: const Icon(Icons.remove, size: 18),
                  onPressed: () {
                    if (product.amount > 1) {
                      final updated = Product(
                        name: product.name,
                        amount: product.amount - 1,
                        unit: product.unit,
                        expiryDate: product.expiryDate,
                        category: product.category,
                      );
                      final index = ProductService.products.indexOf(product);
                      if (index != -1) {
                        ProductService.updateProductAt(index, updated);
                        setState(() {});
                      }
                    }
                  },
                  tooltip: 'Уменьшить количество',
                ),
                // Текущее количество
                Text(
                  '${product.amount.toInt()}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                // Кнопка "+"
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () {
                    final updated = Product(
                      name: product.name,
                      amount: product.amount + 1,
                      unit: product.unit,
                      expiryDate: product.expiryDate,
                      category: product.category,
                    );
                    final index = ProductService.products.indexOf(product);
                    if (index != -1) {
                      ProductService.updateProductAt(index, updated);
                      setState(() {});
                    }
                  },
                  tooltip: 'Увеличить количество',
                ),
                // Кнопка удаления
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                  onPressed: () {
                    final index = ProductService.products.indexOf(product);
                    if (index != -1) {
                      ProductService.removeProductAt(index); // ✅ Удаление по индексу
                      setState(() {});
                    }
                  },
                  tooltip: 'Удалить',
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getProductCountLabel(int count) {
    if (count % 10 == 1 && count % 100 != 11) {
      return 'продукт';
    } else if (count % 10 >= 2 && count % 10 <= 4 && (count % 100 < 10 || count % 100 >= 20)) {
      return 'продукта';
    } else {
      return 'продуктов';
    }
  }
}
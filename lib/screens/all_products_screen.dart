// lib/screens/all_products_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../services/cloud_product_service.dart';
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
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mainTabController.dispose();
    _expiredTabController?.dispose();
    super.dispose();
  }

  void _updateExpiredTabController(List<Product> products) {
    final now = DateTime.now();
    final hasExpired = products.any((p) => p.expiryDate != null && p.expiryDate!.isBefore(now));
    final newLength = hasExpired ? 2 : 1;

    if (_expiredTabController == null || _expiredTabController!.length != newLength) {
      _expiredTabController?.dispose();
      _expiredTabController = TabController(length: newLength, vsync: this);
    }
  }

  // ✅ НОВЫЙ МЕТОД: редактирование количества по нажатию
  void _showEditAmountDialog(Product product, List<Product> currentProducts) {
    final TextEditingController controller = TextEditingController(
      text: product.amount.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Изменить: ${product.displayName}'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: 'Новое количество',
            suffixText: product.unit,
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim());
              if (value != null && value > 0) {
                // Создаём обновлённый продукт
                final updated = Product(
                  baseType: product.baseType,
                  brand: product.brand,
                  amount: value,
                  unit: product.unit,
                  expiryDate: product.expiryDate,
                  category: product.category,
                );
                
                // Обновляем список продуктов
                final updatedProducts = List<Product>.from(currentProducts);
                final index = updatedProducts.indexWhere((p) => 
                  p.baseType == product.baseType &&
                  p.brand == product.brand &&
                  p.unit == product.unit &&
                  p.expiryDate == product.expiryDate
                );
                if (index != -1) {
                  updatedProducts[index] = updated;
                  CloudProductService.updateProducts(updatedProducts);
                }
              }
              Navigator.of(context).pop();
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Product>>(
      stream: CloudProductService.getProductsStream(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final products = snapshot.data!;
        _updateExpiredTabController(products);

        final now = DateTime.now();
        final hasExpired = products.any((p) => p.expiryDate != null && p.expiryDate!.isBefore(now));
        final hasProducts = products.isNotEmpty;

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
                  onProductAdded: (product) async {
                    final currentProducts = await CloudProductService.getProductsStream().first;
                    final updatedProducts = List<Product>.from(currentProducts)..add(product);
                    await CloudProductService.updateProducts(updatedProducts);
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
                                _buildActiveProductsTab(products, now),
                                if (hasExpired) _buildExpiredProductsTab(products, now),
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
                                        onPressed: () async {
                                          await CloudProductService.updateProducts([]);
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
      },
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

  Widget _buildActiveProductsTab(List<Product> allProducts, DateTime now) {
    final activeProducts = allProducts
        .where((p) => p.expiryDate == null || !p.expiryDate!.isBefore(now))
        .toList();

    final filtered = _searchQuery.isEmpty
        ? activeProducts
        : activeProducts.where((p) {
            final nameMatch = p.displayName.toLowerCase().contains(_searchQuery);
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
        final products = grouped[category]!..sort((a, b) => a.displayName.compareTo(b.displayName));
        return _buildCollapsibleCategory(category, products, allProducts, now, isExpired: false);
      },
    );
  }

  Widget _buildExpiredProductsTab(List<Product> allProducts, DateTime now) {
    final expiredProducts = allProducts
        .where((p) => p.expiryDate != null && p.expiryDate!.isBefore(now))
        .toList();

    final filtered = _searchQuery.isEmpty
        ? expiredProducts
        : expiredProducts.where((p) {
            final nameMatch = p.displayName.toLowerCase().contains(_searchQuery);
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
        final products = grouped[category]!..sort((a, b) => a.displayName.compareTo(b.displayName));
        return _buildCollapsibleCategory(category, products, allProducts, now, isExpired: true);
      },
    );
  }

  Widget _buildCollapsibleCategory(String category, List<Product> products, List<Product> allProducts, DateTime now, {bool isExpired = false}) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ExpansionTile(
        title: Text(category),
        subtitle: Text('${products.length} ${_getProductCountLabel(products.length)}'),
        initiallyExpanded: products.length <= 3,
        children: products.map((product) {
          return ListTile(
            key: ObjectKey(product),
            leading: isExpired
                ? const Icon(Icons.warning, color: Colors.red)
                : const Icon(Icons.kitchen, color: Colors.green),
            title: Text(product.displayName),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ РЕДАКТИРУЕМОЕ КОЛИЧЕСТВО — ПОДЧЁРКНУТОЕ
                GestureDetector(
                  onTap: () => _showEditAmountDialog(product, allProducts),
                  child: Text(
                    '${product.amount.toStringAsFixed(product.amount == product.amount.toInt() ? 0 : 1)} ${product.unit}',
                    style: const TextStyle(decoration: TextDecoration.underline, color: Colors.blue),
                  ),
                ),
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
                IconButton(
                  icon: const Icon(Icons.remove, size: 18),
                  onPressed: () {
                    if (product.amount > 0.1) {
                      final updated = Product(
                        baseType: product.baseType,
                        brand: product.brand,
                        amount: product.amount - 1,
                        unit: product.unit,
                        expiryDate: product.expiryDate,
                        category: product.category,
                      );
                      final updatedProducts = List<Product>.from(allProducts);
                      final index = updatedProducts.indexWhere((p) => 
                        p.baseType == product.baseType &&
                        p.brand == product.brand &&
                        p.unit == product.unit &&
                        p.expiryDate == product.expiryDate
                      );
                      if (index != -1) {
                        updatedProducts[index] = updated;
                        CloudProductService.updateProducts(updatedProducts);
                      }
                    }
                  },
                  tooltip: 'Уменьшить количество',
                ),
                Text(
                  '${product.amount.toInt()}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () {
                    final updated = Product(
                      baseType: product.baseType,
                      brand: product.brand,
                      amount: product.amount + 1,
                      unit: product.unit,
                      expiryDate: product.expiryDate,
                      category: product.category,
                    );
                    final updatedProducts = List<Product>.from(allProducts);
                    final index = updatedProducts.indexWhere((p) => 
                      p.baseType == product.baseType &&
                      p.brand == product.brand &&
                      p.unit == product.unit &&
                      p.expiryDate == product.expiryDate
                    );
                    if (index != -1) {
                      updatedProducts[index] = updated;
                      CloudProductService.updateProducts(updatedProducts);
                    }
                  },
                  tooltip: 'Увеличить количество',
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                  onPressed: () {
                    final updatedProducts = allProducts.where((p) => 
                      !(p.baseType == product.baseType &&
                        p.brand == product.brand &&
                        p.unit == product.unit &&
                        p.expiryDate == product.expiryDate)
                    ).toList();
                    CloudProductService.updateProducts(updatedProducts);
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
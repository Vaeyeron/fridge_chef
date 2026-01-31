import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product_input_form.dart';

class AllProductsScreen extends StatefulWidget {
  const AllProductsScreen({super.key});

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Категории продуктов
  static const Map<String, IconData> _categories = {
    'Молочные продукты': Icons.local_drink,
    'Мясо и рыба': Icons.fastfood,
    'Овощи и фрукты': Icons.grain,
    'Бакалея': Icons.shopping_bag,
    'Напитки': Icons.wine_bar,
    'Сладости': Icons.cake,
    'Специи и приправы': Icons.spa,
    'Хлебобулочные': Icons.bakery_dining,
    'Замороженные': Icons.ac_unit,
    'Другое': Icons.category,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои продукты'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _showAddProductForm(),
            tooltip: 'Добавить продукт',
          ),
        ],
      ),
      body: Column(
        children: [
          // Поле поиска
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Поиск продуктов...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.green.shade400),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.green.shade600, width: 2),
                ),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),

          // Список продуктов с категориями
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseAuth.instance.currentUser != null
                  ? FirebaseFirestore.instance
                      .collection('users')
                      .doc(FirebaseAuth.instance.currentUser!.uid)
                      .collection('products')
                      .snapshots()
                  : Stream.empty(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                List<ProductItem> allProducts = [];
                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  allProducts = _parseProducts(snapshot.data!.docs);
                }

                // Применяем поиск
                final searchLower = _searchQuery.toLowerCase().trim();
                List<ProductItem> filteredProducts = allProducts;
                
                if (searchLower.isNotEmpty) {
                  filteredProducts = allProducts
                      .where((p) => p.fullName.toLowerCase().contains(searchLower))
                      .toList();
                }

                // Группируем по категориям
                final categorizedProducts = _groupProductsByCategory(filteredProducts);
                final expiredProducts = filteredProducts.where((p) => p.isExpired).toList();
                final hasExpiredProducts = expiredProducts.isNotEmpty;

                return DefaultTabController(
                  length: hasExpiredProducts ? 2 : 1,
                  child: Column(
                    children: [
                      if (hasExpiredProducts)
                        Container(
                          color: Colors.green[50],
                          child: TabBar(
                            indicatorColor: Colors.green,
                            labelColor: Colors.green,
                            unselectedLabelColor: Colors.grey,
                            tabs: const [
                              Tab(text: 'Все продукты'),
                              Tab(text: 'Просроченные'),
                            ],
                          ),
                        ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildProductList(categorizedProducts, isExpiredList: false),
                            if (hasExpiredProducts) 
                              _buildExpiredProductList(expiredProducts),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddProductForm() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProductInputForm()),
    );
  }

  List<ProductItem> _parseProducts(List<QueryDocumentSnapshot> docs) {
    return docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final fullName = data['full_name'] as String? ?? 'Без названия';
      final baseName = data['base_name'] as String? ?? fullName;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
      final unit = data['unit'] as String? ?? 'шт';
      final expiryDate = data['expiry_date'] as Timestamp?; // ← ДОБАВЛЕНО
      
      return ProductItem(
        id: doc.id,
        fullName: fullName,
        baseName: baseName,
        amount: amount,
        unit: unit,
        expiryDate: expiryDate, // ← ДОБАВЛЕНО
      );
    }).toList();
  }

  // Определяем категорию по названию продукта
  String _determineCategory(String productName) {
    final lowerName = productName.toLowerCase();
    
    if (lowerName.contains('молоко') || 
        lowerName.contains('сыр') || 
        lowerName.contains('йогурт') || 
        lowerName.contains('творог') || 
        lowerName.contains('сливки') || 
        lowerName.contains('кефир')) {
      return 'Молочные продукты';
    }
    
    if (lowerName.contains('мясо') || 
        lowerName.contains('курица') || 
        lowerName.contains('говядина') || 
        lowerName.contains('свинина') || 
        lowerName.contains('рыба') || 
        lowerName.contains('морепродукты') || 
        lowerName.contains('яйцо')) {
      return 'Мясо и рыба';
    }
    
    if (lowerName.contains('яблоко') || 
        lowerName.contains('банан') || 
        lowerName.contains('апельсин') || 
        lowerName.contains('картофель') || 
        lowerName.contains('морковь') || 
        lowerName.contains('лук') || 
        lowerName.contains('чеснок') || 
        lowerName.contains('огурец') || 
        lowerName.contains('помидор') || 
        lowerName.contains('капуста') || 
        lowerName.contains('овощ') || 
        lowerName.contains('фрукт')) {
      return 'Овощи и фрукты';
    }
    
    if (lowerName.contains('мука') || 
        lowerName.contains('сахар') || 
        lowerName.contains('соль') || 
        lowerName.contains('рис') || 
        lowerName.contains('гречка') || 
        lowerName.contains('макароны') || 
        lowerName.contains('крупа') || 
        lowerName.contains('масло') || 
        lowerName.contains('уксус') || 
        lowerName.contains('соус')) {
      return 'Бакалея';
    }
    
    if (lowerName.contains('вода') || 
        lowerName.contains('сок') || 
        lowerName.contains('чай') || 
        lowerName.contains('кофе') || 
        lowerName.contains('газировка') || 
        lowerName.contains('напиток')) {
      return 'Напитки';
    }
    
    if (lowerName.contains('шоколад') || 
        lowerName.contains('печенье') || 
        lowerName.contains('конфета') || 
        lowerName.contains('торт') || 
        lowerName.contains('выпечка') || 
        lowerName.contains('сладость')) {
      return 'Сладости';
    }
    
    if (lowerName.contains('перец') || 
        lowerName.contains('соль') || 
        lowerName.contains('укроп') || 
        lowerName.contains('петрушка') || 
        lowerName.contains('базилик') || 
        lowerName.contains('кориандр') || 
        lowerName.contains('куркума') || 
        lowerName.contains('специя') || 
        lowerName.contains('приправа')) {
      return 'Специи и приправы';
    }
    
    if (lowerName.contains('хлеб') || 
        lowerName.contains('булка') || 
        lowerName.contains('батон') || 
        lowerName.contains('лаваш') || 
        lowerName.contains('лепешка')) {
      return 'Хлебобулочные';
    }
    
    if (lowerName.contains('заморозка') || 
        lowerName.contains('мороженое') || 
        lowerName.contains('пельмени') || 
        lowerName.contains('вареники') || 
        lowerName.contains('замороженный')) {
      return 'Замороженные';
    }
    
    return 'Другое';
  }

  // Группируем продукты по категориям
  Map<String, List<ProductItem>> _groupProductsByCategory(List<ProductItem> products) {
    final Map<String, List<ProductItem>> grouped = {};
    
    for (final product in products) {
      if (!product.isExpired) { // Только не просроченные
        final category = _determineCategory(product.fullName);
        grouped.putIfAbsent(category, () => []).add(product);
      }
    }
    
    return grouped;
  }

  Widget _buildProductList(Map<String, List<ProductItem>> categorizedProducts, {required bool isExpiredList}) {
    if (categorizedProducts.isEmpty) {
      return Center(
        child: Text(
          'Список продуктов пуст',
          style: const TextStyle(color: Colors.grey),
        ),
      );
    }

    // Сортируем категории в нужном порядке
    final sortedCategories = _categories.keys
        .where((category) => categorizedProducts.containsKey(category))
        .toList();

    return ListView.builder(
      itemCount: sortedCategories.length,
      itemBuilder: (context, index) {
        final category = sortedCategories[index];
        final products = categorizedProducts[category]!;
        
        return _buildCollapsibleCategory(category, products);
      },
    );
  }

  Widget _buildExpiredProductList(List<ProductItem> expiredProducts) {
    if (expiredProducts.isEmpty) {
      return const Center(
        child: Text('Нет просроченных продуктов', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      itemCount: expiredProducts.length,
      itemBuilder: (context, i) {
        final product = expiredProducts[i];
        
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          color: Colors.red[50],
          child: ListTile(
            title: Text(
              product.fullName,
              style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.red),
            ),
            subtitle: Text('${product.amount} ${product.unit}${product.expiryInfo}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 18),
                  onPressed: () async {
                    final newAmount = product.amount - 1;
                    if (newAmount <= 0) {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(FirebaseAuth.instance.currentUser!.uid)
                          .collection('products')
                          .doc(product.id)
                          .delete();
                    } else {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(FirebaseAuth.instance.currentUser!.uid)
                          .collection('products')
                          .doc(product.id)
                          .update({'amount': newAmount});
                    }
                  },
                ),
                
                GestureDetector(
                  onTap: () => _showEditAmountDialog(context, product),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${product.amount.toStringAsFixed(product.amount % 1 == 0 ? 0 : 2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .collection('products')
                        .doc(product.id)
                        .update({'amount': FieldValue.increment(1)});
                  },
                ),
                
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                  onPressed: () {
                    FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .collection('products')
                        .doc(product.id)
                        .delete();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCollapsibleCategory(String category, List<ProductItem> products) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ExpansionTile(
        title: Row(
          children: [
            Icon(_categories[category]!, color: Colors.green, size: 20),
            const SizedBox(width: 8),
            Text(category),
          ],
        ),
        subtitle: Text('${products.length} ${_getProductCountLabel(products.length)}'),
        initiallyExpanded: products.length <= 3,
        children: products.map((product) {
          return ListTile(
            key: ObjectKey(product),
            title: Text(
              product.fullName,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('${product.amount} ${product.unit}${product.expiryInfo}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 18),
                  onPressed: () async {
                    final newAmount = product.amount - 1;
                    if (newAmount <= 0) {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(FirebaseAuth.instance.currentUser!.uid)
                          .collection('products')
                          .doc(product.id)
                          .delete();
                    } else {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(FirebaseAuth.instance.currentUser!.uid)
                          .collection('products')
                          .doc(product.id)
                          .update({'amount': newAmount});
                    }
                  },
                ),
                
                GestureDetector(
                  onTap: () => _showEditAmountDialog(context, product),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${product.amount.toStringAsFixed(product.amount % 1 == 0 ? 0 : 2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .collection('products')
                        .doc(product.id)
                        .update({'amount': FieldValue.increment(1)});
                  },
                ),
                
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                  onPressed: () {
                    FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .collection('products')
                        .doc(product.id)
                        .delete();
                  },
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getProductCountLabel(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'продукт';
    if (count % 10 >= 2 && count % 10 <= 4 && (count % 100 < 10 || count % 100 >= 20)) return 'продукта';
    return 'продуктов';
  }

  void _showEditAmountDialog(BuildContext context, ProductItem product) {
    final TextEditingController controller = TextEditingController(
      text: product.amount.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Изменить количество: ${product.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Количество (${product.unit})',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            // Единицы измерения (ТОЛЬКО кг, л, шт)
            DropdownButtonFormField<String>(
              value: product.unit,
              items: const [
                DropdownMenuItem(value: 'кг', child: Text('кг')),
                DropdownMenuItem(value: 'л', child: Text('л')),
                DropdownMenuItem(value: 'шт', child: Text('шт')),
              ],
              onChanged: null, // Нельзя менять единицу для существующего продукта
              decoration: InputDecoration(
                labelText: 'Единица измерения',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final input = controller.text.trim();
              if (input.isEmpty) {
                Navigator.pop(context);
                return;
              }
              
              final newAmount = double.tryParse(input);
              if (newAmount == null || newAmount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Введите корректное количество (> 0)')),
                );
                return;
              }
              
              if (newAmount <= 0) {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .collection('products')
                    .doc(product.id)
                    .delete();
              } else {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .collection('products')
                    .doc(product.id)
                    .update({'amount': newAmount});
              }
              
              Navigator.pop(context);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}

class ProductItem {
  final String id;
  final String fullName;
  final String baseName;
  final double amount;
  final String unit;
  final Timestamp? expiryDate; // ← ДОБАВЛЕНО

  ProductItem({
    required this.id,
    required this.fullName,
    required this.baseName,
    required this.amount,
    required this.unit,
    this.expiryDate, // ← ДОБАВЛЕНО
  });

  bool get isExpired {
    if (expiryDate == null) return false;
    return expiryDate!.toDate().isBefore(DateTime.now());
  }

  String get expiryInfo {
    if (expiryDate == null) return '';
    final diff = expiryDate!.toDate().difference(DateTime.now()).inDays;
    if (diff < 0) {
      return ' (просрочен ${(-diff).toString()} дн.)';
    } else if (diff == 0) {
      return ' (истекает сегодня)';
    } else if (diff <= 7) {
      return ' (осталось $diff дн.)';
    }
    return '';
  }
}
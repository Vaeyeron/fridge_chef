import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product_input_form.dart';
import '../models/product_item.dart';

class AllProductsScreen extends StatefulWidget {
  const AllProductsScreen({super.key});

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  static const Map<String, IconData> _categories = {
    'Молочные продукты': Icons.local_drink,
    'Мясо и рыба': Icons.fastfood,
    'Яйца': Icons.egg,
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
      body: FutureBuilder<Stream<QuerySnapshot>>(
        future: _loadProductsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('Ошибка загрузки данных'));
          }

          final productsStream = snapshot.data!;
          return StreamBuilder<QuerySnapshot>(
            stream: productsStream,
            builder: (context, streamSnapshot) {
              if (streamSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              List<ProductItem> allProducts = [];
              if (streamSnapshot.hasData && streamSnapshot.data!.docs.isNotEmpty) {
                allProducts = _parseProducts(streamSnapshot.data!.docs);
              }

              final searchLower = _searchQuery.toLowerCase().trim();
              List<ProductItem> filteredProducts = allProducts;
              
              if (searchLower.isNotEmpty) {
                filteredProducts = allProducts
                    .where((p) => p.fullName.toLowerCase().contains(searchLower))
                    .toList();
              }

              final categorizedProducts = _groupProductsByCategory(filteredProducts);
              final expiredProducts = filteredProducts.where((p) => p.isExpired).toList();
              final hasExpiredProducts = expiredProducts.isNotEmpty;

              return DefaultTabController(
                length: hasExpiredProducts ? 2 : 1,
                child: Column(
                  children: [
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
          );
        },
      ),
    );
  }

  void _showAddProductForm() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProductInputForm()),
    );
  }

  Future<Stream<QuerySnapshot>> _loadProductsStream() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.empty();
    }
    
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
          
      final familyCode = userDoc.data()?['family_code'] as String?;
      
      if (familyCode != null) {
        return FirebaseFirestore.instance
            .collection('families')
            .doc(familyCode)
            .collection('products')
            .snapshots();
      } else {
        return FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('products')
            .snapshots();
      }
    } catch (e) {
      return Stream.empty();
    }
  }

  List<ProductItem> _parseProducts(List<QueryDocumentSnapshot> docs) {
    return docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final fullName = data['full_name'] as String? ?? 'Без названия';
      final baseName = data['base_name'] as String? ?? fullName;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
      final unit = data['unit'] as String? ?? 'шт';
      final expiryDate = (data['expiry_date'] as Timestamp?)?.toDate();
      
      return ProductItem(
        id: doc.id,
        fullName: fullName,
        baseName: baseName,
        amount: amount,
        unit: unit,
        expiryDate: expiryDate,
      );
    }).toList();
  }

  String _determineCategory(String productName) {
    final lowerName = productName.toLowerCase();
    
    if (lowerName.contains('яйцо') || lowerName.contains('яйца')) {
      return 'Яйца';
    }
    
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
        lowerName.contains('морепродукты')) {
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

  Map<String, List<ProductItem>> _groupProductsByCategory(List<ProductItem> products) {
    final Map<String, List<ProductItem>> grouped = {};
    
    for (final product in products) {
      if (!product.isExpired) {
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
                      await _deleteProduct(product);
                    } else {
                      await _updateProductAmount(product, newAmount);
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
                    await _updateProductAmount(product, product.amount + 1);
                  },
                ),
                
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                  onPressed: () {
                    _deleteProduct(product);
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
                      await _deleteProduct(product);
                    } else {
                      await _updateProductAmount(product, newAmount);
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
                    await _updateProductAmount(product, product.amount + 1);
                  },
                ),
                
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                  onPressed: () {
                    _deleteProduct(product);
                  },
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _updateProductAmount(ProductItem product, double newAmount) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
        
    final familyCode = userDoc.data()?['family_code'] as String?;
    
    if (familyCode != null) {
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .collection('products')
          .doc(product.id)
          .update({'amount': newAmount});
    } else {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('products')
          .doc(product.id)
          .update({'amount': newAmount});
    }
  }

  Future<void> _deleteProduct(ProductItem product) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
        
    final familyCode = userDoc.data()?['family_code'] as String?;
    
    if (familyCode != null) {
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .collection('products')
          .doc(product.id)
          .delete();
    } else {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('products')
          .doc(product.id)
          .delete();
    }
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
            DropdownButtonFormField<String>(
              value: product.unit,
              items: const [
                DropdownMenuItem(value: 'кг', child: Text('кг')),
                DropdownMenuItem(value: 'л', child: Text('л')),
                DropdownMenuItem(value: 'шт', child: Text('шт')),
              ],
              onChanged: null,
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
                await _deleteProduct(product);
              } else {
                await _updateProductAmount(product, newAmount);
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
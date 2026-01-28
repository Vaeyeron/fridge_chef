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
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // ← Количество табов
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Мои продукты'),
          backgroundColor: Colors.green,
          actions: [
            IconButton(
              icon: const Icon(Icons.add, color: Colors.white),
              onPressed: () => _showAddProductForm(),
              tooltip: 'Добавить продукт',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Все продукты'),
              Tab(text: 'Просроченные'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAllProductsTab(),     // ← Все продукты
            _buildExpiredProductsTab(),  // ← Просроченные
          ],
        ),
      ),
    );
  }

  void _showAddProductForm() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProductInputForm()),
    );
  }

  Widget _buildAllProductsTab() {
    return StreamBuilder<QuerySnapshot>(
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

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('Список продуктов пуст', style: TextStyle(color: Colors.grey)),
          );
        }

        final products = snapshot.data!.docs;
        final allProducts = _parseProducts(products);
        return _buildProductList(allProducts, context);
      },
    );
  }

  Widget _buildExpiredProductsTab() {
    return StreamBuilder<QuerySnapshot>(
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

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('Список продуктов пуст', style: TextStyle(color: Colors.grey)),
          );
        }

        final products = snapshot.data!.docs;
        final allProducts = _parseProducts(products);
        final expiredProducts = allProducts.where((p) => p.isExpired).toList();

        if (expiredProducts.isEmpty) {
          return const Center(
            child: Text('Нет просроченных продуктов', style: TextStyle(color: Colors.grey)),
          );
        }
        return _buildProductList(expiredProducts, context);
      },
    );
  }

  List<ProductItem> _parseProducts(List<QueryDocumentSnapshot> docs) {
    return docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final name = data['name'] as String? ?? 'Без названия';
      final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
      final unit = data['unit'] as String? ?? 'шт';
      final expiryDate = (data['expiry_date'] as Timestamp?)?.toDate();
      
      return ProductItem(
        id: doc.id,
        name: name,
        amount: amount,
        unit: unit,
        expiryDate: expiryDate,
      );
    }).toList();
  }

  Widget _buildProductList(List<ProductItem> products, BuildContext context) {
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, i) {
        final product = products[i];
        final isExpired = product.isExpired;
        
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          color: isExpired ? Colors.red[50] : null,
          child: ListTile(
            title: Text(
              product.name,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: isExpired ? Colors.red : null,
              ),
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
                Text('${product.amount.toInt()}'),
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
}

// Модель продукта для удобства
class ProductItem {
  final String id;
  final String name;
  final double amount;
  final String unit;
  final DateTime? expiryDate;

  ProductItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.unit,
    this.expiryDate,
  });

  bool get isExpired {
    if (expiryDate == null) return false;
    return expiryDate!.isBefore(DateTime.now());
  }

  String get expiryInfo {
    if (expiryDate == null) return '';
    final diff = expiryDate!.difference(DateTime.now()).inDays;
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
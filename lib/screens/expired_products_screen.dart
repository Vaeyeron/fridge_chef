// lib/screens/expired_products_screen.dart
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import 'package:intl/intl.dart'; // для формата даты

class ExpiredProductsScreen extends StatefulWidget {
  const ExpiredProductsScreen({super.key});

  @override
  State<ExpiredProductsScreen> createState() => _ExpiredProductsScreenState();
}

class _ExpiredProductsScreenState extends State<ExpiredProductsScreen> {
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final expiredProducts = ProductService.products
        .where((p) => p.expiryDate != null && p.expiryDate!.isBefore(now))
        .toList();

    if (expiredProducts.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Просроченные'),
          backgroundColor: Colors.red,
        ),
        body: const Center(
          child: Text('Нет просроченных продуктов', style: TextStyle(fontSize: 18)),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Просроченные'),
        backgroundColor: Colors.red,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: expiredProducts.length,
        itemBuilder: (context, index) {
          final product = expiredProducts[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            color: Colors.red[50],
            child: ListTile(
              leading: const Icon(Icons.warning, color: Colors.red),
              title: Text('${product.name} — ${product.amount.toStringAsFixed(product.amount == product.amount.toInt() ? 0 : 1)} ${product.unit}'),
              subtitle: Text('Срок: ${product.expiryDate?.toLocal().day}.${product.expiryDate?.toLocal().month}.${product.expiryDate?.toLocal().year}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () async {
                  await ProductService.removeProduct(product);
                  if (mounted) {
                    setState(() {});
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
// lib/services/product_service.dart

import 'dart:convert';
import 'package:flutter/services.dart'; // ← для rootBundle
import 'package:shared_preferences/shared_preferences.dart'; // ← для SharedPreferences
import '../models/product.dart';

class ProductService {
  static List<Product> _products = [];
  static List<String> _allFoodItems = [];

  static List<Product> get products => List.unmodifiable(_products);
  static List<String> get allFoodItems => List.unmodifiable(_allFoodItems);

  static Future<void> loadAllFoodItems() async {
    final String data = await rootBundle.loadString('assets/data/all_food_items.txt');
    _allFoodItems = data.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  static Future<void> loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final productJsons = prefs.getStringList('user_products_v2');

    if (productJsons != null) {
      _products.clear();
      for (var jsonStr in productJsons) {
        final json = jsonDecode(jsonStr);
        _products.add(Product.fromJson(json));
      }
    }
  }

  static void addProduct(Product product) {
    _products.add(product);
    _saveProducts(); // ✅ Вызов сохранения
  }

  static Future<void> removeProduct(Product product) async {
    _products.remove(product);
    await _saveProducts(); // ✅ Сохраняем после удаления
  }

  static Future<void> clear() async {
    _products.clear();
    await _saveProducts(); // ✅ Очищаем и сохраняем
  }

  // ✅ НОВЫЙ МЕТОД: сохранение продуктов
  static Future<void> _saveProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final productJsons = _products.map((p) => jsonEncode(p.toJson())).toList();
    await prefs.setStringList('user_products_v2', productJsons);
  }
}
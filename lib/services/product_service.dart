// lib/services/product_service.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';

class ProductService {
  static final List<Product> _products = [];
  static List<Product> get products => List.unmodifiable(_products);

  static final List<String> allFoodItems = [
    'молоко',
    'яйцо',
    'сыр',
    'творог',
    'кефир',
    'сметана',
    'ряженка',
    'йогурт',
    'масло сливочное',
    'масло растительное',
    'соль',
    'сахар',
    'вода',
    'мука',
    'рис',
    'гречка',
    'овсянка',
    'картофель',
    'лук',
    'чеснок',
    'морковь',
    'капуста',
    'помидор',
    'огурец',
    'перец болгарский',
    'курица',
    'говядина',
    'свинина',
    'рыба',
    'фарш мясной',
    'макароны',
    'хлеб',
    'укроп',
    'петрушка',
    'уксус',
    'лавровый лист',
    'перец чёрный',
  ];

  // Загрузка при старте
  static Future<void> loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('products');
    if (jsonString != null) {
      final List<dynamic> jsonList = json.decode(jsonString);
      _products.clear();
      _products.addAll(jsonList.map((e) => Product.fromJson(e as Map<String, dynamic>)));
    }
  }

  // Сохранение после любого изменения
  static Future<void> _saveProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = _products.map((p) => p.toJson()).toList();
    final jsonString = json.encode(jsonList);
    await prefs.setString('products', jsonString);
  }

  // Добавить продукт
  static Future<void> addProduct(Product product) async {
    _products.add(product);
    await _saveProducts();
  }

  // Удалить по индексу
  static Future<void> removeProductAt(int index) async {
    if (index >= 0 && index < _products.length) {
      _products.removeAt(index);
      await _saveProducts();
    }
  }

  // Обновить по индексу
  static Future<void> updateProductAt(int index, Product updated) async {
    if (index >= 0 && index < _products.length) {
      _products[index] = updated;
      await _saveProducts();
    }
  }

  // Очистить всё
  static Future<void> clearAll() async {
    _products.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('products');
  }
}
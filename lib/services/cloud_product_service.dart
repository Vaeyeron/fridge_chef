// lib/services/cloud_product_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class CloudProductService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static String? _familyId;

  static void setFamily(String familyId) {
    _familyId = familyId;
  }

  static Stream<List<Product>> getProductsStream() {
    if (_familyId == null) return Stream.value([]);
    
    return _firestore
        .collection('products')
        .doc(_familyId)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data() as Map<String, dynamic>?;
      final items = data?['items'] as List? ?? [];
      return items.map((e) => Product.fromJson(e)).toList();
    });
  }

  static Future<void> updateProducts(List<Product> products) async {
    if (_familyId == null) return;
    
    final jsonList = products.map((p) => p.toJson()).toList();
    await _firestore.collection('products').doc(_familyId).set({
      'items': jsonList,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/product_item.dart';

class ProductLoader {
  static Future<Map<String, List<ProductItem>>> loadUserProducts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return {};
    
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
          
      final familyCode = userDoc.data()?['family_code'] as String?;
      
      QuerySnapshot productsSnapshot;
      if (familyCode != null) {
        productsSnapshot = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyCode)
            .collection('products')
            .get();
      } else {
        productsSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('products')
            .get();
      }
      
      final products = <String, List<ProductItem>>{};
      for (final doc in productsSnapshot.docs) {
        final product = ProductItem.fromFirestore(doc);
        products.putIfAbsent(product.baseName, () => []).add(product);
      }
      
      return products;
    } catch (e) {
      return {};
    }
  }
}
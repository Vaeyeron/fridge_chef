import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CloudProductService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static String? _familyId;

  static void setFamily(String familyId) {
    _familyId = familyId;
  }

  static Stream<List<Product>> getProductsStream() {
    final user = FirebaseAuth.instance.currentUser!;
    
    if (_familyId != null) {
      // Семейный режим
      return _firestore
          .collection('families')
          .doc(_familyId)
          .collection('products')
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => Product.fromJson(doc.data())).toList());
    } else {
      // Личный режим
      return _firestore
          .collection('users')
          .doc(user.uid)
          .collection('products')
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => Product.fromJson(doc.data())).toList());
    }
  }

  // ✅ НОВЫЙ МЕТОД: добавление продукта
  static Future<void> addProduct(Product product) async {
    final user = FirebaseAuth.instance.currentUser!;
    
    if (_familyId != null) {
      await _firestore
          .collection('families')
          .doc(_familyId)
          .collection('products')
          .add(product.toJson());
    } else {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('products')
          .add(product.toJson());
    }
  }

  static Future<void> updateProducts(List<Product> products) async {
    if (_familyId == null) return;
    
    final jsonList = products.map((p) => p.toJson()).toList();
    await _firestore.collection('families').doc(_familyId).set({
      'items': jsonList,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/product.dart';
import '../../../shared/models/firestore_paths.dart';
import '../../family/presentation/providers/family_provider.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(ref);
});

class ProductRepository {
  final Ref _ref;
  final FirebaseFirestore _firestore;

  ProductRepository(this._ref) : _firestore = FirebaseFirestore.instance;

  /// Получает поток продуктов для текущей семьи или личного аккаунта
  Stream<List<Product>> watchProducts() {
    final familyId = _ref.watch(currentFamilyIdProvider);
    final path = FirestorePaths.productsCollection(familyId: familyId);
    
    return _firestore
        .collection(path)
        .orderBy('categoryId')
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs.map((d) => Product.fromFirestore(d)).toList());
  }

  /// Добавляет продукт.
  Future<void> addProduct(Product product) async {
    final familyId = _ref.read(currentFamilyIdProvider);
    final path = FirestorePaths.productsCollection(familyId: familyId);

    try {
      await _firestore.collection(path).add(product.toFirestore());
    } catch (e) {
      throw Exception('Ошибка сохранения продукта: $e');
    }
  }

  /// ✅ НОВЫЙ МЕТОД: Обновляет существующий продукт
  Future<void> updateProduct(Product product) async {
    final familyId = _ref.read(currentFamilyIdProvider);
    final path = FirestorePaths.productsCollection(familyId: familyId);
    
    await _firestore.collection(path).doc(product.id).update(product.toFirestore());
  }

  /// Обновляет количество существующего продукта
  Future<void> updateQuantity(String productId, double newQuantity) async {
    final familyId = _ref.read(currentFamilyIdProvider);
    final path = FirestorePaths.productsCollection(familyId: familyId);
    final docRef = _firestore.collection(path).doc(productId);

    if (newQuantity <= 0) {
      await docRef.delete();
    } else {
      await docRef.update({'quantityBase': (newQuantity * 1000).toInt()}); // Упрощение для кг
    }
  }

  /// Удаляет продукт по ID
  Future<void> deleteProduct(String productId) async {
    final familyId = _ref.read(currentFamilyIdProvider);
    final path = FirestorePaths.productsCollection(familyId: familyId);
    await _firestore.collection(path).doc(productId).delete();
  }

  /// Мигрирует все личные продукты пользователя в семейную коллекцию по коду семьи.
  Future<void> migratePersonalToFamily(String familyCode) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) throw Exception('Пользователь не авторизован');

    final familyId = await _getFamilyIdByCode(familyCode);
    if (familyId == null) throw Exception('Семья с таким кодом не найдена');

    final personalPath = FirestorePaths.productsCollection(familyId: null); 
    final familyPath = FirestorePaths.productsCollection(familyId: familyId); 

    final personalSnapshot = await _firestore.collection(personalPath).get();
    
    if (personalSnapshot.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in personalSnapshot.docs) {
      final data = doc.data();
      final newDocRef = _firestore.collection(familyPath).doc(); 
      
      batch.set(newDocRef, data);
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  Future<String?> _getFamilyIdByCode(String code) async {
    final snapshot = await _firestore
        .collection(FirestorePaths.familiesCollection())
        .where('code', isEqualTo: code)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return snapshot.docs.first.id;
  }
}
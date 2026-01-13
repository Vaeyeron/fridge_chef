// lib/services/family_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FamilyService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Создать новую семью
  static Future<String> createFamily(String familyName) async {
    final user = _auth.currentUser!;
    final familyRef = _firestore.collection('families').doc();
    await familyRef.set({
      'name': familyName,
      'ownerId': user.uid,
      'members': [user.uid],
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Привязать к пользователю
    await _firestore.collection('users').doc(user.uid).update({
      'familyId': familyRef.id,
    });

    return familyRef.id;
  }

  // Присоединиться к существующей семье
  static Future<void> joinFamily(String familyId) async {
    final user = _auth.currentUser!;
    
    // Проверить существование семьи
    final familyDoc = await _firestore.collection('families').doc(familyId).get();
    if (!familyDoc.exists) throw Exception('Семья не найдена');

    // Добавить пользователя в члены
    await _firestore.collection('families').doc(familyId).update({
      'members': FieldValue.arrayUnion([user.uid]),
    });

    // Привязать к пользователю
    await _firestore.collection('users').doc(user.uid).update({
      'familyId': familyId,
    });
  }

  // Получить информацию о семье
  static Stream<Map<String, dynamic>?> getFamilyStream() {
    final user = _auth.currentUser!;
    return _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .asyncMap((userDoc) async {
      try {
        final familyId = userDoc.data()?['familyId'];
        if (familyId == null) return null;
        
        final familyDoc = await _firestore.collection('families').doc(familyId).get();
        if (!familyDoc.exists) return null;
        
        return {...familyDoc.data()!, 'id': familyId};
      } catch (e) {
        print('Ошибка получения семьи: $e');
        return null;
      }
    });
  }
}
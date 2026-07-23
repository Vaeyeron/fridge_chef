import 'package:firebase_auth/firebase_auth.dart';

class FirestorePaths {
  static String productsCollection({String? familyId}) {
    if (familyId != null) {
      return 'families/$familyId/products';
    } else {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception('Пользователь не авторизован');
      return 'users/$userId/personalProducts';
    }
  }

  static String familiesCollection() {
    return 'families';
  }

  static String recipesCollection() {
    return 'recipes';
  }

  // ✅ ЭТОТ МЕТОД ДОЛЖЕН БЫТЬ ЗДЕСЬ!
  static String cookingSessionsCollection({String? familyId}) {
    if (familyId != null) {
      return 'families/$familyId/cookingSessions';
    } else {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception('Пользователь не авторизован');
      return 'users/$userId/cookingSessions';
    }
  }
}